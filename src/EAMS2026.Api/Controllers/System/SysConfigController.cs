using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

[Route("api/system/config")]
[Authorize]
public class SysConfigController : BaseController
{
    private readonly ISysConfigService _service;
    public SysConfigController(ISysConfigService service) { _service = service; }

    /// <summary>获取所有系统配置</summary>
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var list = await _service.GetAllAsync();
        return Success(list);
    }

    /// <summary>更新指定配置项</summary>
    [HttpPut("{key}")]
    public async Task<IActionResult> Update(string key, [FromBody] SysConfigUpdateRequest request)
    {
        var (success, message) = await _service.UpdateAsync(key, request.ConfigValue, GetUserId());
        return success ? Success(message) : Fail(message);
    }
}
