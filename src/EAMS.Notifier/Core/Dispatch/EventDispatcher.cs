using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Gateway;
using EAMS.Notifier.Core.Routing;
using EAMS.Notifier.Core.Storage;
using EAMS.Notifier.Features.Phone;
using System.Text.Json.Nodes;

namespace EAMS.Notifier.Core.Dispatch;

/// <summary>
/// 事件分发器：适配器产出的 NotifyEvent → 落库（幂等）→ 路由出目标 → 推送网关。
/// 设计文档 4.3。
/// </summary>
public class EventDispatcher
{
    private readonly NotifyRepository _repo;
    private readonly EventRouter _router;
    private readonly WebSocketGateway _gateway;
    private readonly InternalCallRuleCache _internalRules;
    private readonly ILogger<EventDispatcher> _logger;

    public EventDispatcher(NotifyRepository repo, EventRouter router, WebSocketGateway gateway,
        InternalCallRuleCache internalRules, ILogger<EventDispatcher> logger)
    {
        _repo = repo;
        _router = router;
        _gateway = gateway;
        _internalRules = internalRules;
        _logger = logger;
    }

    public async Task DispatchAsync(NotifyEvent e)
    {
        ApplyInternalCallRule(e);
        var targets = await _router.ResolveAsync(e);
        if (targets.Count == 0)
        {
            _logger.LogWarning("[Dispatch] 事件未路由到任何目标 Type={Type} RouteKey={RouteKey}（检查 notify_route_* 配置）", e.Type, e.RouteKey);
            return;
        }

        var eventId = await _repo.SaveEventAsync(e, targets);
        e.Id = eventId;
        _logger.LogInformation("[Dispatch] 事件已落库 id={Id} Type={Type} Targets={Count}", eventId, e.Type, targets.Count);

        // 仅 windows 渠道由网关即时推送；其他渠道（web/mobile/...）由对应 Sink 在后续阶段消费 pending 行
        var idx = 0;
        foreach (var t in targets)
        {
            var deliveryId = await GetDeliveryIdAsync(eventId, t);
            if (t.channel != "windows") continue;

            if (t.targetType == "machine" && _gateway.TryGetMachine(t.targetValue, out var socket))
                await _gateway.SendEventAsync(socket, e, deliveryId);
            else if (t.targetType == "user" && _gateway.TryGetUser(t.targetValue, out var socket2))
                await _gateway.SendEventAsync(socket2, e, deliveryId);
            else
                _logger.LogDebug("[Dispatch] 目标不在线，留 pending 待补推 Type={TargetType} Value={Value} DeliveryId={DeliveryId}", t.targetType, t.targetValue, deliveryId);
            idx++;
        }
    }

    /// <summary>
    /// 内部来电改写：来电号码命中 notify_internal_call_rule（分机互打/同事来电）时，
    /// Title/Body 用规则描述 + 内部文案、ClickUrl 置空（托盘点击不弹客户信息页）、payload 加 internal 标记。
    /// 气泡通知保留；规则缓存 60s TTL，管理页改库后自动生效。
    /// </summary>
    private void ApplyInternalCallRule(NotifyEvent e)
    {
        if (e.Type == null || !e.Type.StartsWith("phone.", StringComparison.OrdinalIgnoreCase)) return;
        if (string.IsNullOrEmpty(e.Payload)) return;

        string? phone;
        try
        {
            var node = JsonNode.Parse(e.Payload) as JsonObject;
            phone = node?["phone"]?.GetValue<string>();
        }
        catch
        {
            return;
        }
        if (string.IsNullOrWhiteSpace(phone) || !_internalRules.TryDescribe(phone, out var desc)) return;

        var label = desc.Length > 0 ? $"内部来电:{phone}（{desc}）" : $"内部来电:{phone}";
        e.Title = label;
        e.Body = label;
        e.ClickUrl = null;
        try
        {
            var node = JsonNode.Parse(e.Payload) as JsonObject;
            if (node != null)
            {
                node["internal"] = true;
                e.Payload = node.ToJsonString();
            }
        }
        catch
        {
            // payload 改写失败不影响主流程（Title/Body/ClickUrl 已改写）
        }
        _logger.LogInformation("[Dispatch] 内部来电已标记 phone={Phone} desc={Desc}", phone, desc);
    }

    private async Task<long> GetDeliveryIdAsync(long eventId, (string targetType, string targetValue, string channel) t)
    {
        return await _repo.GetDeliveryIdAsync(eventId, t.targetType, t.targetValue, t.channel);
    }
}
