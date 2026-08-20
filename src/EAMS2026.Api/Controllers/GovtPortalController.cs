using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.StaticFiles;

namespace EAMS2026.Api.Controllers;

/// <summary>
/// 政采订单静态站门户控制器。
/// - /gpo：新访问入口（地址不含 /sdzc，满足外部访问要求）
/// - /sdzc：兼容前缀——静态站 index.html 内部资源引用为绝对路径 /sdzc/sdzc_files/...，
///   为不改动 307KB 打包产物而保留该前缀，同样受登录保护
/// 两个前缀均要求登录（JWT Header 或 eams_token Cookie），实现"有权限访问"。
/// 资源根目录：配置 GovStatic:RootPath，缺省从仓库 web-static/sdzcOrder 读取。
/// </summary>
[ApiController]
[Authorize]
public class GovtPortalController : ControllerBase
{
    private readonly IConfiguration _configuration;
    private readonly IWebHostEnvironment _env;
    private readonly FileExtensionContentTypeProvider _contentTypeProvider = new();

    public GovtPortalController(IConfiguration configuration, IWebHostEnvironment env)
    {
        // 注意：不在构造函数解析静态站路径——目录缺失时抛异常会导致整个 API 启动失败。
        // 改为首次请求时惰性解析，缺失时仅本接口返回 503，不影响其他模块。
        _configuration = configuration;
        _env = env;
    }

    /// <summary>解析静态站根目录；未找到返回 null（不抛异常）</summary>
    private string? TryResolveRootPath()
    {
        var candidates = new List<string>();
        var configured = _configuration["GovStatic:RootPath"];
        if (!string.IsNullOrWhiteSpace(configured))
            candidates.Add(configured);
        // 开发/发布常见位置：仓库根 web-static/sdzcOrder、发布目录 wwwroot/gpo
        candidates.Add(Path.Combine(_env.ContentRootPath, "..", "..", "web-static", "sdzcOrder"));
        candidates.Add(Path.Combine(_env.ContentRootPath, "wwwroot", "gpo"));

        foreach (var c in candidates)
        {
            var full = Path.GetFullPath(c);
            if (Directory.Exists(full)) return full;
        }
        return null;
    }

    [HttpGet]
    [Route("gpo/{**path}")]
    [Route("sdzc/{**path}")]
    public IActionResult Serve(string? path)
    {
        var rootPath = TryResolveRootPath();
        if (rootPath == null)
        {
            // 静态站未部署：仅本接口报错，不抛异常（避免拖垮 API 启动）
            return StatusCode(503, new
            {
                success = false,
                message = "政采静态站未部署：请配置 GovStatic:RootPath 或部署 web-static/sdzcOrder"
            });
        }

        // 默认文档：访问 /gpo 或 /gpo/ 时返回 index.html
        var relative = string.IsNullOrWhiteSpace(path) ? "index.html" : path.Replace('\\', '/');
        var fullPath = Path.GetFullPath(Path.Combine(rootPath, relative));

        // 路径穿越防护：解析后必须仍在根目录内
        var rootPrefix = rootPath.TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
        if (!fullPath.StartsWith(rootPrefix, StringComparison.OrdinalIgnoreCase))
            return NotFound();

        // 注意：不能写 File.Exists —— ControllerBase.File 是方法；也不能写 System.IO.File ——
        // 会与同级命名空间 EAMS2026.Api.Controllers.System 冲突；用 global:: 强制全局解析
        if (!global::System.IO.File.Exists(fullPath))
            return NotFound();

        var contentType = _contentTypeProvider.TryGetContentType(fullPath, out var ct)
            ? ct
            : "application/octet-stream";

        // 文本类资源显式附加 UTF-8：FileExtensionContentTypeProvider 对 .html 返回 "text/html"
        // 不含 charset，中文 Windows 下浏览器会按系统默认编码(GBK)解码 UTF-8 内容导致乱码。
        if (IsTextualContent(fullPath) && !contentType.Contains("charset=", StringComparison.OrdinalIgnoreCase))
        {
            contentType += "; charset=utf-8";
        }

        return PhysicalFile(fullPath, contentType);
    }

    /// <summary>判断是否为文本类资源（需显式声明 charset）</summary>
    private static bool IsTextualContent(string fullPath)
    {
        var ext = Path.GetExtension(fullPath);
        return ext.Equals(".html", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".htm", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".css", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".js", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".mjs", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".json", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".svg", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".txt", StringComparison.OrdinalIgnoreCase)
            || ext.Equals(".xml", StringComparison.OrdinalIgnoreCase);
    }
}
