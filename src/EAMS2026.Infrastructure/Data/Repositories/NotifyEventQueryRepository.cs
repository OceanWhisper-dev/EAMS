using Dapper;
using EAMS2026.Domain.Interfaces.Repositories;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Data.Repositories;

/// <summary>
/// 通知事件查询仓储实现（Dapper + PostgreSQL notify_event / notify_delivery）。
/// 可见范围解析读 sys_employees（只读），用于"本人/部门/全部"数据权限过滤。
/// </summary>
public class NotifyEventQueryRepository : INotifyEventQueryRepository
{
    private readonly DbConnectionFactory _dbFactory;
    private readonly ILogger<NotifyEventQueryRepository> _logger;

    public NotifyEventQueryRepository(DbConnectionFactory dbFactory, ILogger<NotifyEventQueryRepository> logger)
    {
        _dbFactory = dbFactory;
        _logger = logger;
    }

    public async Task<(IReadOnlyList<NotifyEventRow> Items, int Total)> QueryAsync(
        string? type, string? status, string? phone, string? billCode, string? feature, IReadOnlyList<string>? visibleUserCodes, int page, int pageSize)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            page = Math.Max(1, page);
            pageSize = Math.Clamp(pageSize, 1, 100);

            var where = "WHERE 1=1";
            if (!string.IsNullOrEmpty(type)) where += " AND e.type = @Type";
            else if (string.Equals(feature, "phone", StringComparison.OrdinalIgnoreCase))
                // 功能一·来电（内联字面量：内部常量，非用户输入）
                where += " AND e.type IN ('phone.ring','phone.answered','phone.outbound')";
            else if (string.Equals(feature, "bill", StringComparison.OrdinalIgnoreCase))
                // 功能二·单据告警
                where += " AND e.type IN ('erp.bill.modified-after-print')";
            if (!string.IsNullOrEmpty(status)) where += " AND EXISTS (SELECT 1 FROM notify_delivery d WHERE d.event_id = e.id AND d.status = @Status)";
            if (!string.IsNullOrEmpty(phone)) where += " AND e.payload->>'phone' ILIKE @Phone";
            if (!string.IsNullOrEmpty(billCode)) where += " AND e.payload->>'billCode' ILIKE @BillKw";
            if (visibleUserCodes is { Count: > 0 })
                where += " AND EXISTS (SELECT 1 FROM notify_delivery d WHERE d.event_id = e.id AND d.target_value = ANY(@VisibleCodes))";
            else if (visibleUserCodes != null) // 空集 = 无可见范围（DENY）
                return (Array.Empty<NotifyEventRow>(), 0);

            var total = await conn.ExecuteScalarAsync<int>($"SELECT COUNT(*) FROM notify_event e {where}",
                new { Type = type, Status = status, Phone = $"%{phone}%", BillKw = $"%{billCode}%", VisibleCodes = visibleUserCodes });

            var items = (await conn.QueryAsync<NotifyEventRow>($"""
                SELECT e.id AS Id, e.type AS Type, e.priority AS Priority, e.route_key AS RouteKey,
                       e.title AS Title, e.body AS Body, e.click_url AS ClickUrl,
                       e.payload::text AS Payload, e.created_at AS CreatedAt,
                       (SELECT string_agg(d.target_value || ':' || d.status, ', ' ORDER BY d.id)
                          FROM notify_delivery d WHERE d.event_id = e.id) AS DeliverySummary,
                       COALESCE(EXISTS (SELECT 1 FROM notify_delivery d
                           WHERE d.event_id = e.id AND d.status <> 'acked'), FALSE) AS HasUnconfirmed
                FROM notify_event e {where}
                ORDER BY e.created_at DESC, e.id DESC
                LIMIT @Limit OFFSET @Offset
                """, new { Type = type, Status = status, Phone = $"%{phone}%", BillKw = $"%{billCode}%", VisibleCodes = visibleUserCodes, Limit = pageSize, Offset = (page - 1) * pageSize })).ToList();

            return (items, total);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyQuery] 通知列表查询失败（notify_event 表可能未创建）");
            return (Array.Empty<NotifyEventRow>(), 0);
        }
    }

    /// <summary>按数据权限解析可见工号集合（读 sys_employees，只读）</summary>
    public async Task<IReadOnlyList<string>?> ResolveVisibleUserCodesAsync(
        IReadOnlyList<long>? employeeIds, IReadOnlyList<long>? departmentIds, string selfUserNo)
    {
        if (employeeIds == null && departmentIds == null) return null; // 全部可见

        var codes = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (!string.IsNullOrEmpty(selfUserNo)) codes.Add(selfUserNo);

        try
        {
            using var conn = _dbFactory.CreateConnection();
            if (employeeIds is { Count: > 0 })
            {
                var nos = await conn.QueryAsync<string>(
                    "SELECT employee_no FROM sys_employees WHERE id = ANY(@Ids) AND is_deleted = FALSE",
                    new { Ids = employeeIds });
                foreach (var no in nos) codes.Add(no);
            }
            if (departmentIds is { Count: > 0 })
            {
                var nos = await conn.QueryAsync<string>(
                    "SELECT employee_no FROM sys_employees WHERE department_id = ANY(@DeptIds) AND is_deleted = FALSE",
                    new { DeptIds = departmentIds });
                foreach (var no in nos) codes.Add(no);
            }
        }
        catch (Exception ex)
        {
            // 组织表查询失败时保守降级：仅本人工号可见
            _logger.LogWarning(ex, "[NotifyQuery] 可见工号解析失败，降级为仅本人可见");
        }

        return codes.ToList();
    }

    /// <summary>读取事件 payload 中的录音相对路径（无则返回 null）</summary>
    public async Task<string?> GetRecordingPathAsync(long eventId)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            return await conn.ExecuteScalarAsync<string?>(
                "SELECT payload->>'recording' FROM notify_event WHERE id = @Id", new { Id = eventId });
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyQuery] 录音路径读取失败 eventId={EventId}", eventId);
            return null;
        }
    }

    /// <summary>某单据的全部修改记录（按单据聚合、时间倒序；可见范围与列表同一套数据权限）</summary>
    public async Task<IReadOnlyList<BillModRow>> QueryBillModsAsync(string code, IReadOnlyList<string>? visibleUserCodes)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var visWhere = "";
            object? visCodes = null;
            if (visibleUserCodes != null)
            {
                if (visibleUserCodes.Count == 0) return Array.Empty<BillModRow>(); // 无可见范围（DENY 语义）
                visWhere = " AND EXISTS (SELECT 1 FROM notify_delivery d WHERE d.event_id = l.event_id AND d.target_value = ANY(@VisibleCodes))";
                visCodes = visibleUserCodes;
            }
            return (await conn.QueryAsync<BillModRow>($"""
                SELECT l.event_id AS EventId, l.mod_time AS ModTime, l.modifier AS Modifier,
                       l.field_scope AS Scope, l.field_key AS Key, l.field_label AS Label,
                       l.old_value AS OldValue, l.new_value AS NewValue, l.created_at AS CreatedAt
                FROM notify_bill_modlog l
                WHERE l.bill_code = @Code
                {visWhere}
                ORDER BY l.mod_time DESC NULLS LAST, l.id DESC
                """, new { Code = code, VisibleCodes = visCodes })).ToList();
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyQuery] 修改记录查询失败 code={Code}", code);
            return Array.Empty<BillModRow>();
        }
    }
}
