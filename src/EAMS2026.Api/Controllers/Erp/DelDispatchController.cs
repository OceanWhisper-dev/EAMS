using EAMS2026.Application.Common.Interfaces.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// ERP 发货单删除保护控制器
/// 控制 U8 数据库中 dflTri_Dispatchlist_ToHistory_Delete 触发器的
/// RAISERROR 注释状态，启用/禁用发货单删除功能。
/// 切换类操作（影响数据删除能力）需要 erp-deldispatch:toggle 权限。
/// </summary>
[ApiController]
[Route("api/erp/del-dispatch")]
[Authorize]
public class DelDispatchController : BaseController
{
    private readonly IDelDispatchGuardService _service;

    public DelDispatchController(IDelDispatchGuardService service)
    {
        _service = service;
    }

    /// <summary>获取发货单删除保护状态（只读，任意登录用户可看）</summary>
    [HttpGet("status")]
    public async Task<IActionResult> GetStatus()
    {
        var status = await _service.GetStatusAsync();
        return Success(status);
    }

    /// <summary>预览切换（返回变更摘要，不执行）</summary>
    [Authorize(Policy = "erp-deldispatch:toggle")]
    [HttpPost("preview-toggle")]
    public async Task<IActionResult> PreviewToggle([FromBody] ToggleProtectionRequest request)
    {
        var preview = await _service.PreviewToggleAsync(request.EnableProtection);
        return Success(preview);
    }

    /// <summary>执行切换（ALTER TRIGGER）</summary>
    [Authorize(Policy = "erp-deldispatch:toggle")]
    [HttpPost("toggle")]
    public async Task<IActionResult> Toggle([FromBody] ToggleProtectionRequest request)
    {
        var result = await _service.ToggleAsync(request.EnableProtection, GetUserId(), GetUsername(), GetClientIp());
        return result.Success ? Success(result.Message ?? "切换成功") : Fail(result.Message ?? "切换失败");
    }

    /// <summary>一键创建触发器</summary>
    [Authorize(Policy = "erp-deldispatch:toggle")]
    [HttpPost("create-trigger")]
    public async Task<IActionResult> CreateTrigger()
    {
        var result = await _service.CreateTriggerAsync(GetUserId(), GetUsername(), GetClientIp());
        return result.Success ? Success(result.Message ?? "创建成功") : Fail(result.Message ?? "创建失败");
    }

    private string GetClientIp()
        => HttpContext.Connection.RemoteIpAddress?.ToString() ?? string.Empty;
}

/// <summary>切换保护请求</summary>
public class ToggleProtectionRequest
{
    /// <summary>true=启用保护（禁止删除）, false=禁用保护（允许删除）</summary>
    public bool EnableProtection { get; set; }
}
