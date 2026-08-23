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
        return File(data, fileType, fileName);
    }

    /// <summary>删除附件</summary>
    [HttpDelete("{attachmentId}")]
    public async Task<IActionResult> DeleteAttachment(long attachmentId)
    {
        var (success, message) = await _attachmentService.DeleteAsync(attachmentId);
        return success ? Success(message) : Fail(message);
    }
}
