using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Erp;

/// <summary>
/// U8 EAI 数据交换控制器（Web 化迁移自 WinForms 工具 EAIExchange_0.3）
/// 路由：api/erp/eai
/// 权限：erp_eai（页面级）+ query/import/config 按钮级（页面内分区）
/// </summary>
[ApiController]
[Route("api/erp/eai")]
[Authorize(Policy = "erp_eai")]
public class EaiExchangeController : BaseController
{
    private readonly IEaiExchangeService _service;

    public EaiExchangeController(IEaiExchangeService service)
    {
        _service = service;
    }

    // ==================== 元数据（UFMeta_{账套}） ====================

    /// <summary>单据目录（UFMeta.EAI_Operation(DIR)，元数据驱动无需维护）</summary>
    [HttpGet("vouchs")]
    public async Task<IActionResult> GetVouchs([FromQuery] string accId)
        => Success(await _service.GetVouchsAsync(accId));

    /// <summary>节点字段映射（UFMeta.EAI_RsXml('{vouch}XmlRS')，查询条件/替换节点的下拉数据源）</summary>
    [HttpGet("nodes")]
    public async Task<IActionResult> GetVouchNodes([FromQuery] string accId, [FromQuery] string vouchName)
        => Success(await _service.GetVouchNodesAsync(accId, vouchName));

    /// <summary>EAI 外部账套列表（账套下拉；从当前配置 ERP 年度库 EAI_SenderAccount 读取）</summary>
    [HttpGet("sender-accounts")]
    public async Task<IActionResult> GetSenderAccounts()
        => Success(await _service.GetSenderAccountsAsync());

    // ==================== 查询条件配置 ====================

    /// <summary>逐条查询条件列表</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpGet("filters")]
    public async Task<IActionResult> GetFilters([FromQuery] string accId, [FromQuery] string vouchName)
        => Success(await _service.GetFiltersAsync(accId, vouchName));

    /// <summary>查询条件整表保存（更新带 id 行、新增无 id 行、删除未提交行）</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpPost("filters")]
    public async Task<IActionResult> SaveFilters([FromBody] EaiFilterSaveRequest request)
    {
        await _service.SaveFiltersAsync(request, GetUserId());
        return Success("查询条件已保存");
    }

    /// <summary>SQL 脚本条件（单条；无则返回 null）</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpGet("where-script")]
    public async Task<IActionResult> GetWhereScript([FromQuery] string accId, [FromQuery] string vouchName)
        => Success(await _service.GetWhereScriptAsync(accId, vouchName));

    /// <summary>SQL 脚本条件保存（换行折叠为空格；空脚本=清除）</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpPost("where-script")]
    public async Task<IActionResult> SaveWhereScript([FromBody] EaiWhereScriptSaveRequest request)
    {
        await _service.SaveWhereScriptAsync(request, GetUserId());
        return Success("脚本条件已保存");
    }

    // ==================== 值替换规则配置 ====================

    /// <summary>值替换规则列表（按 replIndex 排序）</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpGet("replaces")]
    public async Task<IActionResult> GetReplaces([FromQuery] string accId, [FromQuery] string vouchName)
        => Success(await _service.GetReplacesAsync(accId, vouchName));

    /// <summary>值替换规则整表保存</summary>
    [Authorize(Policy = "erp_eai:config")]
    [HttpPost("replaces")]
    public async Task<IActionResult> SaveReplaces([FromBody] EaiReplaceSaveRequest request)
    {
        await _service.SaveReplacesAsync(request, GetUserId());
        return Success("值替换规则已保存");
    }

    // ==================== 交换执行 ====================

    /// <summary>查询测试（构造 XML → POST EAI → 应用值替换；请求/响应全文写入日志）</summary>
    [Authorize(Policy = "erp_eai:query")]
    [HttpPost("query-test")]
    public async Task<IActionResult> QueryTest([FromBody] EaiQueryTestRequest request)
    {
        var result = await _service.QueryTestAsync(request, GetUserId());
        return Success(result, "查询完成");
    }

    /// <summary>导入测试（Add/Edit/Delete 直接写 U8 单据；前端需二次确认，请求/响应全文写入日志）</summary>
    [Authorize(Policy = "erp_eai:import")]
    [HttpPost("import-test")]
    public async Task<IActionResult> ImportTest([FromBody] EaiImportTestRequest request)
    {
        var result = await _service.ImportTestAsync(request, GetUserId());
        return Success(result, "导入完成");
    }

    // ==================== 交换日志 ====================

    /// <summary>日志分页（日期范围/单据/操作类型/请求响应关键字模糊）</summary>
    [HttpGet("logs")]
    public async Task<IActionResult> GetLogs([FromQuery] EaiLogQuery query)
    {
        var (rows, total) = await _service.GetLogsAsync(query);
        return Success(new { rows, total, query.Page, query.PageSize });
    }

    /// <summary>日志详情（请求/响应全文，用于回放重导）</summary>
    [HttpGet("logs/{id:long}")]
    public async Task<IActionResult> GetLog(long id)
        => Success(await _service.GetLogAsync(id));
}
