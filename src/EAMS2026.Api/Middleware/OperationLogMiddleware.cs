using System.Security.Claims;
using System.Text.Json;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;

namespace EAMS2026.Api.Middleware;

/// <summary>
/// P1-4 修复：带容量上限的响应体缓冲包装流。
/// 未超上限时写入内存缓冲（供操作日志检查）；写入量跨过上限的瞬间，把已缓冲内容
/// 直通到底层原始流并转为直通模式——大响应不再整体驻留内存，也根除
/// "已缓冲 N 字节却只发送截断提示"导致的 Content-Length 不一致（客户端挂起）问题。
/// </summary>
internal sealed class ThresholdBufferedStream : Stream
{
    private readonly Stream _inner;
    private readonly MemoryStream _buffer;
    private readonly long _maxBufferedBytes;
    private bool _passthrough;

    public ThresholdBufferedStream(Stream inner, long maxBufferedBytes)
    {
        _inner = inner;
        _maxBufferedBytes = maxBufferedBytes;
        _buffer = new MemoryStream();
    }

    /// <summary>是否已超限进入直通模式（此后不再有完整缓冲，操作日志跳过）</summary>
    public bool ExceededLimit => _passthrough;

    /// <summary>
    /// 把内存缓冲重放到原始流（finally 回放专用）。
    /// 回归历史：8315a11(P1-4) 引入本流后 finally 仍用 v0.4 的 CopyToAsync——
    /// 本流 CanRead=false 使 CopyToAsync 必抛 NotSupportedException，全部 ≤10MB 写操作炸掉。
    /// 回放必须走本方法（直接操作内部 MemoryStream，绕过 Read）。
    /// </summary>
    public async Task ReplayBufferedToAsync(Stream destination)
    {
        _buffer.Seek(0, SeekOrigin.Begin);
        await _buffer.CopyToAsync(destination).ConfigureAwait(false);
    }

    // ⚠️ 历史回归点（勿改回）：CanRead 必须保持 false、Read 必须保持抛异常——
    // 本流的存在意义是拦截管道中途对响应体的读取。同时因此**绝不能**对本流调用
    // CopyToAsync/CopyTo（它们要 Read 源流）——8315a11(P1-4) 重构时 finally 沿用了
    // v0.4 的 CopyToAsync 写法，导致所有响应 ≤10MB 的写操作在回放时抛
    // "Stream does not support reading"、响应数据全丢（v0.4 用可读的 MemoryStream
    // 捕获所以当时测试正常）。回放一律走 ReplayBufferedToAsync。
    public override bool CanRead => false;
    public override bool CanSeek => !_passthrough;
    public override bool CanWrite => true;
    public override long Length => _passthrough ? _inner.Length : _buffer.Length;

    public override long Position
    {
        get => _passthrough ? _inner.Position : _buffer.Position;
        set => Seek(value, SeekOrigin.Begin);
    }

    public override void Flush()
    {
        _buffer.Flush();
        if (_passthrough) _inner.Flush();
    }

    public override int Read(byte[] buffer, int offset, int count) => throw new NotSupportedException();

    public override long Seek(long offset, SeekOrigin origin)
    {
        if (_passthrough) throw new NotSupportedException();
        return _buffer.Seek(offset, origin);
    }

    public override void SetLength(long value)
    {
        if (_passthrough) throw new NotSupportedException();
        _buffer.SetLength(value);
    }

    public override void Write(byte[] buffer, int offset, int count)
    {
        if (!_passthrough && _buffer.Length + count > _maxBufferedBytes) SwitchToPassthrough();
        if (_passthrough) _inner.Write(buffer, offset, count);
        else _buffer.Write(buffer, offset, count);
    }

    public override async ValueTask WriteAsync(ReadOnlyMemory<byte> buffer, CancellationToken cancellationToken = default)
    {
        if (!_passthrough && _buffer.Length + buffer.Length > _maxBufferedBytes) await SwitchToPassthroughAsync();
        if (_passthrough) await _inner.WriteAsync(buffer, cancellationToken).ConfigureAwait(false);
        else await _buffer.WriteAsync(buffer, cancellationToken).ConfigureAwait(false);
    }

    public override async Task WriteAsync(byte[] buffer, int offset, int count, CancellationToken cancellationToken = default)
    {
        if (!_passthrough && _buffer.Length + count > _maxBufferedBytes) await SwitchToPassthroughAsync();
        if (_passthrough) await _inner.WriteAsync(buffer, offset, count, cancellationToken).ConfigureAwait(false);
        else await _buffer.WriteAsync(buffer, offset, count, cancellationToken).ConfigureAwait(false);
    }

    private void SwitchToPassthrough()
    {
        _passthrough = true;
        _buffer.Seek(0, SeekOrigin.Begin);
        _buffer.CopyTo(_inner);
    }

    private async Task SwitchToPassthroughAsync()
    {
        _passthrough = true;
        _buffer.Seek(0, SeekOrigin.Begin);
        await _buffer.CopyToAsync(_inner).ConfigureAwait(false);
    }

    protected override void Dispose(bool disposing)
    {
        // 不 Dispose _inner（所有权在 Kestrel）；仅释放内存缓冲
        if (disposing) _buffer.Dispose();
        base.Dispose(disposing);
    }
}

