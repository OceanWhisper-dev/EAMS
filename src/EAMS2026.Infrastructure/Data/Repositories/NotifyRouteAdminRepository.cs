using Dapper;
using EAMS2026.Domain.Interfaces.Repositories;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Data.Repositories;

/// <summary>
/// 通知路由配置管理仓储实现（Dapper + PostgreSQL notify_route_extension / notify_route_event）。
/// 【通知模块独立分割标志】仅操作 notify_route_* 两表，无跨模块引用。
/// </summary>
public class NotifyRouteAdminRepository : INotifyRouteAdminRepository
{
    private readonly DbConnectionFactory _dbFactory;
    private readonly ILogger<NotifyRouteAdminRepository> _logger;

    public NotifyRouteAdminRepository(DbConnectionFactory dbFactory, ILogger<NotifyRouteAdminRepository> logger)
    {
        _dbFactory = dbFactory;
        _logger = logger;
    }

    public async Task<IReadOnlyList<NotifyExtensionRouteRow>> ListExtensionRoutesAsync()
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var items = (await conn.QueryAsync<NotifyExtensionRouteRow>("""
                SELECT extension AS Extension, machine_name AS MachineName,
                       target_user AS TargetUser, enabled AS Enabled
                FROM notify_route_extension
                ORDER BY extension
                """)).ToList();
            return items;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 分机路由查询失败（notify_route_extension 表可能未创建）");
            return Array.Empty<NotifyExtensionRouteRow>();
        }
    }

    public async Task<bool> UpsertExtensionRouteAsync(string extension, string? machineName, string? targetUser)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync("""
                INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled)
                VALUES (@Extension, @MachineName, @TargetUser, TRUE)
                ON CONFLICT (extension) DO UPDATE
                SET machine_name = EXCLUDED.machine_name,
                    target_user  = EXCLUDED.target_user
                """, new { Extension = extension, MachineName = machineName, TargetUser = targetUser });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 分机路由保存失败 ext={Extension}", extension);
            return false;
        }
    }

    public async Task<bool> ToggleExtensionRouteAsync(string extension, bool enabled)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "UPDATE notify_route_extension SET enabled=@Enabled WHERE extension=@Extension",
                new { Extension = extension, Enabled = enabled });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 分机路由启用切换失败 ext={Extension}", extension);
            return false;
        }
    }

    public async Task<bool> DeleteExtensionRouteAsync(string extension)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "DELETE FROM notify_route_extension WHERE extension=@Extension", new { Extension = extension });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 分机路由删除失败 ext={Extension}", extension);
            return false;
        }
    }

    public async Task<IReadOnlyList<NotifyEventRouteRow>> ListEventRoutesAsync()
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var items = (await conn.QueryAsync<NotifyEventRouteRow>("""
                SELECT id AS Id, event_type AS EventType, bill_type AS BillType,
                       route_target_type AS TargetType, route_target_value AS TargetValue,
                       channels AS Channels, min_priority AS MinPriority, enabled AS Enabled
                FROM notify_route_event
                ORDER BY event_type, id
                """)).ToList();
            return items;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 事件路由查询失败（notify_route_event 表可能未创建）");
            return Array.Empty<NotifyEventRouteRow>();
        }
    }

    public async Task<bool> UpsertEventRouteAsync(NotifyEventRouteUpsert route)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var billType = string.IsNullOrWhiteSpace(route.BillType) ? null : route.BillType.Trim();
            var channels = string.IsNullOrWhiteSpace(route.Channels) ? null : route.Channels.Trim();
            var minPriority = string.IsNullOrWhiteSpace(route.MinPriority) ? null : route.MinPriority.Trim();

            // 编辑：按原记录 id 更新（upsert 键含 route_target_value，编辑改目标值时键不匹配
            // 会走 INSERT 残留旧行、生成新行——所以编辑必须按 id 更新原行）
            if (route.Id is > 0)
            {
                var updated = await conn.ExecuteAsync("""
                    UPDATE notify_route_event
                    SET route_target_value = @TargetValue, channels = @Channels, min_priority = @MinPriority
                    WHERE id = @Id
                    """, new { Id = route.Id, TargetValue = route.TargetValue.Trim(), Channels = channels, MinPriority = minPriority });
                return updated > 0;
            }

            var rows = await conn.ExecuteAsync("""
                INSERT INTO notify_route_event
                    (event_type, bill_type, route_target_type, route_target_value, channels, min_priority, enabled)
                VALUES (@EventType, @BillType, @TargetType, @TargetValue, @Channels, @MinPriority, TRUE)
                ON CONFLICT (event_type, bill_type, route_target_type, route_target_value) DO UPDATE
                SET channels = EXCLUDED.channels,
                    min_priority = EXCLUDED.min_priority
                """, new
            {
                EventType = route.EventType.Trim(),
                BillType = billType,
                TargetType = route.TargetType.Trim(),
                TargetValue = route.TargetValue.Trim(),
                Channels = channels,
                MinPriority = minPriority
            });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 事件路由保存失败 type={EventType}", route.EventType);
            return false;
        }
    }

    public async Task<bool> ToggleEventRouteAsync(long id, bool enabled)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "UPDATE notify_route_event SET enabled=@Enabled WHERE id=@Id",
                new { Id = id, Enabled = enabled });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 事件路由启用切换失败 id={Id}", id);
            return false;
        }
    }

    public async Task<bool> DeleteEventRouteAsync(long id)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "DELETE FROM notify_route_event WHERE id=@Id", new { Id = id });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 事件路由删除失败 id={Id}", id);
            return false;
        }
    }

    // ---------- 内部来电号码 ----------

    public async Task<IReadOnlyList<NotifyInternalCallRuleRow>> ListInternalCallRulesAsync()
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var items = (await conn.QueryAsync<NotifyInternalCallRuleRow>("""
                SELECT id AS Id, number_value AS NumberValue, description AS Description, enabled AS Enabled
                FROM notify_internal_call_rule
                ORDER BY number_value
                """)).ToList();
            return items;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 内部来电规则查询失败（notify_internal_call_rule 表可能未创建）");
            return Array.Empty<NotifyInternalCallRuleRow>();
        }
    }

    public async Task<bool> UpsertInternalCallRuleAsync(long? id, string numberValue, string? description)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            int rows;
            if (id is > 0)
            {
                rows = await conn.ExecuteAsync(
                    "UPDATE notify_internal_call_rule SET number_value=@NumberValue, description=@Description WHERE id=@Id",
                    new { Id = id, NumberValue = numberValue, Description = description });
            }
            else
            {
                rows = await conn.ExecuteAsync(
                    "INSERT INTO notify_internal_call_rule (number_value, description) VALUES (@NumberValue, @Description)",
                    new { NumberValue = numberValue, Description = description });
            }
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 内部来电规则保存失败 number={Number}", numberValue);
            return false;
        }
    }

    public async Task<bool> ToggleInternalCallRuleAsync(long id, bool enabled)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "UPDATE notify_internal_call_rule SET enabled=@Enabled WHERE id=@Id",
                new { Id = id, Enabled = enabled });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 内部来电规则启停失败 id={Id}", id);
            return false;
        }
    }

    public async Task<bool> DeleteInternalCallRuleAsync(long id)
    {
        try
        {
            using var conn = _dbFactory.CreateConnection();
            var rows = await conn.ExecuteAsync(
                "DELETE FROM notify_internal_call_rule WHERE id=@Id", new { Id = id });
            return rows > 0;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[NotifyRouteAdmin] 内部来电规则删除失败 id={Id}", id);
            return false;
        }
    }
}
