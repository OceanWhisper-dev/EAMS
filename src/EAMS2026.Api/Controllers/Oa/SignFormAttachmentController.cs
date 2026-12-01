using EAMS2026.Application.Common.Interfaces.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈审批附件管理（R2 拆分：原 SignFormController 中 ~/api/oa/sign-form-attachments 绝对路由独立成控制器）
/// </summary>
[ApiController]
[Route("api/oa/sign-form-attachments")]
[Authorize]
// C3 修复：模块级权限边界（与 SignFormController 对齐，防任意登录用户绕过菜单直调）
[Authorize(Policy = "oa-signform")]
public class SignFormAttachmentController : BaseController
{
    private readonly ISignFormAttachmentService _attachmentService;

    public SignFormAttachmentController(ISignFormAttachmentService attachmentService)
    {
        _attachmentService = attachmentService;
    }

    /// <summary>下载附件</summary>
    [HttpGet("{attachmentId}/download")]
    public async Task<IActionResult> DownloadAttachment(long attachmentId)
    {
        var result = await _attachmentService.DownloadAsync(attachmentId);
        if (result == null) return NotFound(new { success = false, message = "附件不存在" });
        var (data, fileName, fileType) = result.Value;
        // C5 修复：可脚本化类型（html/svg/xml 等）一律回落为 octet-stream（强制下载不内联渲染），
        // 并加 nosniff 阻止浏览器 MIME 嗅探——存量附件的 FileType 是上传时原样保存的，不能全信
        Response.Headers["X-Content-Type-Options"] = "nosniff";
        return File(data, IsSafeDownloadType(fileType) ? fileType : "application/octet-stream", fileName);
    }

    /// <summary>下载 MIME 白名单：图片（除 svg）/PDF/常见 Office 文档放行原类型，其余回落 octet-stream</summary>
    private static bool IsSafeDownloadType(string? type)
    {
        if (string.IsNullOrWhiteSpace(type)) return false;
        var v = type.ToLowerInvariant();
        if (v == "image/svg+xml" || v.StartsWith("text/") || v.Contains("xml")) return false;
        return v.StartsWith("image/")
            || v == "application/pdf"
            || v == "application/octet-stream"
            || v.StartsWith("application/vnd.openxmlformats")
            || v == "application/msword";
    }

    /// <summary>删除附件</summary>
    [HttpDelete("{attachmentId}")]
    public async Task<IActionResult> DeleteAttachment(long attachmentId)
    {
        var (success, message) = await _attachmentService.DeleteAsync(attachmentId);
        return success ? Success(message) : Fail(message);
    }
}
