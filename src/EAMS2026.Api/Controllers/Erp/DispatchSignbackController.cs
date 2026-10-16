using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// 发货签回控制器（方案 A Web 化迁移自 WinFormsErpDispatchSignback）
/// 路由：api/erp/dispatch-signback
/// 权限：erp_dispatch（页面级）+ 子按钮权限
/// </summary>
[ApiController]
[Route("api/erp/dispatch-signback")]
[Authorize(Policy = "erp_dispatch")]
public class DispatchSignbackController : BaseController
{
    private readonly IDispatchSignbackService _service;

    public DispatchSignbackController(IDispatchSignbackService service)
    {
        _service = service;
    }

    /// <summary>签回主列表（isSignback=true 已签回 / false 未签回；条件：发货单号/客户信息/发货地址模糊 + 日期范围 + delivered 送货状态）</summary>
    [HttpGet("main")]
    public async Task<IActionResult> QueryMain([FromQuery] bool isSignback = false,
        [FromQuery] string? cdlcode = null,
        [FromQuery] string? cusName = null,
        [FromQuery] string? cShipAddress = null,
        [FromQuery] DateTime? dateFrom = null,
        [FromQuery] DateTime? dateTo = null,
        [FromQuery] bool? delivered = null)
        => Success(await _service.QueryMainAsync(new DispatchSignbackMainQuery
        {
            IsSignback = isSignback,
            Cdlcode = cdlcode,
            CusName = cusName,
            CShipAddress = cShipAddress,
            DateFrom = dateFrom,
            DateTo = dateTo,
            Delivered = delivered
        }));

    /// <summary>签回明细（按发货单 dlid）</summary>
    [HttpGet("details")]
    public async Task<IActionResult> QueryDetails([FromQuery] int dlid)
        => Success(await _service.QueryDetailsAsync(dlid));

    /// <summary>发货跟踪（发货结束用，按发货单号）</summary>
    [Authorize(Policy = "erp_dispatch:over")]
    [HttpGet("tracking")]
    public async Task<IActionResult> QueryTracking([FromQuery] string dlcode)
        => Success(await _service.QueryTrackingAsync(dlcode));

    /// <summary>派工/取消派工 —— 按钮级权限：派工</summary>
    [Authorize(Policy = "erp_dispatch:assign")]
    [HttpPost("assign")]
    public async Task<IActionResult> Assign([FromBody] DispatchAssignRequest request)
    {
        var affected = await _service.AssignAsync(request, GetUserId(), GetUsername());
        return Success(affected, $"派工完成，共更新 {affected} 行");
    }

    /// <summary>签回登记（单条明细）—— 按钮级权限：签回</summary>
    [Authorize(Policy = "erp_dispatch:signback")]
    [HttpPost("signback")]
    public async Task<IActionResult> Signback([FromBody] DispatchSignbackRequest request)
    {
        await _service.SignbackAsync(request, GetUserId(), GetUsername());
        return Success("签回登记完成");
    }

    /// <summary>整单签回（简化操作：全部明细按发货数量签回）—— 按钮级权限：签回</summary>
    [Authorize(Policy = "erp_dispatch:signback")]
    [HttpPost("signback-all")]
    public async Task<IActionResult> SignbackAll([FromQuery] int dlid)
    {
        await _service.SignbackAllAsync(dlid, GetUserId(), GetUsername());
        return Success("整单签回完成");
    }

    /// <summary>批量整单签回（勾选定发货单逐单整单签回，已签回/已结束的自动跳过）—— 按钮级权限：签回</summary>
    [Authorize(Policy = "erp_dispatch:signback")]
    [HttpPost("signback-all-batch")]
    public async Task<IActionResult> SignbackAllBatch([FromBody] DispatchSignbackBatchRequest request)
    {
        var (succeeded, skipped) = await _service.SignbackAllBatchAsync(request, GetUserId(), GetUsername());
        return Success(new { succeeded, skipped }, $"批量整单签回完成：成功 {succeeded} 张，跳过 {skipped} 张");
    }

    /// <summary>取消签回（整单：明细清零、状态恢复未签回；已发货结束单据拒绝）—— 按钮级权限：签回</summary>
    [Authorize(Policy = "erp_dispatch:signback")]
    [HttpPost("signback-cancel")]
    public async Task<IActionResult> CancelSignback([FromQuery] int dlid)
    {
        await _service.CancelSignbackAsync(dlid, GetUserId(), GetUsername());
        return Success("已取消签回");
    }

    /// <summary>发货结束/取消结束 —— 按钮级权限：发货结束</summary>
    [Authorize(Policy = "erp_dispatch:over")]
    [HttpPost("over")]
    public async Task<IActionResult> Over([FromBody] DispatchOverRequest request)
    {
        await _service.OverAsync(request, GetUserId(), GetUsername());
        return Success(request.IsOver ? "发货结束完成" : "已取消发货结束");
    }

    /// <summary>送货人字典（派工下拉用）</summary>
    [HttpGet("operators")]
    public async Task<IActionResult> QueryOperators()
        => Success(await _service.QueryOperatorsAsync());

    // ==================== 送货人字典维护（管理页） ====================

    /// <summary>全部送货人（含非送货人/已删除，维护页用）</summary>
    [Authorize(Policy = "erp_dispatch:operator")]
    [HttpGet("operators/all")]
    public async Task<IActionResult> QueryAllOperators()
        => Success(await _service.QueryAllOperatorsAsync());

    /// <summary>新增送货人</summary>
    [Authorize(Policy = "erp_dispatch:operator")]
    [HttpPost("operators")]
    public async Task<IActionResult> CreateOperator([FromBody] DispatchOperatorDto op)
    {
        var id = await _service.CreateOperatorAsync(op);
        return Success(id, "新增成功");
    }

    /// <summary>更新送货人</summary>
    [Authorize(Policy = "erp_dispatch:operator")]
    [HttpPut("operators")]
    public async Task<IActionResult> UpdateOperator([FromBody] DispatchOperatorDto op)
    {
        await _service.UpdateOperatorAsync(op);
        return Success("更新成功");
    }

    /// <summary>软删除送货人</summary>
    [Authorize(Policy = "erp_dispatch:operator")]
    [HttpDelete("operators/{id:int}")]
    public async Task<IActionResult> DeleteOperator(int id)
    {
        await _service.DeleteOperatorAsync(id);
        return Success("删除成功");
    }
}
