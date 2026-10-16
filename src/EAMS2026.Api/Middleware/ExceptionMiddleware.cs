using System.Net;
using System.Text.Json;
using Npgsql;

namespace EAMS2026.Api.Middleware;

/// <summary>
/// 全局异常处理中间件。
/// 捕获所有未处理的异常，将其转换为统一的 JSON 错误响应格式。
///
/// 异常映射规则：
/// - KeyNotFoundException       → 404 "请求的资源不存在"
/// - UnauthorizedAccessException → 401 "无权限访问"
/// - ArgumentException          → 400 参数错误消息
/// - PostgresException(数据库约束违反) → 400 + 具体中文原因（业务可恢复错误，前端显示真实原因）
/// - 其他所有异常               → 500 "服务器内部错误，请稍后重试"
///
/// 注：此中间件必须在管道中尽早注册（在 UseRouting 之前），才能捕获后续所有中间件的异常。
/// </summary>
public class ExceptionMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<ExceptionMiddleware> _logger;
    private readonly IWebHostEnvironment _env;

    public ExceptionMiddleware(RequestDelegate next, ILogger<ExceptionMiddleware> logger, IWebHostEnvironment env)
    {
        _next = next;
        _logger = logger;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        try
        {
            await _next(context);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "发生未处理的异常: {Message}", ex.Message);
            await HandleExceptionAsync(context, ex);
        }
    }

    private async Task HandleExceptionAsync(HttpContext context, Exception exception)
    {
        context.Response.ContentType = "application/json";

        var (statusCode, message) = MapException(exception);

        context.Response.StatusCode = (int)statusCode;

        var response = new Dictionary<string, object>
        {
            { "success", false },
            { "message", message },
            { "statusCode", (int)statusCode }
        };

        if (_env.IsDevelopment() && statusCode == HttpStatusCode.InternalServerError)
        {
            response["detail"] = exception.ToString();
        }

        await context.Response.WriteAsync(JsonSerializer.Serialize(response, new JsonSerializerOptions
        {
            PropertyNamingPolicy = JsonNamingPolicy.CamelCase
        }));
    }

    /// <summary>
    /// 异常 → (HTTP状态码, 中文消息) 映射。
    /// B-EMP 修复：数据库约束违反（PostgresException）属业务可恢复错误，
    /// 映射为 400 + 具体中文原因，前端据此显示真实错误（不再笼统显示"服务器内部错误"）。
    /// 安全注意：绝不透传 PostgresException.Detail（可能含敏感数据/表内容），仅按 SqlState 给中文说明。
    /// </summary>
    private static (HttpStatusCode StatusCode, string Message) MapException(Exception exception)
    {
        switch (exception)
        {
            case KeyNotFoundException:
                return (HttpStatusCode.NotFound, "请求的资源不存在");
            case UnauthorizedAccessException:
                return (HttpStatusCode.Unauthorized, "无权限访问");
            case ArgumentException argEx:
                return (HttpStatusCode.BadRequest, argEx.Message);
            case InvalidOperationException ioEx:
                // 业务可恢复错误（如"写入 U8 勾选中间表失败""调用 U8 生成存储过程失败"）→
                // 400 + 具体中文原因，前端据此显示真实错误（不再笼统显示"服务器内部错误"）。
                // 消息均为服务层书写的中文业务文案，不含敏感信息。
                return (HttpStatusCode.BadRequest, ioEx.Message);
            case PostgresException pgEx:
                // 数据库约束违反 → 400 + 中文原因（勿改回笼统 500，否则前端只显示"服务器内部错误"）
                return pgEx.SqlState switch
                {
                    "23503" => (HttpStatusCode.BadRequest, "操作失败：该记录仍被其他数据引用，请先清理关联数据后再操作"),
                    "23505" => (HttpStatusCode.BadRequest, "操作失败：数据已存在，存在唯一性冲突"),
                    "23502" => (HttpStatusCode.BadRequest, "操作失败：必填字段不能为空"),
                    "23514" => (HttpStatusCode.BadRequest, "操作失败：数据违反检查约束"),
                    "22001" => (HttpStatusCode.BadRequest, "操作失败：字段值超出允许长度"),
                    "22P02" => (HttpStatusCode.BadRequest, "操作失败：输入数据格式不正确"),
                    _ => (HttpStatusCode.InternalServerError, "服务器内部错误，请稍后重试")
                };
            default:
                return (HttpStatusCode.InternalServerError, "服务器内部错误，请稍后重试");
        }
    }
}