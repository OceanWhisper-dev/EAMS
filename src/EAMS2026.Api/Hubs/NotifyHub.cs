using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace EAMS2026.Api.Hubs;

/// <summary>
/// 通知/告警实时推送 Hub（P4，设计文档第 8 节）：
/// EAMS.Notifier 中间件经 NotifierClientService 订阅事件后广播到本 Hub，已登录页面接收页面内提醒。
/// 客户端无需调用方法，仅监听 "notifyEvent"。
/// </summary>
[Authorize]
public class NotifyHub : Hub
{
}
