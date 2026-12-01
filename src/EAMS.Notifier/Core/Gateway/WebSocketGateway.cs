using System.Collections.Concurrent;
using System.Net.WebSockets;
using System.Text;
using System.Text.Json;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Storage;
using Microsoft.Extensions.Options;

namespace EAMS.Notifier.Core.Gateway;

/// <summary>
/// WebSocket 推送网关会话：一个客户端连接 = 一次注册（machine + extensions + user）。
/// 仅做连接状态与帧收发；业务（补推/ack 落库）由 GatewayHostedService 处理。
/// </summary>
public class ClientSession
{
    public WebSocket Socket { get; init; } = null!;
    public string Machine { get; set; } = string.Empty;
    public List<string> Extensions { get; set; } = new();
    public string? User { get; set; }
    public DateTimeOffset ConnectedAt { get; init; } = DateTimeOffset.UtcNow;

    /// <summary>
    /// C6-1 修复：WebSocket 协议不允许并发写（同一连接同时只允许一个未完成的 Send）。
    /// 即时推送、离线补推、pong 应答分属不同任务，全部发送必须经此锁按会话串行化，
    /// 否则将抛 "已有一个未完成的发送" 异常导致连接被误断。
    /// </summary>
    public SemaphoreSlim SendLock { get; } = new(1, 1);
}

/// <summary>
/// 推送网关核心（设计文档 4.3/7）：
/// - 客户端主动外连注册（token 校验），按 machine/user 建索引；
/// - 事件推送 + 客户端 ack；
/// - 心跳超时清理；在线查询。
/// </summary>
public class WebSocketGateway
{
    private readonly ConcurrentDictionary<string, ClientSession> _byMachine = new();
    private readonly ConcurrentDictionary<string, ClientSession> _byUser = new();
    private readonly ConcurrentDictionary<WebSocket, ClientSession> _sessions = new();
    private readonly HashSet<string> _tokens = new(StringComparer.Ordinal);
    private readonly JsonSerializerOptions _json;
    private readonly ILogger<WebSocketGateway> _logger;

    public WebSocketGateway(IOptions<NotifierOptions> options, JsonSerializerOptions json, ILogger<WebSocketGateway> logger)
    {
        // C6-2：准入凭据集合（SharedToken 兼容旧配置 + SharedTokens 多凭据），空配置 fail-closed
        var opts = options.Value;
        if (!string.IsNullOrEmpty(opts.SharedToken)) _tokens.Add(opts.SharedToken);
        foreach (var t in opts.SharedTokens)
            if (!string.IsNullOrEmpty(t)) _tokens.Add(t);
        _json = json;
        _logger = logger;
    }

    public bool ValidateToken(string? token) =>
        !string.IsNullOrEmpty(token) && _tokens.Contains(token);

    public void Register(ClientSession session)
    {
        _sessions[session.Socket] = session;
        if (!string.IsNullOrEmpty(session.Machine)) _byMachine[session.Machine] = session;
        if (!string.IsNullOrEmpty(session.User)) _byUser[session.User] = session;
        _logger.LogInformation("[Gateway] 客户端注册 machine={Machine} extensions={Ext} user={User} 总连接={Count}",
            session.Machine, string.Join(",", session.Extensions), session.User, _sessions.Count);
    }

    public void Unregister(WebSocket socket)
    {
        if (!_sessions.TryRemove(socket, out var s)) return;
        if (!string.IsNullOrEmpty(s.Machine) && _byMachine.TryGetValue(s.Machine, out var m) && ReferenceEquals(m, s))
            _byMachine.TryRemove(s.Machine, out _);
        if (!string.IsNullOrEmpty(s.User) && _byUser.TryGetValue(s.User, out var u) && ReferenceEquals(u, s))
            _byUser.TryRemove(s.User, out _);
        _logger.LogInformation("[Gateway] 客户端断开 machine={Machine} 剩余连接={Count}", s.Machine, _sessions.Count);
    }

    public bool TryGetMachine(string machine, out WebSocket socket)
    {
        socket = null!;
        return _byMachine.TryGetValue(machine, out var s) && s.Socket.State == WebSocketState.Open && (socket = s.Socket) is not null;
    }

    public bool TryGetUser(string user, out WebSocket socket)
    {
        socket = null!;
        return _byUser.TryGetValue(user, out var s) && s.Socket.State == WebSocketState.Open && (socket = s.Socket) is not null;
    }

    /// <summary>按分机号找在线客户端（来电按振铃分机直投）</summary>
    public bool TryGetByExtension(string extension, out WebSocket socket)
    {
        socket = null!;
        foreach (var s in _sessions.Values)
        {
            if (s.Socket.State == WebSocketState.Open && s.Extensions.Contains(extension, StringComparer.OrdinalIgnoreCase))
            {
                socket = s.Socket;
                return true;
            }
        }
        return false;
    }

    public ClientSession? GetSession(WebSocket socket) => _sessions.TryGetValue(socket, out var s) ? s : null;

    /// <summary>当前全部会话快照（心跳清理用）</summary>
    public List<ClientSession> SessionsSnapshot() => _sessions.Values.ToList();

    public async Task SendEventAsync(WebSocket socket, NotifyEvent e, long deliveryId)
    {
        var msg = new WsMessage { Op = WsOps.Event, Id = deliveryId, Event = e };
        await SendAsync(socket, msg);
    }

    /// <summary>
    /// C6-1 修复：所有发送经会话级发送锁串行化（WebSocket 不允许并发写）。
    /// 会话不在注册表（已断开）时直接发送——上层按异常处理；发送带 30s 超时，防止慢客户端挂住锁。
    /// </summary>
    public async Task SendAsync(WebSocket socket, WsMessage msg)
    {
        var bytes = JsonSerializer.SerializeToUtf8Bytes(msg, _json);
        ClientSession? session = _sessions.TryGetValue(socket, out var s) ? s : null;
        if (session == null)
        {
            await SendCoreAsync(socket, bytes);
            return;
        }
        await session.SendLock.WaitAsync();
        try
        {
            await SendCoreAsync(socket, bytes);
        }
        finally
        {
            session.SendLock.Release();
        }
    }

    private static async Task SendCoreAsync(WebSocket socket, byte[] bytes)
    {
        using var timeoutCts = new CancellationTokenSource(TimeSpan.FromSeconds(30));
        await socket.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, timeoutCts.Token);
    }

    /// <summary>读一帧（跨分片拼接），连接关闭返回 null</summary>
    public async Task<WsMessage?> ReceiveAsync(WebSocket socket, CancellationToken ct)
    {
        var buffer = new byte[16 * 1024];
        using var ms = new MemoryStream();
        while (true)
        {
            var result = await socket.ReceiveAsync(new ArraySegment<byte>(buffer), ct);
            if (result.MessageType == WebSocketMessageType.Close)
            {
                await socket.CloseAsync(WebSocketCloseStatus.NormalClosure, null, CancellationToken.None);
                return null;
            }
            ms.Write(buffer, 0, result.Count);
            if (result.EndOfMessage)
            {
                try
                {
                    return JsonSerializer.Deserialize<WsMessage>(Encoding.UTF8.GetString(ms.ToArray()), _json);
                }
                catch (JsonException ex)
                {
                    _logger.LogWarning("[Gateway] 非法 WS 帧: {Error}", ex.Message);
                    return new WsMessage { Op = "" };
                }
            }
        }
    }
}
