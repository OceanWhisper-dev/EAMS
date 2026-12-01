using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS.Notifier.Contracts;
using Microsoft.AspNetCore.SignalR;
using Microsoft.Extensions.Options;

namespace EAMS2026.Api.BackgroundServices;

/// <summary>
/// 中间件订阅客户端配置（appsettings NotifierClient 节）
/// </summary>
public sealed class NotifierClientOptions
{
    public const string SectionName = "NotifierClient";

    /// <summary>是否启用（未部署中间件的开发环境可关闭）</summary>
    public bool Enabled { get; set; }

    /// <summary>中间件 WebSocket 地址</summary>
    public string ServerUrl { get; set; } = "ws://192.168.101.31:5116/notify/";

    /// <summary>注册共享令牌（与中间件 Notifier__SharedToken 一致）</summary>
    public string SharedToken { get; set; } = string.Empty;
}

/// <summary>
/// EAMS.Api 订阅 EAMS.Notifier 事件流（P4，设计文档第 8 节）：
/// WebSocket 长连接（与 Windows 客户端同一协议），收到事件后经 NotifyHub 广播给全部已登录页面。
/// Web 端提醒是"锦上添花"出口，不承担送达责任（送达由 Windows 客户端负责）。
/// </summary>
public sealed class NotifierClientService : BackgroundService
{
    private readonly NotifierClientOptions _options;
    private readonly IHubContext<Hubs.NotifyHub> _hub;
    private readonly ILogger<NotifierClientService> _logger;
    private static readonly JsonSerializerOptions Json = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull
    };

    public NotifierClientService(IOptions<NotifierClientOptions> options, IHubContext<Hubs.NotifyHub> hub, ILogger<NotifierClientService> logger)
    {
        _options = options.Value;
        _hub = hub;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!_options.Enabled)
        {
            _logger.LogInformation("[NotifierClient] 未启用（NotifierClient:Enabled=false）");
            return;
        }

        var backoffMs = 2000;
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await RunAsync(stoppingToken);
                backoffMs = 2000;
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[NotifierClient] 连接中断，{BackoffMs}ms 后重连", backoffMs);
                await Task.Delay(backoffMs, stoppingToken);
                backoffMs = Math.Min(backoffMs * 2, 60_000);
            }
        }
    }

    private async Task RunAsync(CancellationToken ct)
    {
        using var ws = new ClientWebSocket();
        await ws.ConnectAsync(new Uri(_options.ServerUrl), ct);

        var register = new WsMessage
        {
            Op = WsOps.Register,
            Token = _options.SharedToken,
            Machine = "eams-api",
            User = null
        };
        await SendAsync(ws, register, ct);
        _logger.LogInformation("[NotifierClient] 已订阅中间件 {Server}", _options.ServerUrl);

        // 心跳
        using var heartbeat = CancellationTokenSource.CreateLinkedTokenSource(ct);
        _ = Task.Run(async () =>
        {
            while (!heartbeat.IsCancellationRequested && ws.State == WebSocketState.Open)
            {
                await Task.Delay(30_000, heartbeat.Token);
                await SendAsync(ws, new WsMessage { Op = WsOps.Ping }, heartbeat.Token);
            }
        }, heartbeat.Token);

        var buffer = new byte[64 * 1024];
        while (ws.State == WebSocketState.Open && !ct.IsCancellationRequested)
        {
            using var ms = new MemoryStream();
            WebSocketReceiveResult result;
            do
            {
                result = await ws.ReceiveAsync(new ArraySegment<byte>(buffer), ct);
                if (result.MessageType == WebSocketMessageType.Close)
                    throw new IOException("中间件关闭连接");
                ms.Write(buffer, 0, result.Count);
            } while (!result.EndOfMessage);

            WsMessage? msg;
            try { msg = JsonSerializer.Deserialize<WsMessage>(Encoding.UTF8.GetString(ms.ToArray()), Json); }
            catch (JsonException) { continue; }
            if (msg?.Op == WsOps.Event && msg.Event != null)
            {
                // 广播给全部已登录页面（页面内 Toast/铃铛提醒）
                await _hub.Clients.All.SendAsync("notifyEvent", new
                {
                    id = msg.Event.Id,
                    type = msg.Event.Type,
                    priority = msg.Event.Priority,
                    title = msg.Event.Title,
                    body = msg.Event.Body,
                    clickUrl = msg.Event.ClickUrl,
                    payload = msg.Event.Payload,
                    createdAt = msg.Event.CreatedAt
                }, ct);
                await SendAsync(ws, new WsMessage { Op = WsOps.Ack, Id = msg.Id }, ct);
            }
        }
    }

    private static async Task SendAsync(WebSocket ws, WsMessage msg, CancellationToken ct)
    {
        var bytes = JsonSerializer.SerializeToUtf8Bytes(msg, Json);
        await ws.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, ct);
    }
}