public class OperationLogMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<OperationLogMiddleware> _logger;
    private const int MaxResponseBodyBytes = 10 * 1024 * 1024; // 10MB 上限，超过则不缓冲
    private static readonly HashSet<string> _skipPaths = new()
    {
        "/api/auth/login",
        "/api/auth/profile",
        "/api/health",
        "/api/erp/reports/preview",
        "/api/erp/reports/execute",
        "/swagger",
        "/favicon.ico",
        // 政采静态站：/gpo 入口与 /sdzc 内部资源均属静态资源，不写操作日志
        "/gpo",
        "/sdzc",
        ".js",
        ".css",
        ".png",
        ".jpg",
        ".jpeg",
        ".gif",
        ".ico",
        ".svg",
        ".woff",
        ".woff2",
        ".ttf",
        ".eot"
    };

    public OperationLogMiddleware(RequestDelegate next, ILogger<OperationLogMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        var path = context.Request.Path.Value?.ToLowerInvariant() ?? "";
        var method = context.Request.Method;
        var isWriteOperation = method is "POST" or "PUT" or "DELETE" or "PATCH";

        if (ShouldSkipLogging(path))
        {
            await _next(context);
            return;
        }

        var startTime = DateTime.UtcNow;

        // GET 请求：直接透传，不缓冲响应体（节省内存）
        if (!isWriteOperation)
        {
            await _next(context);
            if (context.Response.StatusCode >= 200 && context.Response.StatusCode < 300)
            {
                await LogOperationAsync(context, path, startTime);
            }
            return;
        }

        // 写入操作（POST/PUT/DELETE/PATCH）：经带上限的缓冲流包装。
        // P1-4 修复：未超上限时整体缓冲供日志检查；跨过上限瞬间直通原始流，
        // 大响应不再整体驻留内存，客户端也始终收到完整原始响应（无截断/挂起）。
        var originalBodyStream = context.Response.Body;
        var wrapper = new ThresholdBufferedStream(originalBodyStream, MaxResponseBodyBytes);
        context.Response.Body = wrapper;

        try
        {
            await _next(context);
        }
        finally
        {
            context.Response.Body = originalBodyStream;
            if (!wrapper.ExceededLimit)
            {
                await wrapper.ReplayBufferedToAsync(originalBodyStream);
            }
        }

        if (!wrapper.ExceededLimit && context.Response.StatusCode >= 200 && context.Response.StatusCode < 300)
        {
            await LogOperationAsync(context, path, startTime);
        }
    }

    private bool ShouldSkipLogging(string path)
    {
        if (path.StartsWith("/api/operation-log"))
            return true;

        foreach (var skipPath in _skipPaths)
        {
            if (skipPath.StartsWith("/"))
            {
                if (path.StartsWith(skipPath, StringComparison.OrdinalIgnoreCase))
                    return true;
            }
            else if (skipPath.StartsWith("."))
            {
                if (path.EndsWith(skipPath, StringComparison.OrdinalIgnoreCase))
                    return true;
            }
        }

        return false;
    }

    private async Task LogOperationAsync(HttpContext context, string path, DateTime startTime)
    {
        try
        {
            var userIdClaim = context.User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
            if (string.IsNullOrEmpty(userIdClaim))
                return;

            var userId = long.TryParse(userIdClaim, out var parsedId) ? parsedId : 0;
            var username = context.User.Identity?.Name ?? "Unknown";
            var method = context.Request.Method;
            var ipAddress = context.Connection.RemoteIpAddress?.ToString() ?? "Unknown";

            var module = ExtractModule(path);
            var operation = ExtractOperation(method, path);
            var description = GenerateDescription(method, path);

            using var scope = context.RequestServices.CreateScope();
            var logRepository = scope.ServiceProvider.GetRequiredService<IOperationLogRepository>();

            await logRepository.AddAsync(new OperationLog
            {
                UserId = userId,
                Username = username,
                Module = module,
                OperationType = operation,
                Description = description,
                IpAddress = ipAddress
            });
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "操作日志记录失败: {Path}", path);
        }
    }

    private string ExtractModule(string path)
    {
        var parts = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length >= 2 && parts[0] == "api")
        {
            var moduleName = parts[1];
            return char.ToUpper(moduleName[0]) + moduleName.Substring(1);
        }
        return "Unknown";
    }

    private string ExtractOperation(string method, string path)
    {
        return method switch
        {
            "GET" => "Query",
            "POST" => "Create",
            "PUT" => "Update",
            "DELETE" => "Delete",
            "PATCH" => "Patch",
            _ => method
        };
    }

    private string GenerateDescription(string method, string path)
    {
        var parts = path.Split('/', StringSplitOptions.RemoveEmptyEntries);
        if (parts.Length < 2)
            return $"{method} {path}";

        var resource = parts[1];
        var action = method switch
        {
            "GET" => "查询",
            "POST" => "新增",
            "PUT" => "修改",
            "DELETE" => "删除",
            "PATCH" => "部分更新",
            _ => method
        };

        return $"{action}{resource}";
    }
}