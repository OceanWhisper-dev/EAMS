using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

[Authorize(Policy = "data-permission")]
[ApiController]
[Produces("application/json")]
[ProducesResponseType(200)]
[ProducesResponseType(400)]
[ProducesResponseType(401)]
[ProducesResponseType(500)]
[Route("api/data-permission")]
public class DataPermissionController : BaseController
{
    private readonly IDataPermissionService _dataPermissionService;
    private readonly IRoleService _roleService;

    public DataPermissionController(
        IDataPermissionService dataPermissionService,
        IRoleService roleService)
    {
        _dataPermissionService = dataPermissionService;
        _roleService = roleService;
    }

    [HttpGet("roles")]
    public async Task<IActionResult> GetRoles()
    {
        var roles = await _roleService.GetAllAsync();
        return Success(roles);
    }

    /// <summary>数据权限模块清单（前端模块下拉/目标类型自枚举，免改前端代码）</summary>
    [HttpGet("modules")]
    public IActionResult GetModules()
    {
        return Success(DataPermissionModuleRegistry.Modules);
    }

    [HttpGet("rules/{module}")]
    public async Task<IActionResult> GetRules(string module)
    {
        var rules = await _dataPermissionService.GetRulesByModuleAsync(module);
        return Success(rules);
    }

    [HttpGet("rules")]
    public async Task<IActionResult> GetAllRules()
    {
        var rules = await _dataPermissionService.GetAllRulesAsync();
        return Success(rules);
    }

    /// <summary>保存数据权限规则（PUT 更新语义，去掉冗余的 save 动词）</summary>
    [HttpPut("rules/{module}")]
    public async Task<IActionResult> SaveRule(string module, [FromBody] SaveRuleRequest request)
    {
        var ok = await _dataPermissionService.SaveRuleAsync(request.RoleId, module, request.DataScope, GetUserId(),
            request.TargetType, request.TargetIds, request.DepartmentId);
        return ok ? Success("保存成功") : Fail("保存失败");
    }

    [HttpDelete("rules/{id:long}")]
    public async Task<IActionResult> DeleteRule(long id)
    {
        var ok = await _dataPermissionService.DeleteRuleAsync(id, GetUserId());
        return ok ? Success("删除成功") : Fail("删除失败");
    }
}

public class SaveRuleRequest
{
    public long RoleId { get; set; }
    public DataScope DataScope { get; set; }

    /// <summary>适用部门ID（NULL=全局规则，对角色所有用户生效；指定值=仅该部门用户生效）</summary>
    public long? DepartmentId { get; set; }

    /// <summary>CUSTOM 目标类型：department/employee/salesperson（仅 CUSTOM 档必填）</summary>
    public string? TargetType { get; set; }

    /// <summary>CUSTOM 目标 ID/编码列表（仅 CUSTOM 档必填）</summary>
    public List<string>? TargetIds { get; set; }
}