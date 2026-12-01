using System.IO.Pipes;
using System.Text;
using System.Text.Json;
using EAMS.Notifier.Contracts;

namespace EAMS.NotifyAgent.Tray;

/// <summary>
/// 命名管道客户端（InOut 行协议）：
///   连接后发 READY 握手 → 循环读事件 JSON 行 → 弹气泡 → 回 OK 行；
///   服务端关闭/掉线 → 3s 后重连（服务端 READY 握手保证重连即补弹积压事件）。
/// </summary>
public class PipeClient : IDisposable
{
    private readonly string _pipeName;
    private readonly Action<NotifyEvent> _onEvent;
    private CancellationTokenSource? _cts;

    public PipeClient(string pipeName, Action<NotifyEvent> onEvent)
    {
        _pipeName = pipeName;
        _onEvent = onEvent;
    }

    public void Start()
    {
        _cts = new CancellationTokenSource();
        _ = Task.Run(() => LoopAsync(_cts.Token));
    }

    private async Task LoopAsync(CancellationToken ct)
    {
        while (!ct.IsCancellationRequested)
        {
            NamedPipeClientStream? pipe = null;
            try
            {
                pipe = new NamedPipeClientStream(".", _pipeName, PipeDirection.InOut);
                await pipe.ConnectAsync(Timeout.Infinite, ct);

                // 握手：告知服务端已就绪（服务端借此补弹积压事件）
                var ready = Encoding.UTF8.GetBytes("READY\n");
                await pipe.WriteAsync(ready, ct);
                await pipe.FlushAsync(ct);

                // 事件循环：一行 JSON → 弹窗 → OK
                var buf = new byte[1];
                var line = new List<byte>(1024);
                while (!ct.IsCancellationRequested && pipe.IsConnected)
                {
                    int n = await pipe.ReadAsync(buf, ct);
                    if (n == 0) throw new IOException("服务端关闭管道");
                    if (buf[0] == (byte)'\n')
                    {
                        if (line.Count == 0) continue;
                        var json = Encoding.UTF8.GetString(line.ToArray());
                        line.Clear();
                        var e = JsonSerializer.Deserialize<NotifyEvent>(json,
                            new JsonSerializerOptions { PropertyNamingPolicy = JsonNamingPolicy.CamelCase });
                        if (e != null)
                        {
                            _onEvent(e);
                            var ok = Encoding.UTF8.GetBytes("OK\n");
                            await pipe.WriteAsync(ok, ct);
                            await pipe.FlushAsync(ct);
                        }
                    }
                    else
                    {
                        if (line.Count > 64 * 1024) throw new IOException("行超长");
                        line.Add(buf[0]);
                    }
                }
            }
            catch (OperationCanceledException) { break; }
            catch (Exception)
            {
                // 服务进程未运行/掉线：稍后重连
                try { await Task.Delay(3000, ct); } catch (OperationCanceledException) { break; }
            }
            finally
            {
                try { pipe?.Dispose(); } catch { /* 忽略 */ }
            }
        }
    }

    public void Dispose() => _cts?.Cancel();
}
