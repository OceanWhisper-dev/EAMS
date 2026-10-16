using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// 批量开票控制器（未开票发货单勾选/批次生成/导出/模板/基础数据）
/// 路由：api/erp/tax-invoice/batch
/// 权限：erp_tax:batch-invoice（按钮级，挂 erp_tax:dispatch 下）
/// </summary>
[ApiController]
[Route("api/erp/tax-invoice/batch")]
[Authorize(Policy = "erp_tax")]
public class TaxBatchInvoiceController : BaseController
{
    private readonly ITaxBatchInvoiceService _service;

    public TaxBatchInvoiceController(ITaxBatchInvoiceService service)
    {
        _service = service;
    }

    // ==================== 未开票发货单查询 ====================

    /// <summary>查询未开票发货单（U8 视图函数，日期参数化，补全本地开票基础信息）</summary>
    [HttpGet("dispatch")]
    public async Task<IActionResult> QueryDispatch([FromQuery] TaxDispatchForBatchQueryParam param)
    {
        var result = await _service.QueryDispatchForBatchAsync(param);
        return Success(result);
    }

    /// <summary>查询已生成批次的 idlsid 集合（前端颜色警示）</summary>
    [HttpGet("generated-idlsids")]
    public async Task<IActionResult> GetGeneratedIdlsids([FromQuery] DateTime? dateFrom, [FromQuery] DateTime? dateTo)
    {
        var ids = await _service.GetGeneratedIdlsidsAsync(dateFrom, dateTo);
        return Success(ids);
    }

    // ==================== 批次 ====================

    /// <summary>创建批次（勾选明细）—— 按钮级权限：批量开票（POST 资源根路径，去掉冗余 create 动词）</summary>
    [Authorize(Policy = "erp_tax:batch-invoice")]
    [HttpPost]
    public async Task<IActionResult> CreateBatch([FromBody] TaxBatchCreateRequest request)
    {
        var batchId = await _service.CreateBatchAsync(request, GetUserId());
        return Success(new { batchId }, $"批次创建成功，勾选 {request.Items?.Count ?? 0} 行");
    }

    /// <summary>执行生成（写 U8 中间表 → 调 SP → 结果落库）—— 按钮级权限：生成</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:generate")]
    [HttpPost("{id}/generate")]
    public async Task<IActionResult> Generate(long id)
    {
        var result = await _service.GenerateAsync(id);
        return Success(result, $"生成完成：结果 {result.ResultCount} 行，折扣质疑 {result.ZkWarnCount} 条");
    }

    /// <summary>批次详情（主表+明细+生成结果）</summary>
    [HttpGet("{id}")]
    public async Task<IActionResult> GetBatch(long id)
    {
        var batch = await _service.GetBatchAsync(id);
        return batch == null ? NotFound(new { success = false, message = "批次不存在" }) : Success(batch);
    }

