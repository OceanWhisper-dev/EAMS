using EAMS2026.Api.Services.PdfTool;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

/// <summary>
/// 信创PDF工具箱（XCPDF）版本管理控制器。
/// 清单接口任意登录用户可读（工具箱菜单入口需要）；升级/上传/切换/删除仅 pdf-tool:manage 权限。
/// </summary>
[ApiController]
[Route("api/system/pdf-tool")]
[Authorize]
public class PdfToolController : BaseController
{
    private readonly IPdfToolService _service;
    public PdfToolController(IPdfToolService service) { _service = service; }

    /// <summary>读取版本清单（当前版本 + 已保留版本列表）</summary>
    [HttpGet("manifest")]
    public async Task<IActionResult> GetManifest()
        => Success(await _service.GetManifestAsync());

    /// <summary>检测官网最新版本号（仅返回版本号，不下载；供管理页提示用）</summary>
    [HttpGet("check-latest")]
    [Authorize(Policy = "pdf-tool:manage")]
    public async Task<IActionResult> CheckLatest()
    {
        var version = await _service.CheckLatestVersionAsync();
        return Success(new { latestVersion = version });
    }

    /// <summary>上传新版本 HTML（官网手动下载后上传；校验内容版本号）</summary>
    [HttpPost("upload")]
    [Authorize(Policy = "pdf-tool:manage")]
    [RequestSizeLimit(20 * 1024 * 1024)] // 单文件 HTML 一般 1~2MB，20MB 上限已足够宽裕
    public async Task<IActionResult> Upload(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return Fail("请选择要上传的工具箱 HTML 文件");
        var (ok, msg) = await _service.UploadAsync(file.OpenReadStream(), file.FileName);
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>一键升级：从官网直取最新版入库；失败时提示走手动上传通道</summary>
    [HttpPost("upgrade")]
    [Authorize(Policy = "pdf-tool:manage")]
    public async Task<IActionResult> Upgrade()
    {
        var (ok, msg) = await _service.UpgradeAsync();
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>切换当前生效版本（回滚）</summary>
    [HttpPost("switch/{version}")]
    [Authorize(Policy = "pdf-tool:manage")]
    public async Task<IActionResult> Switch(string version)
    {
        var (ok, msg) = await _service.SwitchAsync(version);
        return ok ? Success(msg) : Fail(msg);
    }

    /// <summary>删除指定历史版本（当前生效版本不可删）</summary>
    [HttpDelete("{version}")]
    [Authorize(Policy = "pdf-tool:manage")]
    public async Task<IActionResult> Delete(string version)
    {
        var (ok, msg) = await _service.DeleteAsync(version);
        return ok ? Success(msg) : Fail(msg);
    }
}
