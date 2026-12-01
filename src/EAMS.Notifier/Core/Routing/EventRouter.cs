using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Storage;

namespace EAMS.Notifier.Core.Routing;

/// <summary>
/// 事件路由器（设计文档 4.2/4.4）：
/// phone.ring  → notify_route_extension（分机→机器/工号）
/// 其他类型    → notify_route_event（事件类型[+单据类型]→工号/角色）→ notify_user_channel（工号→渠道）
/// 输出统一的投递目标集合（target_type, target_value, channel）。
/// </summary>
public class EventRouter
{
    private readonly NotifyRepository _repo;
    private readonly ILogger<EventRouter> _logger;

    public EventRouter(NotifyRepository repo, ILogger<EventRouter> logger)
    {
        _repo = repo;
        _logger = logger;
    }

    public async Task<List<(string targetType, string targetValue, string channel)>> ResolveAsync(NotifyEvent e)
    {
        var targets = new List<(string, string, string)>();

        // 分机路由：phone.ring（振铃弹屏）/ phone.answered（接通自动打开客户页）/ phone.outbound（外呼记录，托盘静默）
        if (e.Type == PhoneEventTypes.Ring || e.Type == PhoneEventTypes.Answered
            || e.Type == PhoneEventTypes.Outbound)
        {
            // RouteKey = 分机号
            var r = await _repo.ResolveExtensionAsync(e.RouteKey ?? "");
            if (r != null)
            {
                if (!string.IsNullOrEmpty(r.Value.machine))
                    targets.Add(("machine", r.Value.machine, "windows"));
                if (!string.IsNullOrEmpty(r.Value.user))
                    targets.Add(("user", r.Value.user, "windows"));
            }
            return targets;
        }

        // 其他事件：event 路由 → 用户 → 渠道
        var routes = await _repo.GetEventRoutesAsync(e.Type);
        var billType = GetPayloadField(e, "billType");
        var userCodes = new List<string>();

        foreach (var route in routes)
        {
            // 单据类型精确匹配优先；通配规则只在无精确命中时兜底
            if (route.BillType != null && !string.Equals(route.BillType, billType, StringComparison.OrdinalIgnoreCase))
                continue;
            // 最低优先级过滤
            if (!PriorityAtLeast(e.Priority, route.MinPriority))
                continue;

            foreach (var value in route.TargetValue.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries))
            {
                if (route.TargetType == "user")
                {
                    if (!userCodes.Contains(value)) userCodes.Add(value);
                }
                else if (route.TargetType == "role")
                {
                    // 角色：展开为成员工号，统一走"工号 → 渠道"链路（成员禁用/删除时静默跳过）
                    var members = await _repo.GetRoleMemberUserCodesAsync(value);
                    if (members.Count == 0)
                        _logger.LogWarning("[Router] 角色 {Role} 无可用成员（未配置成员或全部禁用），事件 {Type} 该目标未送达", value, e.Type);
                    foreach (var m in members)
                        if (!userCodes.Contains(m)) userCodes.Add(m);
                }
                else // 未知类型：兼容旧行为（目标值当机器名直投）
                {
                    targets.Add(("machine", value, "windows"));
                }
            }
        }

        if (userCodes.Count > 0)
        {
            var channels = await _repo.GetUserChannelsAsync(userCodes);
            foreach (var uc in channels)
                targets.Add(("user", uc.UserCode, uc.Channel));
        }

        return targets;
    }

    /// <summary>事件是否达到路由要求的最低优先级（info<warn<alert；无要求=通过）</summary>
    private static bool PriorityAtLeast(string priority, string? minPriority)
    {
        if (string.IsNullOrEmpty(minPriority)) return true;
        return Rank(priority) >= Rank(minPriority);
    }

    private static int Rank(string p) => p switch
    {
        NotifyPriorities.Alert => 3,
        NotifyPriorities.Warn => 2,
        _ => 1
    };

    private static string? GetPayloadField(NotifyEvent e, string field)
    {
        if (string.IsNullOrEmpty(e.Payload)) return null;
        try
        {
            using var doc = System.Text.Json.JsonDocument.Parse(e.Payload);
            return doc.RootElement.TryGetProperty(field, out var v) ? v.GetString() : null;
        }
        catch
        {
            return null;
        }
    }
}
