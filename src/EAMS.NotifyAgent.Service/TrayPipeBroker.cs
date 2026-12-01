using System.Collections.Concurrent;
using System.IO.Pipes;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Text.Json;
using EAMS.Notifier.Contracts;
using Microsoft.Extensions.Logging;

namespace EAMS.NotifyAgent.Service;

/// <summary>
/// 服务 ↔ 托盘 命名管道代理（ack 语义改造核心组件）。
/// 协议（InOut 管道，UTF-8 行分帧）：
///   托盘连接后先发 READY；此后服务写事件 JSON 行 → 托盘展示气泡后回 OK 行；
///   托盘掉线（崩溃/退出）被服务探测，未确认事件回补弹队列，托盘重连(READY)后按序补弹。
/// 语义：TryForwardAsync=true = 托盘已确认收到（此时服务才向中间件 ack）。
/// </summary>
public class TrayPipeBroker : IDisposable
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull
    };

    private readonly string _pipeName;
    private readonly ILogger _logger;
    private readonly ConcurrentQueue<(long DeliveryId, NotifyEvent Evt)> _backlog = new();
    private readonly SemaphoreSlim _pipeLock = new(1, 1);

    private NamedPipeServerStream? _active;

    /// <summary>事件经管道确认送达托盘（含补弹队列交付）后触发——用于向中间件补 ack</summary>
    public event Action<long>? Delivered;

    public TrayPipeBroker(string pipeName, ILogger logger)
    {
        _pipeName = pipeName;
        _logger = logger;
    }

    public void Start(CancellationToken ct)
    {
        _ = Task.Run(() => ListenLoopAsync(ct), ct);
    }

    /// <summary>常驻监听：单会话制——等托盘连接(READY) → 补弹积压 → 掉线后重建监听</summary>
    private async Task ListenLoopAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            // C6-4 修复：显式管道 ACL——默认构造允许任意本机进程连接并伪造 READY/OK 或注入事件，
            // 此处收紧为 SYSTEM/管理员全控 + 已认证用户读写（托盘以交互用户运行；匿名/来宾被拒）。
            // 注：PipeSecurity 带 ACL 的管道由 NamedPipeServerStreamAcl.Create 工厂创建（ref pack 内置）。
            var security = new PipeSecurity();
            security.AddAccessRule(new PipeAccessRule(
                new SecurityIdentifier(WellKnownSidType.LocalSystemSid, null),
                PipeAccessRights.FullControl, AccessControlType.Allow));
            security.AddAccessRule(new PipeAccessRule(
                new SecurityIdentifier(WellKnownSidType.BuiltinAdministratorsSid, null),
                PipeAccessRights.FullControl, AccessControlType.Allow));
            security.AddAccessRule(new PipeAccessRule(
                new SecurityIdentifier(WellKnownSidType.AuthenticatedUserSid, null),
                PipeAccessRights.ReadWrite, AccessControlType.Allow));

            var server = NamedPipeServerStreamAcl.Create(_pipeName, PipeDirection.InOut,
                NamedPipeServerStream.MaxAllowedServerInstances,
                PipeTransmissionMode.Byte, PipeOptions.Asynchronous,
                inBufferSize: 0, outBufferSize: 0, security);
            try
            {
                using var waitCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
                waitCts.CancelAfter(TimeSpan.FromSeconds(3)); // 周期醒来检查取消
                await server.WaitForConnectionAsync(waitCts.Token);
            }
            catch (OperationCanceledException)
            {
                server.Dispose();
                if (ct.IsCancellationRequested) return; // 服务停止才退出；3s 超时唤醒继续重建监听
                continue;
            }

            // 握手：托盘先发 READY
            try
            {
                var ready = await ReadLineAsync(server, TimeSpan.FromSeconds(5), ct);
                if (!string.Equals(ready, "READY", StringComparison.OrdinalIgnoreCase))
                    throw new IOException($"握手异常: {ready}");
            }
            catch (OperationCanceledException) { server.Dispose(); return; }
            catch (Exception ex)
            {
                _logger.LogWarning("[Agent] 托盘握手失败，重建监听: {Msg}", ex.Message);
                server.Dispose();
                continue;
            }

            _active = server;
            _logger.LogWarning("[Agent] 托盘已连接（管道就绪），积压 {Count} 条待补弹", _backlog.Count);

            // 补弹积压（失败项 TryForwardAsync 内部已回队）
            while (_backlog.TryDequeue(out var item))
            {
                if (!await TryForwardAsync(item.DeliveryId, item.Evt, ct)) break;
            }

            // 在线看护：等待掉线（TryForwardAsync 失败会将 _active 置空）
            while (!ct.IsCancellationRequested && _active == server)
            {
                await Task.Delay(500, ct);
            }
            server.Dispose();
        }
    }

    /// <summary>尝试把事件交给在线托盘；成功（托盘回 OK）=true；不在线/失败=false（事件入补弹队列）</summary>
    public async Task<bool> TryForwardAsync(long deliveryId, NotifyEvent evt, CancellationToken ct)
    {
        await _pipeLock.WaitAsync(ct);
        try
        {
            var pipe = _active;
            if (pipe == null || !pipe.IsConnected)
            {
                _active = null;
                _backlog.Enqueue((deliveryId, evt));
                return false;
            }

            try
            {
                var line = JsonSerializer.Serialize(evt, JsonOpts) + "\n";
                var bytes = Encoding.UTF8.GetBytes(line);
                await pipe.WriteAsync(bytes, ct);
                await pipe.FlushAsync(ct);

                var resp = await ReadLineAsync(pipe, TimeSpan.FromSeconds(10), ct);
                if (!string.Equals(resp, "OK", StringComparison.OrdinalIgnoreCase))
                    throw new IOException($"托盘应答异常: {resp}");

                Delivered?.Invoke(deliveryId);
                return true;
            }
            catch (OperationCanceledException) when (ct.IsCancellationRequested)
            {
                _backlog.Enqueue((deliveryId, evt));
                throw;
            }
            catch (Exception ex)
            {
                _logger.LogWarning("[Agent] 管道交付失败，事件回队待补弹: {Msg}", ex.Message);
                _active = null;
                try { pipe.Dispose(); } catch { /* 忽略 */ }
                _backlog.Enqueue((deliveryId, evt));
                return false;
            }
        }
        finally
        {
            _pipeLock.Release();
        }
    }

    /// <summary>读一行（UTF-8 字节流按 \n 分帧），超时/关闭抛异常</summary>
    private static async Task<string> ReadLineAsync(PipeStream pipe, TimeSpan timeout, CancellationToken ct)
    {
        using var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeoutCts.CancelAfter(timeout);
        var buf = new byte[1];
        var bytes = new List<byte>(256);
        while (true)
        {
            var n = await pipe.ReadAsync(buf, timeoutCts.Token);
            if (n == 0) throw new IOException("对端关闭管道");
            if (buf[0] == (byte)'\n') return Encoding.UTF8.GetString(bytes.ToArray());
            if (bytes.Count > 64 * 1024) throw new IOException("行超长");
            bytes.Add(buf[0]);
        }
    }

    public void Dispose()
    {
        try { _active?.Dispose(); } catch { /* 忽略 */ }
        _pipeLock.Dispose();
    }
}
