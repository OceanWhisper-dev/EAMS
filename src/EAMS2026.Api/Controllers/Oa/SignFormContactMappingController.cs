using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈联系人映射管理（R2 拆分：原 SignFormController 中 ~/api/oa/sign-contact-mappings 绝对路由独立成控制器）
/// </summary>
[ApiController]
[Route("api/oa/sign-contact-mappings")]
[Authorize]
// C3 修复：模块级权限边界（与 SignFormController 对齐，防任意登录用户绕过菜单直调）
[Authorize(Policy = "oa-signform")]
public class SignFormContactMappingController : BaseController
{
    private readonly ISignFormContactMappingService _mappingService;

    public SignFormContactMappingController(ISignFormContactMappingService mappingService)
    {
        _mappingService = mappingService;
    }

    /// <summary>获取指定类型的映射联系人</summary>
    [HttpGet]
    public async Task<IActionResult> GetMappedContacts([FromQuery] string? type)
    {
        var list = string.IsNullOrEmpty(type)
            ? await _mappingService.GetAllMappingsAsync()
            : await _mappingService.GetMappedContactsAsync(type);
        return Success(list);
    }

    /// <summary>获取可选员工列表（未映射的）</summary>
    [HttpGet("available-employees")]
    public async Task<IActionResult> GetAvailableEmployees()
    {
        var list = await _mappingService.GetAvailableEmployeesAsync();
        return Success(list);
    }

    /// <summary>添加映射</summary>
    [HttpPost]
    public async Task<IActionResult> AddMapping([FromBody] SignFormContactMappingCreateRequest request)
    {
        var (success, message) = await _mappingService.AddMappingAsync(request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>删除映射</summary>
    [HttpDelete("{id}")]
    public async Task<IActionResult> RemoveMapping(long id)
    {
        var (success, message) = await _mappingService.RemoveMappingAsync(id);
        return success ? Success(message) : Fail(message);
    }
}
