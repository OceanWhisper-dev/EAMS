using Dapper;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EAMS.Notifier.Core.Storage;

/// <summary>
/// PostgreSQL 事件暂存/回执/路由配置仓储（设计文档 4.2/4.4/5.2）。
/// 事件先落库再推送：推送前写 notify_delivery(pending)，ack 后置 acked。
/// </summary>
public class NotifyRepository
{
    private readonly string _connStr;
    private readonly ILogger<NotifyRepository> _logger;

    public NotifyRepository(IOptions<NotifierOptions> options, ILogger<NotifyRepository> logger)
    {
        _connStr = options.Value.PgConnectionString;
        _logger = logger;
    }

    private NpgsqlConnection Open()
    {
        var conn = new NpgsqlConnection(_connStr);
        conn.Open();
        return conn;
    }

    /// <summary>落库事件（幂等：type+source_ref 冲突时返回已存在 id），并为目标集合写 pending 送达行</summary>
    public async Task<long> SaveEventAsync(NotifyEvent e, IReadOnlyList<(string targetType, string targetValue, string channel)> targets)
    {
        const string upsertEvent = """
            INSERT INTO notify_event (type, priority, route_key, title, body, click_url, payload, source_ref, created_at)
            VALUES (@Type, @Priority, @RouteKey, @Title, @Body, @ClickUrl, @Payload::jsonb, @SourceRef, @CreatedAt)
            ON CONFLICT (type, source_ref) DO UPDATE SET title = EXCLUDED.title
            RETURNING id
            """;
        const string upsertDelivery = """
            INSERT INTO notify_delivery (event_id, target_type, target_value, channel, status)
            VALUES (@EventId, @TargetType, @TargetValue, @Channel, 'pending')
            ON CONFLICT (event_id, target_type, target_value, channel) DO NOTHING
            """;

        await using var conn = Open();
        await using var tx = await conn.BeginTransactionAsync();
        try
        {
            var id = await conn.ExecuteScalarAsync<long>(upsertEvent, new
            {
                e.Type, e.Priority, e.RouteKey, e.Title, e.Body, e.ClickUrl, e.Payload, e.SourceRef,
                CreatedAt = DateTime.UtcNow
            }, tx);

            foreach (var t in targets)
            {
                await conn.ExecuteAsync(upsertDelivery, new { EventId = id, t.targetType, t.targetValue, t.channel }, tx);
            }
            await tx.CommitAsync();
            return id;
        }
        catch (Exception ex)
        {
            await tx.RollbackAsync();
            _logger.LogError(ex, "[Notify] 事件落库失败 Type={Type} SourceRef={SourceRef}", e.Type, e.SourceRef);
            throw;
        }
    }

    /// <summary>目标机器/用户名下的 pending 送达行（客户端上线补推）</summary>
    public async Task<List<(long deliveryId, NotifyEvent e, string channel)>> GetPendingAsync(string targetType, string targetValue)
    {
        const string sql = """
            SELECT d.id AS DeliveryId, e.id AS Id, e.type AS Type, e.priority AS Priority, e.route_key AS RouteKey,
                   e.title AS Title, e.body AS Body, e.click_url AS ClickUrl, e.payload AS Payload,
                   e.created_at AS CreatedAt, e.source_ref AS SourceRef, d.channel AS Channel
            FROM notify_delivery d
            JOIN notify_event e ON e.id = d.event_id
            WHERE d.target_type = @TargetType AND d.target_value = @TargetValue AND d.status = 'pending'
            ORDER BY d.id
            """;
        await using var conn = Open();
        var rows = (await conn.QueryAsync<PendingRow>(sql, new { TargetType = targetType, TargetValue = targetValue })).ToList();
        return rows.Select(r => (r.DeliveryId, ToEvent(r), r.Channel)).ToList();
    }

    private static NotifyEvent ToEvent(PendingRow r) => new()
    {
        Id = r.Id, Type = r.Type, Priority = r.Priority, RouteKey = r.RouteKey, Title = r.Title,
        Body = r.Body, ClickUrl = r.ClickUrl, Payload = r.Payload, CreatedAt = r.CreatedAt, SourceRef = r.SourceRef
    };

    private class PendingRow
    {
        public long DeliveryId { get; set; }
        public long Id { get; set; }
        public string Type { get; set; } = "";
        public string Priority { get; set; } = "";
        public string? RouteKey { get; set; }
        public string Title { get; set; } = "";
        public string? Body { get; set; }
        public string? ClickUrl { get; set; }
        public string? Payload { get; set; }
        public DateTime CreatedAt { get; set; }
        public string? SourceRef { get; set; }
        public string Channel { get; set; } = "windows";
    }

    /// <summary>推送成功置 delivered</summary>
    public async Task MarkDeliveredAsync(long deliveryId)
    {
        await using var conn = Open();
        await conn.ExecuteAsync(
            "UPDATE notify_delivery SET status='delivered', delivered_at=now() WHERE id=@Id AND status='pending'",
            new { Id = deliveryId });
    }

    /// <summary>
    /// 客户端 ack 置 acked。C6-3 修复：附带会话归属（machine/user）校验，
    /// 防止客户端枚举 deliveryId 把他人投递标记为已确认造成事件丢失；不匹配时不更新（幂等静默拒绝）。
    /// </summary>
    public async Task MarkAckedAsync(long deliveryId, string machine, string? user)
    {
        await using var conn = Open();
        await conn.ExecuteAsync(
            """
            UPDATE notify_delivery SET status='acked', acked_at=now()
            WHERE id=@Id AND status IN ('pending','delivered')
              AND ( (target_type='machine' AND target_value=@Machine)
                 OR (target_type='user' AND target_value=@User) )
            """,
            new { Id = deliveryId, Machine = machine, User = user ?? string.Empty });
    }

