using EAMS2026.Application.Common.Contracts;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈模板管理（R2 拆分：原 SignFormController 中 ~/api/oa/sign-templates 绝对路由独立成控制器）
/// </summary>
[ApiController]
[Route("api/oa/sign-templates")]
[Authorize]
// C3 修复：模块级权限边界（与 SignFormController 对齐，防任意登录用户绕过菜单直调）
[Authorize(Policy = "oa-signform")]
public class SignFormTemplateController : BaseController
{
    private readonly ISignFormTemplateService _templateService;

    public SignFormTemplateController(ISignFormTemplateService templateService)
    {
        _templateService = templateService;
    }

    /// <summary>获取所有启用的模板列表</summary>
    [HttpGet]
    public async Task<IActionResult> GetTemplates()
    {
        var list = await _templateService.GetEnabledTemplatesAsync();
        return Success(list);
    }

    /// <summary>获取模板详情</summary>
    [HttpGet("{templateCode}")]
    public async Task<IActionResult> GetTemplate(string templateCode)
    {
        var template = await _templateService.GetTemplateAsync(templateCode);
        return template == null ? Fail("模板不存在") : Success(template);
    }

    /// <summary>创建模板 —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:template")]
    [HttpPost]
    public async Task<IActionResult> CreateTemplate([FromBody] SignFormTemplateCreateRequest request)
    {
        var (success, message, data) = await _templateService.CreateTemplateAsync(request);
        return success ? Success(data, message) : Fail(message);
    }

    /// <summary>更新模板 —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:template")]
    [HttpPut("{templateCode}")]
    public async Task<IActionResult> UpdateTemplate(string templateCode, [FromBody] SignFormTemplateUpdateRequest request)
    {
        var (success, message, data) = await _templateService.UpdateTemplateAsync(templateCode, request);
        return success ? Success(data, message) : Fail(message);
    }

    /// <summary>删除模板(系统预置不可删) —— 模板写权限收口（CR-2）</summary>
    [Authorize(Policy = "oa-signform:template")]
    [HttpDelete("{templateCode}")]
    public async Task<IActionResult> DeleteTemplate(string templateCode)
    {
        var (success, message) = await _templateService.DeleteTemplateAsync(templateCode);
        return success ? Success(message) : Fail(message);
    }
}
