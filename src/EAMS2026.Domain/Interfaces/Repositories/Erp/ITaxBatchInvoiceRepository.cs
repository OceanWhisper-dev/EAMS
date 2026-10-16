using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// 批量开票仓储接口（eams2026 PostgreSQL 侧）
/// 管理：开票批次、勾选明细、生成结果（JSONB）、金税模板版本与列映射、字段字典、开票基础数据
/// </summary>
public interface ITaxBatchInvoiceRepository
{
    // ==================== 批次 ====================

    /// <summary>创建批次主表，返回批次ID</summary>
    Task<long> CreateBatchAsync(TaxBatchDto batch);

    /// <summary>批量插入勾选明细（同一事务）</summary>
    Task SaveBatchDetailsAsync(long batchId, List<TaxBatchItemDto> items);

    /// <summary>按ID查询批次（含明细）</summary>
    Task<TaxBatchDto?> GetBatchAsync(long batchId);

    /// <summary>分页查询批次历史</summary>
    Task<PagedResult<TaxBatchDto>> ListBatchesAsync(int page, int pageSize);

    /// <summary>更新批次统计（结果行数/折扣质疑数/状态）</summary>
    Task UpdateBatchStatsAsync(long batchId, int resultCount, int zkWarnCount, string status);
    /// <summary>原子抢占生成锁：仅当批次 status='GENERATED' 时置为 'GENERATING'，防止双击/并发重复生成</summary>
    Task<bool> TryBeginGenerateAsync(long batchId);
    /// <summary>释放生成锁：失败回退 status='GENERATED' 以便重试</summary>
    Task<bool> UnlockGenerateAsync(long batchId);

    /// <summary>查询指定日期范围内已生成批次的 idlsid 集合（前端颜色警示）</summary>
    Task<List<long>> GetGeneratedIdlsidsAsync(DateTime? dateFrom, DateTime? dateTo);

    // ==================== 生成结果 ====================

    /// <summary>保存批次生成结果（SP 多结果集落库，payload=整行列名->值）</summary>
    Task SaveBatchResultsAsync(long batchId, List<TaxBatchResultSetDto> resultSets);

    /// <summary>按批次ID查询生成结果（按结果集分组）</summary>
    Task<List<TaxBatchResultSetDto>> GetBatchResultsAsync(long batchId);

    // ==================== 模板 ====================

    /// <summary>保存模板版本（含列映射），返回模板ID</summary>
    Task<long> SaveTemplateAsync(TaxTemplateDto template);

    /// <summary>模板列表（含列映射，按版本倒序）</summary>
    Task<List<TaxTemplateDto>> ListTemplatesAsync();

    /// <summary>切换生效模板版本（同一模板名下 active 唯一）</summary>
    Task ActivateTemplateAsync(long templateId);

    /// <summary>按ID查模板（含列映射）</summary>
    Task<TaxTemplateDto?> GetTemplateAsync(long templateId);

    /// <summary>删除模板（含级联删除列映射）</summary>
    Task<bool> DeleteTemplateAsync(long templateId);

    /// <summary>获取当前生效模板</summary>
    Task<TaxTemplateDto?> GetActiveTemplateAsync();

    /// <summary>更新模板列映射（先删后插，用于人工核对后保存）</summary>
    Task UpdateTemplateMappingsAsync(long templateId, List<TaxTemplateColumnMapDto> mappings);

    /// <summary>按存货分类编码批量查商品税收编码（勾选表补全用）</summary>
    Task<Dictionary<string, TaxGoodsTaxCodeDto>> GetGoodsTaxCodesByCinvccodesAsync(IEnumerable<string> cinvccodes);

    /// <summary>取全部商品税收编码（含空 goods_tax_code，检查修复 U8 cinvdefine5 用）</summary>
    Task<List<TaxGoodsTaxCodeDto>> GetAllGoodsTaxCodesAsync();

    /// <summary>按客户名称批量查客户开票信息（勾选表补全用，默认取 is_default_address）</summary>
    Task<Dictionary<string, TaxCustomerInfoDto>> GetCustomerInfosByNamesAsync(IEnumerable<string> customerNames);

    // ==================== 字段字典 ====================

    /// <summary>字段字典列表（SP 输出列，供自动映射）</summary>
    Task<List<TaxFieldDictDto>> ListFieldDictAsync();

    // ==================== 基础数据 ====================

    /// <summary>商品税收编码列表（分页+关键字）</summary>
    Task<PagedResult<TaxGoodsTaxCodeDto>> ListGoodsTaxCodesAsync(string? keyword, int page, int pageSize);

    /// <summary>单个保存商品税收编码（新增或按 cinvccode 更新）</summary>
    Task<bool> SaveGoodsTaxCodeAsync(TaxGoodsTaxCodeDto item);

    /// <summary>删除商品税收编码</summary>
    Task<bool> DeleteGoodsTaxCodeAsync(string cinvccode);

    /// <summary>批量 upsert 商品税收编码（Excel 导入；TD-IMPORT 返回 (新增数, 已有更新数)）</summary>
    Task<(int Inserted, int Updated)> UpsertGoodsTaxCodesAsync(List<TaxGoodsTaxCodeDto> items);

    /// <summary>清空商品税收编码（返回删除行数；仅税票管理员可用）</summary>
    Task<int> ClearGoodsTaxCodesAsync();

    /// <summary>客户开票信息列表（分页+关键字）</summary>
    Task<PagedResult<TaxCustomerInfoDto>> ListCustomerInfosAsync(string? keyword, int page, int pageSize);

    /// <summary>全量客户开票信息（U8 检查修复回写遍历用，无分页）</summary>
    Task<List<TaxCustomerInfoDto>> GetAllCustomerInfosAsync();

    /// <summary>单个保存客户开票信息（新增或按 autoid 更新）</summary>
    Task<bool> SaveCustomerInfoAsync(TaxCustomerInfoDto item);

    /// <summary>删除客户开票信息</summary>
    Task<bool> DeleteCustomerInfoAsync(int autoid);

    /// <summary>批量 upsert 客户开票信息（Excel 导入；TD-IMPORT 返回 (新增数, 已有更新数)）</summary>
    Task<(int Inserted, int Updated)> UpsertCustomerInfosAsync(List<TaxCustomerInfoDto> items);

    /// <summary>清空客户开票信息（返回删除行数；仅税票管理员可用）</summary>
    Task<int> ClearCustomerInfosAsync();
}