    /// <summary>推送失败记原因并累加重试计数</summary>
    public async Task MarkFailedAsync(long deliveryId, string reason)
    {
        await using var conn = Open();
        await conn.ExecuteAsync(
            "UPDATE notify_delivery SET status='failed', fail_reason=@Reason, retry_count=retry_count+1 WHERE id=@Id",
            new { Reason = reason[..Math.Min(reason.Length, 500)], Id = deliveryId });
    }

    /// <summary>
    /// 批量写入单据修改记录（功能二字段级 diff，随告警事件写入）。
    /// 幂等：uq_notify_bill_modlog 唯一索引 + DO NOTHING（整轮重试时事件幂等返回同一 eventId，记录不重复）。
    /// </summary>
    public async Task AddBillModlogsAsync(long eventId, string billCode, long dlid, DateTime? modTime, string? modifier,
        IReadOnlyList<BillModEntry> rows)
    {
        if (rows.Count == 0) return;
        const string sql = """
            INSERT INTO notify_bill_modlog (event_id, bill_code, dlid, mod_time, modifier, field_scope, field_key, field_label, old_value, new_value)
            VALUES (@EventId, @BillCode, @Dlid, @ModTime, @Modifier, @Scope, @Key, @Label, @OldV, @NewV)
            ON CONFLICT (event_id, field_scope, field_key, field_label, old_value, new_value) DO NOTHING
            """;
        await using var conn = Open();
        foreach (var r in rows)
        {
            await conn.ExecuteAsync(sql, new
            {
                EventId = eventId, BillCode = billCode, Dlid = dlid, ModTime = modTime,
                Modifier = modifier ?? "", Scope = r.Scope, Key = r.Key, Label = r.Label,
                OldV = r.Old ?? "", NewV = r.New ?? ""
            });
        }
    }

    /// <summary>分机 → 机器名/工号 路由</summary>
    public async Task<(string? machine, string? user)?> ResolveExtensionAsync(string extension)
    {
        await using var conn = Open();
        var row = await conn.QueryFirstOrDefaultAsync<(string? MachineName, string? TargetUser)>(
            "SELECT machine_name, target_user FROM notify_route_extension WHERE extension=@Ext AND enabled",
            new { Ext = extension });
        if (row.MachineName == null && row.TargetUser == null) return null;
        return (row.MachineName, row.TargetUser);
    }

    /// <summary>事件类型(+单据类型) 路由规则（精确优先，调用方排序）</summary>
    public async Task<List<EventRoute>> GetEventRoutesAsync(string eventType)
    {
        const string sql = """
            SELECT event_type AS EventType, bill_type AS BillType, route_target_type AS TargetType,
                   route_target_value AS TargetValue, channels AS Channels, min_priority AS MinPriority
            FROM notify_route_event
            WHERE enabled AND event_type = @Type
            ORDER BY (bill_type IS NULL), id
            """;
        await using var conn = Open();
        return (await conn.QueryAsync<EventRoute>(sql, new { Type = eventType })).ToList();
    }

    public class EventRoute
    {
        public string EventType { get; set; } = "";
        public string? BillType { get; set; }
        public string TargetType { get; set; } = "user";   // user/role
        public string TargetValue { get; set; } = "";
        public string? Channels { get; set; }
        public string? MinPriority { get; set; }
    }

    /// <summary>工号 → 渠道地址映射</summary>
    public async Task<List<UserChannel>> GetUserChannelsAsync(IReadOnlyCollection<string> userCodes)
    {
        const string sql = "SELECT user_code AS UserCode, channel AS Channel, channel_address AS Address FROM notify_user_channel WHERE enabled AND user_code = ANY(@Codes)";
        await using var conn = Open();
        return (await conn.QueryAsync<UserChannel>(sql, new { Codes = userCodes })).ToList();
    }

    public class UserChannel
    {
        public string UserCode { get; set; } = "";
        public string Channel { get; set; } = "windows";
        public string Address { get; set; } = "";
    }

    /// <summary>角色 → 成员工号（username）列表，供事件路由 role 目标解析（用户账号 username 即工号）</summary>
    public async Task<List<string>> GetRoleMemberUserCodesAsync(string roleCode)
    {
        const string sql = """
            SELECT u.username
            FROM sys_roles r
            JOIN sys_user_roles ur ON ur.role_id = r.id
            JOIN sys_users u ON u.id = ur.user_id
            WHERE r.code = @Code
              AND r.is_deleted = FALSE
              AND u.is_deleted = FALSE
              AND u.status = TRUE
            """;
        await using var conn = Open();
        return (await conn.QueryAsync<string>(sql, new { Code = roleCode })).ToList();
    }

    /// <summary>按事件+目标+渠道定位送达行 id</summary>
    public async Task<long> GetDeliveryIdAsync(long eventId, string targetType, string targetValue, string channel)
    {
        await using var conn = Open();
        return await conn.ExecuteScalarAsync<long>(
            "SELECT id FROM notify_delivery WHERE event_id=@EventId AND target_type=@TargetType AND target_value=@TargetValue AND channel=@Channel",
            new { EventId = eventId, TargetType = targetType, TargetValue = targetValue, Channel = channel });
    }

    /// <summary>清理已确认的历史事件（RetentionDays，由清理任务调用）</summary>
    public async Task<int> CleanupAsync(int retentionDays)
    {
        await using var conn = Open();
        return await conn.ExecuteAsync("""
            DELETE FROM notify_event
            WHERE created_at < now() - make_interval(days => @Days)
              AND id NOT IN (SELECT event_id FROM notify_delivery WHERE status <> 'acked')
            """, new { Days = retentionDays });
    }
}
