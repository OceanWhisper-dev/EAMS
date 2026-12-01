using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// 来电聚合页控制器（P2）：客户端来电弹窗点击直达，登录即可访问。
/// 路由与前端页面 /phone/call?phone=xxx 对应（PbxTcpAdapter 产出的 ClickUrl）。
/// </summary>
[ApiController]
[Route("api/notify/phone-call")]
[Authorize] // 登录即可：来电弹窗面向所有接听人员，无需单独权限点
public class PhoneCallController : BaseController
{
    private readonly IPhoneCallService _service;

    public PhoneCallController(IPhoneCallService service)
    {
        _service = service;
    }

    /// <summary>按来电号码查询客户与近期销售信息</summary>
    [HttpGet]
    public async Task<IActionResult> QueryByPhone([FromQuery] string phone)
    {
        if (string.IsNullOrWhiteSpace(phone))
            return Fail("来电号码不能为空");
        var result = await _service.QueryByPhoneAsync(phone);
        return Success(result);
    }

    /// <summary>该号码以往来电记录（新→旧，默认 30 条）</summary>
    [HttpGet("history")]
    public async Task<IActionResult> QueryHistory([FromQuery] string phone, [FromQuery] int limit = 30)
    {
        if (string.IsNullOrWhiteSpace(phone))
            return Fail("来电号码不能为空");
        var result = await _service.QueryCallHistoryAsync(phone, Math.Clamp(limit, 1, 100));
        return Success(result);
    }

    /// <summary>客户搜索（号码簿绑定用：编码/名称/简称）</summary>
    [HttpGet("customers")]
    public async Task<IActionResult> SearchCustomers([FromQuery] string keyword)
    {
        if (string.IsNullOrWhiteSpace(keyword))
            return Success(new List<PhoneCustomerDto>());
        var result = await _service.SearchCustomersAsync(keyword);
        return Success(result);
    }

    /// <summary>号码簿：绑定来电号码↔客户（幂等）</summary>
    [HttpPost("directory")]
    public async Task<IActionResult> AddDirectory([FromBody] PhoneDirectoryAddRequest req)
    {
        try
        {
            var id = await _service.AddDirectoryAsync(req, GetUserId());
            return Success(id, "绑定成功");
        }
        catch (ArgumentException ex)
        {
            return Fail(ex.Message);
        }
    }

    /// <summary>号码簿：解绑</summary>
    [HttpDelete("directory/{id:long}")]
    public async Task<IActionResult> RemoveDirectory(long id)
    {
        var ok = await _service.RemoveDirectoryAsync(id);
        return ok ? Success(true, "已解绑") : Fail("条目不存在");
    }

    /// <summary>来电备注：新增（客户自动带出，30 分钟窗口内来电事件自动关联）</summary>
    [HttpPost("notes")]
    public async Task<IActionResult> AddNote([FromBody] PhoneNoteAddRequest req)
    {
        try
        {
            var id = await _service.AddNoteAsync(req, GetUserId());
            return Success(id, "备注已保存");
        }
        catch (ArgumentException ex)
        {
            return Fail(ex.Message);
        }
    }
}
