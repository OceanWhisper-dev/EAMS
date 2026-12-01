using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈打印模板管理（R2 拆分：原 SignFormController 中 ~/api/oa/print-templates、~/api/oa/print-logs 绝对路由独立成控制器）
/// </summary>
[ApiController]
[Route("api/oa/print-templates")]
[Authorize]
// C3 修复：模块级权限边界（与 SignFormController 对齐，防任意登录用户绕过菜单直调）
[Authorize(Policy = "oa-signform")]
public class OaPrintTemplateController : BaseController
{
    private readonly IOaPrintService _printService;

    public OaPrintTemplateController(IOaPrintService printService)
    {
        _printService = printService;
    }

    /// <summary>获取签呈类型的打印模板列表</summary>
    [HttpGet]
    public async Task<IActionResult> GetPrintTemplates([FromQuery] string typeCode)
    {
        var list = await _printService.GetTemplatesAsync(typeCode);
        return Success(list);
    }

    /// <summary>获取默认打印模板</summary>
    [HttpGet("default")]
    public async Task<IActionResult> GetDefaultPrintTemplate([FromQuery] string typeCode)
    {
        var tpl = await _printService.GetDefaultTemplateAsync(typeCode);
        return tpl == null ? NotFound(new { success = false, message = "无默认打印模板" }) : Success(tpl);
    }

    /// <summary>创建打印模板 —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:print-templates")]
    [HttpPost]
    public async Task<IActionResult> CreatePrintTemplate([FromBody] OaPrintTemplateCreateRequest request)
    {
        var (success, message) = await _printService.CreateTemplateAsync(request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>更新打印模板 —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:print-templates")]
    [HttpPut("{id}")]
    public async Task<IActionResult> UpdatePrintTemplate(long id, [FromBody] OaPrintTemplateUpdateRequest request)
    {
        var (success, message) = await _printService.UpdateTemplateAsync(id, request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>删除打印模板 —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:print-templates")]
    [HttpDelete("{id}")]
    public async Task<IActionResult> DeletePrintTemplate(long id)
    {
        var (success, message) = await _printService.DeleteTemplateAsync(id);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>渲染打印预览HTML</summary>
    [HttpGet("{id}/preview/{signFormId}")]
    public async Task<IActionResult> RenderPreview(long id, long signFormId)
    {
        var html = await _printService.RenderPreviewAsync(id, signFormId);
        return Content(html, "text/html; charset=utf-8");
    }

    /// <summary>记录打印日志</summary>
    [HttpPost("{id}/print/{signFormId}")]
    public async Task<IActionResult> LogPrint(long id, long signFormId)
    {
        var (success, message) = await _printService.LogPrintAsync(signFormId, id, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>获取打印日志（相对子路由，不再用 ~ 绝对路由逃逸控制器前缀）</summary>
    [HttpGet("logs/{signFormId}")]
    public async Task<IActionResult> GetPrintLogs(long signFormId)
    {
        var list = await _printService.GetPrintLogsAsync(signFormId);
        return Success(list);
    }
}
