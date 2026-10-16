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

    /// <summary>
    /// 回填 U8 存货档案 inventory.cinvdefine5（税收分类编码，按存货分类编码 cinvccode 批量更新）。
    /// 规则：GoodsTaxCode 为空跳过；U8 中不存在该存货分类（UPDATE 影响 0 行）抛异常中止。
    /// </summary>
    Task BackfillInventoryTaxCodeAsync(IReadOnlyCollection<(string Cinvccode, string GoodsTaxCode)> items);

    /// <summary>
    /// 检查并修复 U8 存货档案 inventory.cinvdefine5：
    /// 以本地为准覆盖写（有值也覆盖，与保存/导入回写原则一致），
    /// WHERE cinvccode 命中该分类下全部存货行；U8 中不存在该分类计入未修复（仅统计不报错）。
    /// </summary>
    Task<TaxU8RepairResult> RepairInventoryTaxCodesAsync(IReadOnlyDictionary<string, string> cinvccodeToTaxCode);

    /// <summary>
    /// 回填 U8 客户档案 Customer（按客户名称 cCusName 精确匹配，以本地为准覆盖写）。
    /// 字段映射：taxpayer_id→cCusRegCode, address→cCusAddress, phone→cCusBP,
    /// bank_name→cCusBank, bank_account_number→cCusAccount, email→cCusEmail。
    /// 规则：CustomerName 为空跳过；U8 匹配 0 行（客户不存在）跳过并返回该客户名称（不抛异常，由调用方决定处理）；
    /// 匹配 1 行或多行（同名）均执行覆盖更新（WHERE cCusName 命中全部同名客户行，与"检查修复 U8"原则一致）；
    /// 写失败抛异常（SafeErpWriteAsync 语义，调用方不得静默降级）。
    /// </summary>
    /// <returns>U8 中未找到的客户名称列表（其余已成功覆盖回写）</returns>
    Task<List<string>> BackfillCustomerInfoAsync(IReadOnlyCollection<TaxCustomerInfoDto> items);

    /// <summary>
    /// 检查并修复 U8 客户档案 Customer（语义与保存一致：以本地为准覆盖写）。
    /// 每客户匹配 1 行或多行（同名）→ 全部覆盖并计入 Repaired；匹配 0 行 → 计入 Mismatch（未覆盖，仅统计不报错）。
    /// </summary>
    Task<TaxU8RepairResult> RepairCustomerInfosAsync(IReadOnlyCollection<TaxCustomerInfoDto> items);

    /// <summary>
    /// 同步客户开票信息到 U8 基准表（定时修复 dflproc_taxRepairCustomerU8 的取数源）：
    /// 按 customerName upsert（UPDATE 命中则覆盖，否则 INSERT；customerName 空跳过）。
    /// 与 U8 库 scripts/tax-repair-u8-sqlserver2005.sql 中基准表 DDL 对应。
    /// 写失败抛异常（SafeErpWriteAsync 语义，调用方不得静默降级）。
    /// </summary>
    Task UpsertCustomerInfoBaselinesAsync(IReadOnlyCollection<TaxCustomerInfoDto> items);

    /// <summary>
    /// 同步商品税收编码到 U8 基准表（定时修复 dflproc_taxRepairGoodsU8 的取数源）：
    /// 按 cInvCCode upsert（UPDATE 命中则覆盖，否则 INSERT；cInvCCode 空跳过）。
    /// 写失败抛异常（SafeErpWriteAsync 语义，调用方不得静默降级）。
    /// </summary>
    Task UpsertGoodsTaxCodeBaselinesAsync(IReadOnlyCollection<(string Cinvccode, string Cinvcname, string GoodsTaxCode)> items);

    /// <summary>
    /// 清空 U8 商品税收编码基准表（与 ClearBaseData(goods) 联动）：
    /// 须在本地 PG 清空之前成功，防止定时修复 dflproc_taxRepairGoodsU8 用已清空的旧基准回写 inventory。
    /// 写失败抛异常（SafeErpWriteAsync 语义，调用方不得静默降级）。
    /// </summary>
    Task ClearGoodsTaxCodeBaselinesAsync();

    /// <summary>
    /// 清空 U8 客户开票信息基准表（与 ClearBaseData(customer) 联动）：
    /// 须在本地 PG 清空之前成功，防止定时修复 dflproc_taxRepairCustomerU8 用已清空的旧基准回写 Customer。
    /// 写失败抛异常（SafeErpWriteAsync 语义，调用方不得静默降级）。
    /// </summary>
    Task ClearCustomerInfoBaselinesAsync();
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
