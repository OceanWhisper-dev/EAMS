using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// 税票模块 ERP 侧仓储接口（U8 SQL Server：发货单/客户/商品）
/// </summary>
public interface ITaxErpRepository
{
    /// <summary>按发货单号模糊查询发货单（cdlcode like '%{codeNum}'），含明细与金额合计</summary>
    Task<List<ErpDispatchDto>> QueryDispatchByCodeAsync(string codeNum);

    /// <summary>按发货单ID查询明细（JOIN Inventory 取存货型号 cinvstd）</summary>
    Task<List<ErpDispatchDetailDto>> QueryDispatchDetailsByDlidAsync(long dlid);

    /// <summary>按发货单ID集合批量查询明细（聚合 BFS 用，避免 N+1）</summary>
    Task<List<ErpDispatchDetailDto>> QueryDispatchDetailsByDlidsAsync(IEnumerable<long> dlids);

    /// <summary>按发货单ID查询发货单主表（含金额合计）</summary>
    Task<ErpDispatchDto?> QueryDispatchByDlidAsync(long dlid);

    /// <summary>按发货单号/客户信息分页搜索发货单（核销弹窗发货单搜索）</summary>
    Task<(IEnumerable<TaxDispatchSearchRowDto> Rows, int Total)> QueryDispatchSearchAsync(TaxDispatchSearchParam param);

    /// <summary>按业务员编码查询其负责的发货单 DLID 集合（税票数据权限：业务员只能看自己发货单的核销税票）</summary>
    Task<List<long>> QueryDispatchIdsBySalespersonAsync(string salespersonCode);

    /// <summary>按发货单 DLID 集合查询业务员姓名（回填 erp_tax_ref_erp.salesperson_name 用；未关联业务员返回空串）</summary>
    Task<Dictionary<long, string>> QuerySalespersonNamesByDispatchIdsAsync(IEnumerable<long> dlids);

    /// <summary>查询未开票发货单视图（dflview_DispatchForTax）</summary>
    Task<(IEnumerable<DispatchForTaxDto> Rows, int Total)> QueryDispatchForTaxAsync(TaxDispatchQueryParam param);

    /// <summary>更新发货单自定义字段12（税票号，可多个逗号分隔）</summary>
    Task<bool> UpdateDispatchTaxNoAsync(long dlid, string? taxNo);

    /// <summary>更新发货单明细自定义字段26/27（验证金额/验证数量）</summary>
    Task<bool> UpdateDispatchDetailVerificationAsync(long idlsid, decimal? verifyQuantity, decimal? verifyAmount);

    /// <summary>按客户编码获取客户信息（cCusRegCode 税号）</summary>
    Task<ErpCustomerRefDto?> GetCustomerByCodeAsync(string cusCode);

    /// <summary>按商品编码获取商品信息（cInvStd 型号）</summary>
    Task<ErpInventoryRefDto?> GetInventoryByCodeAsync(string invCode);

    // ==================== 批量开票（TaxBatchInvoice） ====================

    /// <summary>
    /// 查询未开票发货单（U8 视图函数 dflfn_taxBeforeCheck_Dispatch，日期参数化；默认 NULL=当月）
    /// </summary>
    Task<(IEnumerable<UninvoicedDispatchRowDto> Rows, int Total)> QueryDispatchForBatchAsync(TaxDispatchForBatchQueryParam param);

    /// <summary>
    /// 写入本批勾选明细到中间表 tax_CheckingLog（checkTime=批次时间；开发=ufdata_008.dbo，生产=本库 dbo）
    /// </summary>
    Task<bool> WriteCheckingLogAsync(DateTime checkTime, List<TaxBatchItemDto> items);

    /// <summary>按批次时间删除中间表记录（生成失败时清理，保证重试幂等）</summary>
    Task<bool> DeleteCheckingLogAsync(DateTime checkTime);

    /// <summary>
    /// 调用存储过程 dflproc_taxGenerateTaxInvoiceData 生成开票数据，返回全部结果集
    /// （结果集1=发票明细，结果集2=发票基本信息；列名->值）
    /// ERP 连接/执行失败返回 null（调用方必须检测并报错，避免静默当作生成 0 行）
    /// </summary>
    Task<List<TaxBatchResultSetDto>?> CallGenerateTaxInvoiceDataAsync(DateTime checkTime);
}

/// <summary>ERP客户参照（含税号，用于核销匹配）</summary>
public class ErpCustomerRefDto
{
    public string CusCode { get; set; } = string.Empty;
    public string CusName { get; set; } = string.Empty;
    public string? CusRegCode { get; set; }
}

/// <summary>ERP商品参照（含型号，用于核销匹配）</summary>
public class ErpInventoryRefDto
{
    public string InvCode { get; set; } = string.Empty;
    public string InvName { get; set; } = string.Empty;
    public string? InvStd { get; set; }
    public string? TaxCode { get; set; }
}
