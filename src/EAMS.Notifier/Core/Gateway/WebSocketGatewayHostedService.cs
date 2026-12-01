using System.Net;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Storage;
using Microsoft.Extensions.Options;

namespace EAMS.Notifier.Core.Gateway;

/// <summary>
/// 网关宿主：HttpListener 监听 ws://host:5116/notify，逐连接一个处理任务。
/// 流程：register(token 校验) → registered + pending 补推 → 收 ack 落库 / ping 回 pong。
/// </summary>
public sealed class WebSocketGatewayHostedService : BackgroundService
{
    private readonly WebSocketGateway _gateway;
    private readonly NotifyRepository _repo;
    private readonly NotifierOptions _options;
    private readonly ILogger<WebSocketGatewayHostedService> _logger;
    private HttpListener? _listener;

    public WebSocketGatewayHostedService(WebSocketGateway gateway, NotifyRepository repo,
        IOptions<NotifierOptions> options, ILogger<WebSocketGatewayHostedService> logger)
    {
        _gateway = gateway;
        _repo = repo;
        _options = options.Value;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _listener = new HttpListener();
        // C6-2 生产加固：监听地址可配置。生产部署应配 Notifier__ListenHost=127.0.0.1 并前置
        // nginx/caddy TLS 反代（HttpListener 不支持 wss，必须由反代终结 TLS），
        // 使明文端口仅回环可达、杜绝旁路明文接入；默认 "*" 保持内网直连兼容。
        _listener.Prefixes.Add($"http://{_options.ListenHost}:{_options.ListenPort}/notify/");
        _listener.Start();
        _logger.LogInformation("[Gateway] WebSocket 网关已启动 ws://{Host}:{Port}/notify/", _options.ListenHost, _options.ListenPort);

        // 心跳清理：30s 一轮，剔除已断开的会话
        _ = Task.Run(() => CleanupLoop(stoppingToken), stoppingToken);

        while (!stoppingToken.IsCancellationRequested)
        {
            HttpListenerContext ctx;
            try
            {
                ctx = await _listener.GetContextAsync();
            }
            catch (Exception ex) when (ex is HttpListenerException or ObjectDisposedException || stoppingToken.IsCancellationRequested)
            {
                break;
            }
            var path = ctx.Request.Url!.AbsolutePath.TrimEnd('/');
            if (!ctx.Request.IsWebSocketRequest || !path.Equals("/notify", StringComparison.OrdinalIgnoreCase))
            {
                ctx.Response.StatusCode = 400;
                ctx.Response.Close();
                continue;
            }
            _ = Task.Run(() => HandleClientAsync(ctx, stoppingToken), stoppingToken);
        }
    }

    private async Task HandleClientAsync(HttpListenerContext ctx, CancellationToken ct)
    {
        WebSocketContext? wsCtx = null;
        try
        {
            wsCtx = await ctx.AcceptWebSocketAsync(null, 64 * 1024, keepAliveInterval: TimeSpan.FromSeconds(30));
        }
        catch (Exception ex)
        {
            _logger.LogWarning("[Gateway] WebSocket 升级失败: {Error}", ex.Message);
            ctx.Response.StatusCode = 400;
            ctx.Response.Close();
            return;
        }

        var socket = wsCtx.WebSocket;
        ClientSession? session = null;
        try
        {
            // 注册：首帧必须是 register（token 校验）
            var first = await _gateway.ReceiveAsync(socket, ct);
            if (first == null) return;
            if (first.Op != WsOps.Register || !_gateway.ValidateToken(first.Token))
            {
                _logger.LogWarning("[Gateway] 注册被拒绝（token 缺失/错误）remote={Remote}", ctx.Request.RemoteEndPoint);
                await _gateway.SendAsync(socket, new WsMessage { Op = "rejected" });
                await socket.CloseAsync(WebSocketCloseStatus.PolicyViolation, "invalid token", CancellationToken.None);
                return;
            }

            session = new ClientSession
            {
                Socket = socket,
                Machine = first.Machine ?? $"unknown-{ctx.Request.RemoteEndPoint}",
                Extensions = first.Extensions ?? new List<string>(),
                User = first.User
            };
            _gateway.Register(session);

            // 离线补推：machine + user 名下 pending 事件
            var pending = await PushPendingAsync(socket, "machine", session.Machine, ct);
            if (!string.IsNullOrEmpty(session.User))
                pending += await PushPendingAsync(socket, "user", session.User!, ct);
            await _gateway.SendAsync(socket, new WsMessage { Op = WsOps.Registered, Pending = pending });

            // 消息循环：ack / ping
            while (socket.State == WebSocketState.Open && !ct.IsCancellationRequested)
            {
                var msg = await _gateway.ReceiveAsync(socket, ct);
                if (msg == null) break;
                switch (msg.Op)
                {
                    case WsOps.Ack when msg.Id.HasValue:
                        // C6-3 修复：ack 附带会话归属校验（delivery 的 machine/user 必须与本会话
                        // 匹配，防枚举 deliveryId 冒认他人投递）；不匹配时仓储侧静默忽略
                        await _repo.MarkAckedAsync(msg.Id.Value, session.Machine, session.User);
                        break;
                    case WsOps.Ping:
                        await _gateway.SendAsync(socket, new WsMessage { Op = WsOps.Pong });
                        break;
                }
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[Gateway] 客户端处理异常 machine={Machine}", session?.Machine);
        }
        finally
        {
            if (session != null) _gateway.Unregister(socket);
        }
    }

    private async Task<int> PushPendingAsync(WebSocket socket, string targetType, string targetValue, CancellationToken ct)
    {
        var pendings = await _repo.GetPendingAsync(targetType, targetValue);
        foreach (var (deliveryId, e, _) in pendings)
        {
            try
            {
                await _gateway.SendEventAsync(socket, e, deliveryId);
                // 送达确认以客户端 ack 为准（ack=托盘已收到）：不在此标记 delivered，
                // 未 ack 的事件保持 pending，客户端重连后重推（客户端按事件 id 去重防重复弹窗）
            }
            catch (Exception ex)
            {
                await _repo.MarkFailedAsync(deliveryId, ex.Message);
            }
        }
        return pendings.Count;
    }

    private async Task CleanupLoop(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            await Task.Delay(TimeSpan.FromSeconds(30), ct);
            foreach (var s in _gateway.SessionsSnapshot())
            {
                if (s.Socket.State != WebSocketState.Open)
                    _gateway.Unregister(s.Socket);
            }
        }
    }

    public override async Task StopAsync(CancellationToken cancellationToken)
    {
        _listener?.Stop();
        await base.StopAsync(cancellationToken);
    }
}