    /// <summary>批次历史（分页）（GET 资源根路径，去掉冗余 list 动词）</summary>
    [HttpGet]
    public async Task<IActionResult> ListBatches([FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        return Success(await _service.ListBatchesAsync(page, pageSize));
    }

    // ==================== 导出 ====================

    /// <summary>按模板版本导出开票 xlsx —— 按钮级权限：导出</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:export")]
    [HttpPost("{id}/export")]
    public async Task<IActionResult> Export(long id, [FromQuery] long templateId)
    {
        var bytes = await _service.ExportBatchAsync(id, templateId);
        var batch = await _service.GetBatchAsync(id);
        var fileName = $"开票模板_{batch?.BatchNo ?? id.ToString()}.xlsx";
        return File(bytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", fileName);
    }

    // ==================== 模板 ====================

    /// <summary>上传模板 xlsx（解析表头+自动映射，返回待人工核对草案）—— 按钮级权限：模板</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:template")]
    [HttpPost("template/upload")]
    public async Task<IActionResult> UploadTemplate(IFormFile file)
    {
        if (file == null || file.Length == 0)
            return Fail("请选择模板 xlsx 文件");
        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);
        var draft = await _service.UploadTemplateAsync(ms.ToArray(), file.FileName, GetUserId());
        return Success(draft, "模板解析完成，请人工核对列映射");
    }

    /// <summary>保存人工核对后的列映射 —— 按钮级权限：模板</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:template")]
    [HttpPost("template/{templateId}/mapping")]
    public async Task<IActionResult> SaveMapping(long templateId, [FromBody] List<TaxTemplateColumnMapDto> mappings)
    {
        await _service.SaveTemplateMappingsAsync(templateId, mappings);
        return Success("列映射已保存");
    }

    /// <summary>模板列表（含列映射）</summary>
    [HttpGet("template/list")]
    public async Task<IActionResult> ListTemplates()
    {
        return Success(await _service.ListTemplatesAsync());
    }

    /// <summary>删除模板（含列映射）—— 按钮级权限：模板</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:template")]
    [HttpDelete("template/{templateId}")]
    public async Task<IActionResult> DeleteTemplate(long templateId)
    {
        await _service.DeleteTemplateAsync(templateId);
        return Success("模板已删除");
    }

    /// <summary>切换生效模板版本 —— 按钮级权限：模板</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:template")]
    [HttpPost("template/{templateId}/activate")]
    public async Task<IActionResult> ActivateTemplate(long templateId)
    {
        await _service.ActivateTemplateAsync(templateId);
        return Success("模板已生效");
    }

    /// <summary>字段字典列表（模板映射人工核对用）</summary>
    [HttpGet("template/field-dict")]
    public async Task<IActionResult> ListFieldDict()
    {
        return Success(await _service.ListFieldDictAsync());
    }

    // ==================== 基础数据 ====================

    /// <summary>商品税收编码列表</summary>
    [HttpGet("base-data/goods")]
    public async Task<IActionResult> ListGoods([FromQuery] string? keyword, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        return Success(await _service.ListGoodsTaxCodesAsync(keyword, page, pageSize));
    }

    /// <summary>单个保存商品税收编码（新增或按 cinvccode 更新）—— 按钮级权限：基础数据</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPost("base-data/goods")]
    public async Task<IActionResult> SaveGoods([FromBody] TaxGoodsTaxCodeDto item)
    {
        var ok = await _service.SaveGoodsTaxCodeAsync(item);
        return ok ? Success("商品税收编码已保存") : Fail("保存失败");
    }

    /// <summary>
    /// 检查并修复 U8 存货档案 cinvdefine5（商品税收编码页"检查修复 U8"按钮）——
    /// 以本地商品税收编码为准覆盖写（有值也覆盖，与保存/导入回写原则一致）；
    /// U8 中不存在该存货分类仅统计不修改（未修复明细返回前端展示/导出）。
    /// </summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPost("base-data/goods/repair-u8")]
    public async Task<IActionResult> RepairGoodsU8()
    {
        var result = await _service.RepairGoodsU8Async();
        var msg = $"U8 检查修复完成：回填 {result.Repaired} 条；未修复 {result.Mismatch} 条";
        return Success(result, msg);
    }

    /// <summary>删除商品税收编码 —— 按钮级权限：基础数据</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpDelete("base-data/goods/{cinvccode}")]
    public async Task<IActionResult> DeleteGoods(string cinvccode)
    {
        var ok = await _service.DeleteGoodsTaxCodeAsync(cinvccode);
        return ok ? Success("已删除") : Fail("删除失败，记录不存在");
    }

    /// <summary>客户开票信息列表</summary>
    [HttpGet("base-data/customer")]
    public async Task<IActionResult> ListCustomers([FromQuery] string? keyword, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        return Success(await _service.ListCustomerInfosAsync(keyword, page, pageSize));
    }

    /// <summary>单个保存客户开票信息（新增或按 autoid 更新）—— 按钮级权限：基础数据</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPost("base-data/customer")]
    public async Task<IActionResult> SaveCustomer([FromBody] TaxCustomerInfoDto item)
    {
        var ok = await _service.SaveCustomerInfoAsync(item);
        return ok ? Success("客户开票信息已保存") : Fail("保存失败");
    }

    /// <summary>删除客户开票信息 —— 按钮级权限：基础数据</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpDelete("base-data/customer/{autoid}")]
    public async Task<IActionResult> DeleteCustomer(int autoid)
    {
        var ok = await _service.DeleteCustomerInfoAsync(autoid);
        return ok ? Success("已删除") : Fail("删除失败，记录不存在");
    }

    /// <summary>
    /// 检查并修复 U8 客户档案 Customer（客户开票信息页"检查修复 U8"按钮）——
    /// 以本地 tax_customer_info 为准覆盖写（语义与保存一致）；同名多行全部覆盖更新；
    /// 匹配 0 行（U8 中未找到）仅统计不修改（未修复明细返回前端展示/导出）。
    /// </summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPost("base-data/customer/repair-u8")]
    public async Task<IActionResult> RepairCustomerU8()
    {
        var result = await _service.RepairCustomerU8Async();
        var msg = $"U8 检查修复完成：回填 {result.Repaired} 条；未修复 {result.Mismatch} 条";
        return Success(result, msg);
    }

    /// <summary>Excel 批量导入基础数据（type=goods|customer）—— 按钮级权限：基础数据</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPost("base-data/import")]
    public async Task<IActionResult> ImportBaseData(IFormFile file, [FromQuery] string type)
    {
        if (file == null || file.Length == 0)
            return Fail("请选择要导入的 xlsx 文件");
        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);
        var result = await _service.ImportBaseDataAsync(ms.ToArray(), type);
        // TD-IMPORT 修复：返回详细消息（新增/已有/失败 + 失败原因）
        var msg = $"导入完成：共 {result.Total} 条，新增 {result.Inserted} 条，已有 {result.Updated} 条，失败 {result.Failed} 条";
        if (result.Errors.Count > 0)
            msg += "；失败原因：" + string.Join("；", result.Errors.Take(5));
        return Success(result, msg);
    }

    /// <summary>读取基础数据导入列名映射配置（type=goods|customer，未配置时返回默认官方列名）</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpGet("base-data/column-map")]
    public async Task<IActionResult> GetColumnMap([FromQuery] string type)
    {
        var map = await _service.GetBaseDataColumnMapAsync(type);
        return Success(map);
    }

    /// <summary>保存基础数据导入列名映射配置（Excel 列名 → 目标字段）</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data")]
    [HttpPut("base-data/column-map")]
    public async Task<IActionResult> SaveColumnMap([FromQuery] string type, [FromBody] Dictionary<string, string> map)
    {
        await _service.SaveBaseDataColumnMapAsync(type, map, GetUserId());
        return Success(true, "列名映射已保存");
    }

    /// <summary>清空基础数据（type=goods|customer）—— 仅税票管理员，需二次确认标记</summary>
    [Authorize(Policy = "erp_tax:batch-invoice:base-data:clear")]
    [HttpDelete("base-data/clear")]
    public async Task<IActionResult> ClearBaseData([FromQuery] string type, [FromQuery] string confirmToken)
    {
        var deleted = await _service.ClearBaseDataAsync(type, confirmToken, GetUserId());
        var label = type == "goods" ? "商品税收编码" : "客户开票信息";
        return Success(deleted, $"已清空{label}，共删除 {deleted} 条");
    }
}
