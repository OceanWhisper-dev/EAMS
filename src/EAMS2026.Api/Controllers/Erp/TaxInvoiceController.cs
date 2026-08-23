using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// 税票管理控制器（数电票导入、备注解析、ERP核销、查询）
/// </summary>
[ApiController]
[Route("api/erp/tax-invoice")]
[Authorize(Policy = "erp_tax")]
public class TaxInvoiceController : BaseController
{
    private readonly ITaxInvoiceService _service;

    public TaxInvoiceController(ITaxInvoiceService service)
    {
        _service = service;
    }

    // ==================== 导入 ====================

    /// <summary>导入数电票平台导出的 xlsx（解析+保存+关联+自动核销）—— 菜单级权限：发票导入</summary>
    [Authorize(Policy = "erp_tax:import")]
    [HttpPost("import")]
    [RequestSizeLimit(20 * 1024 * 1024)] // 20MB
    public async Task<IActionResult> Import(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return Fail("请选择要导入的 xlsx 文件");

        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);
        var result = await _service.ImportInvoicesAsync(ms.ToArray(), GetUserId());
        return Success(result, $"导入完成：共 {result.Total} 张，自动核销 {result.VerifiedCount} 张");
    }

    // ==================== 查询 ====================

    /// <summary>条件查询税票（主表+明细+核销状态）</summary>
    [HttpGet("invoices")]
    public async Task<IActionResult> QueryInvoices([FromQuery] TaxQueryParam param)
    {
        var result = await _service.QueryInvoicesAsync(param, GetUserId());
        return Success(result);
    }

    /// <summary>条件查询税票核销视图</summary>
    [HttpGet("verifications")]
    public async Task<IActionResult> QueryVerifications([FromQuery] TaxQueryParam param)
    {
        var result = await _service.QueryVerificationsAsync(param, GetUserId());
        return Success(result);
    }

    /// <summary>按ID查询税票详情（主表+明细+ERP关联）</summary>
    [HttpGet("{id}")]
    public async Task<IActionResult> GetTaxInvoice(long id)
    {
        var detail = await _service.GetTaxInvoiceAsync(id, GetUserId());
        return detail == null ? Fail("税票不存在") : Success(detail);
    }

    /// <summary>
    /// 查询未开票发货单视图（ERP dflview_customReport_DispatchForTax）
    /// 用途：开票勾选页（TaxDispatch.vue），按 Taxed 区分已/未开票
    /// </summary>
    [HttpGet("dispatch-for-tax")]
    public async Task<IActionResult> QueryDispatchForTax([FromQuery] TaxDispatchQueryParam param)
    {
        var result = await _service.QueryDispatchForTaxAsync(param);
        return Success(result);
    }

    /// <summary>
    /// 按发货单号/客户信息搜索发货单（DispatchList 全量主表）
    /// 用途：核销弹窗"按发货单搜索"tab（TaxVerify.vue），勾选后与当前税票核销
    /// </summary>
    [HttpGet("dispatch-search")]
    public async Task<IActionResult> SearchDispatches([FromQuery] TaxDispatchSearchParam param)
    {
        var result = await _service.SearchDispatchesAsync(param);
        return Success(result);
    }

    // ==================== 核销处理 ====================

    /// <summary>获取税票的ERP关联列表</summary>
    [HttpGet("{id}/ref-erps")]
    public async Task<IActionResult> GetTaxRefErps(long id)
    {
        var refs = await _service.GetTaxRefErpsAsync(id, GetUserId());
        return Success(refs);
    }

    /// <summary>全连通聚合查询：从税票出发聚合相互关联的全部税票与发货单（批量核对/核销）</summary>
    [HttpGet("verify-group/{taxId}")]
    public async Task<IActionResult> GetVerifyGroup(long taxId)
    {
        var group = await _service.GetVerifyGroupAsync(taxId, GetUserId());
        return group == null ? Fail("税票不存在") : Success(group);
    }

    /// <summary>批量核销/取消核销（多票×多单，含审计写删与ERP回写）—— 菜单级权限：核销处理</summary>
    [Authorize(Policy = "erp_tax:verify")]
    [HttpPost("verify/batch")]
    public async Task<IActionResult> BatchVerify([FromBody] TaxVerifyBatchRequest request)
    {
        if (request.Items == null || request.Items.Count == 0)
            return Fail("批量核销明细不能为空");
        var result = await _service.BatchVerifyAsync(request, GetUserId());
        return Success(result, $"批量核销完成：成功 {result.Success} / {result.Total}");
    }

    /// <summary>手工核销/取消核销（更新关联状态并回写ERP税票号）—— 菜单级权限：核销处理</summary>
    [Authorize(Policy = "erp_tax:verify")]
    [HttpPut("{id}/ref-erps/verification")]
    public async Task<IActionResult> UpdateVerification(long id, [FromBody] UpdateTaxVerificationRequest request)
    {
        var ok = await _service.UpdateVerificationAsync(id, request.ErpMainId, request.VouchType, request.Verification, GetUserId());
        return ok ? Success("操作成功") : Fail("更新核销状态失败，关联记录不存在");
    }

    /// <summary>删除税票-ERP关联 —— 菜单级权限：核销处理</summary>
    [Authorize(Policy = "erp_tax:verify")]
    [HttpDelete("{id}/ref-erps/{erpMainId}")]
    public async Task<IActionResult> DeleteTaxRefErp(long id, long erpMainId)
    {
        var ok = await _service.DeleteTaxRefErpAsync(id, erpMainId, GetUserId());
        return ok ? Success("删除成功") : Fail("删除失败");
    }
}

/// <summary>手工核销请求</summary>
public class UpdateTaxVerificationRequest
{
    /// <summary>ERP主表ID/冲红发票ID</summary>
    public long ErpMainId { get; set; }
    /// <summary>ERP单据类型: F发货单/T红冲票</summary>
    public string VouchType { get; set; } = string.Empty;
    /// <summary>true=核销, false=取消核销</summary>
    public bool Verification { get; set; }
}
