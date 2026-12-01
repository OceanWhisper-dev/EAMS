namespace EAMS2026.Domain.Interfaces.Repositories;

/// <summary>
/// 通知路由配置管理仓储（通知管理页，读写 notify_route_extension / notify_route_event）。
/// 【通知模块独立分割标志】本接口仅服务于 notify_* 路由配置，不与 ERP/税票等业务仓储交叉，
/// 将来通知框架独立部署时随模块整体迁移。
/// </summary>
public interface INotifyRouteAdminRepository
{
    // ---------- 分机路由（phone.ring：分机 → 机器/工号） ----------

    /// <summary>全部分机路由（按分机号排序）</summary>
    Task<IReadOnlyList<NotifyExtensionRouteRow>> ListExtensionRoutesAsync();

    /// <summary>新增/更新分机路由（按分机号 upsert，新增即启用；machine_name 与 target_user 至少填一项）</summary>
    Task<bool> UpsertExtensionRouteAsync(string extension, string? machineName, string? targetUser);

    /// <summary>启用/停用分机路由（存在返回 true）</summary>
    Task<bool> ToggleExtensionRouteAsync(string extension, bool enabled);

    /// <summary>删除分机路由（存在返回 true）</summary>
    Task<bool> DeleteExtensionRouteAsync(string extension);

    // ---------- 事件路由（其他事件类型 → 接收人 + 渠道） ----------

    /// <summary>全部事件路由（按 id 排序）</summary>
    Task<IReadOnlyList<NotifyEventRouteRow>> ListEventRoutesAsync();

    /// <summary>新增/更新事件路由（按 event_type+bill_type+target_type+target_value upsert，新增即启用）</summary>
    Task<bool> UpsertEventRouteAsync(NotifyEventRouteUpsert route);

    /// <summary>启用/停用事件路由（存在返回 true）</summary>
    Task<bool> ToggleEventRouteAsync(long id, bool enabled);

    /// <summary>删除事件路由（存在返回 true）</summary>
    Task<bool> DeleteEventRouteAsync(long id);

    // ---------- 内部来电号码（来电命中规则 → 仅气泡提示，不弹客户信息页） ----------

    /// <summary>全部内部来电规则（按号码排序）</summary>
    Task<IReadOnlyList<NotifyInternalCallRuleRow>> ListInternalCallRulesAsync();

    /// <summary>新增/更新内部来电规则（编辑按 id 更新原行，新增即启用）</summary>
    Task<bool> UpsertInternalCallRuleAsync(long? id, string numberValue, string? description);

    /// <summary>启用/停用内部来电规则（存在返回 true）</summary>
    Task<bool> ToggleInternalCallRuleAsync(long id, bool enabled);

    /// <summary>删除内部来电规则（存在返回 true）</summary>
    Task<bool> DeleteInternalCallRuleAsync(long id);
}

/// <summary>分机路由行（notify_route_extension）</summary>
public class NotifyExtensionRouteRow
{
    public string Extension { get; set; } = "";
    public string? MachineName { get; set; }
    public string? TargetUser { get; set; }
    public bool Enabled { get; set; }
}

/// <summary>事件路由行（notify_route_event）</summary>
public class NotifyEventRouteRow
{
    public long Id { get; set; }
    public string EventType { get; set; } = "";
    public string? BillType { get; set; }
    public string TargetType { get; set; } = "user";
    public string TargetValue { get; set; } = "";
    public string? Channels { get; set; }
    public string? MinPriority { get; set; }
    public bool Enabled { get; set; }
}

/// <summary>事件路由新增/更新参数（enabled 不在此维护：新增即启用，启停走专用 toggle 接口）</summary>
public class NotifyEventRouteUpsert
{
    /// <summary>原记录 id：编辑时必传（更新原行）；新增时为空</summary>
    public long? Id { get; set; }
    public string EventType { get; set; } = "";
    public string? BillType { get; set; }
    public string TargetType { get; set; } = "user";
    public string TargetValue { get; set; } = "";
    public string? Channels { get; set; }
    public string? MinPriority { get; set; }
}

/// <summary>内部来电规则行（notify_internal_call_rule）</summary>
public class NotifyInternalCallRuleRow
{
    public long Id { get; set; }
    public string NumberValue { get; set; } = "";
    public string? Description { get; set; }
    public bool Enabled { get; set; }
}
