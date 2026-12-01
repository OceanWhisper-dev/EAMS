using System.Diagnostics;
using System.Collections.Concurrent;
using System.IO.Pipes;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using EAMS.Notifier.Contracts;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace EAMS.NotifyAgent.Service;

/// <summary>
/// 服务进程主循环（设计文档第 6 节）：
/// 维持到中间件的 WebSocket 长连接（断线指数退避重连），
/// 收到 event 后经命名管道转发给托盘进程弹窗，转发成功即 ack（服务端置 delivered→后续 acked 由管道送达确认）。
/// </summary>
public sealed class WsClientService : BackgroundService
{
    private readonly AgentOptions _options;
    private readonly JsonSerializerOptions _json = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull
    };
    private readonly ILogger<WsClientService> _logger;
    private readonly TrayPipeBroker _broker;

    /// <summary>事件去重（machine/user 两条投递指向同一事件，只弹一次）</summary>
    private readonly ConcurrentDictionary<long, byte> _seenEvents = new();

    /// <summary>当前中间件连接（补弹队列交付成功后的补 ack 用）</summary>
    private volatile WebSocket? _ws;

    public WsClientService(IOptions<AgentOptions> options, ILogger<WsClientService> logger)
    {
        _options = options.Value;
        _logger = logger;
        _broker = new TrayPipeBroker(options.Value.PipeName, logger);
        _broker.Delivered += deliveryId => _ = AckBestEffortAsync(deliveryId);
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _broker.Start(stoppingToken); // 常驻管道监听：托盘上线握手即补弹积压事件
        var backoffMs = 1000;
        try
        {
            while (!stoppingToken.IsCancellationRequested)
            {
                try
                {
                    await RunConnectionAsync(stoppingToken);
                    backoffMs = 1000; // 正常关闭后重置退避
                }
                catch (OperationCanceledException) { break; }
                catch (Exception ex)
                {
                    _logger.LogWarning(ex, "[Agent] 连接中断，{BackoffMs}ms 后重连", backoffMs);
                    await Task.Delay(backoffMs, stoppingToken);
                    backoffMs = Math.Min(backoffMs * 2, 60_000); // 指数退避，上限 60s
                }
            }
        }
        finally
        {
            _broker.Dispose();
        }
    }

    private async Task RunConnectionAsync(CancellationToken ct)
    {
        using var ws = new ClientWebSocket();
        await ws.ConnectAsync(new Uri(_options.ServerUrl), ct);
        _ws = ws;
        _logger.LogInformation("[Agent] 已连接中间件 {Server}", _options.ServerUrl);

        // 注册
        var register = new WsMessage
        {
            Op = WsOps.Register,
            Token = _options.SharedToken,
            Machine = _options.Machine,
            Extensions = _options.Extensions
                .Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
                .ToList(),
            User = _options.User
        };
        await SendAsync(ws, register, ct);

        // 心跳：30s 一跳
        using var heartbeat = CancellationTokenSource.CreateLinkedTokenSource(ct);
        _ = Task.Run(async () =>
        {
            while (!heartbeat.IsCancellationRequested && ws.State == WebSocketState.Open)
            {
                await Task.Delay(30_000, heartbeat.Token);
                await SendAsync(ws, new WsMessage { Op = WsOps.Ping }, heartbeat.Token);
            }
        }, heartbeat.Token);

        // 接收循环
        var buffer = new byte[64 * 1024];
        while (ws.State == WebSocketState.Open && !ct.IsCancellationRequested)
        {
            using var ms = new MemoryStream();
            WebSocketReceiveResult result;
            do
            {
                result = await ws.ReceiveAsync(new ArraySegment<byte>(buffer), ct);
                if (result.MessageType == WebSocketMessageType.Close)
                    throw new IOException("服务端关闭连接");
                ms.Write(buffer, 0, result.Count);
            } while (!result.EndOfMessage);

            WsMessage? msg;
            try { msg = JsonSerializer.Deserialize<WsMessage>(Encoding.UTF8.GetString(ms.ToArray()), _json); }
            catch (JsonException) { continue; }
            if (msg == null) continue;

            switch (msg.Op)
            {
                case WsOps.Registered:
                    _logger.LogInformation("[Agent] 注册成功，离线补推 {Pending} 条", msg.Pending);
                    break;

                case WsOps.Event when msg.Id.HasValue && msg.Event != null:
                    // 去重：machine/user 两条投递指向同一事件，只弹一次（重复的直接确认）
                    if (_seenEvents.TryAdd(msg.Event.Id, 0))
                    {
                        // ack 语义 = 托盘已收到（管道交付成功）；托盘不在线则留本地补弹队列，不 ack
                        if (await _broker.TryForwardAsync(msg.Id.Value, msg.Event, ct))
                        {
                            await SendAsync(ws, new WsMessage { Op = WsOps.Ack, Id = msg.Id }, ct);
                            _logger.LogInformation("[Agent] 已弹出事件 id={Id} type={Type} title={Title}", msg.Id, msg.Event.Type, msg.Event.Title);
                        }
                        else
                        {
                            _logger.LogWarning("[Agent] 托盘不在线，事件 {Title} 入队待托盘上线补弹", msg.Event.Title);
                        }
                        if (_seenEvents.Count > 500) _seenEvents.Clear(); // 去重窗口防无限增长
                    }
                    else
                    {
                        await SendAsync(ws, new WsMessage { Op = WsOps.Ack, Id = msg.Id }, ct);
                    }
                    break;

                case WsOps.Pong:
                    break;
            }
        }
    }

    /// <summary>补弹队列交付成功后的补 ack（连接不在线则跳过——中间件保持 pending，重连后重推，客户端去重防重复弹窗）</summary>
    private async Task AckBestEffortAsync(long deliveryId)
    {
        var ws = _ws;
        if (ws == null || ws.State != WebSocketState.Open) return;
        try
        {
            await SendAsync(ws, new WsMessage { Op = WsOps.Ack, Id = deliveryId }, CancellationToken.None);
        }
        catch (Exception ex)
        {
            _logger.LogDebug(ex, "[Agent] 补 ack 失败，中间件保持 pending 待重推");
        }
    }

    private async Task SendAsync(WebSocket ws, WsMessage msg, CancellationToken ct)
    {
        var bytes = JsonSerializer.SerializeToUtf8Bytes(msg, _json);
        await ws.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, ct);
    }
}
