using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 批量开票服务接口（未开票发货单查询/勾选/生成/导出/模板/基础数据）
/// </summary>
public interface ITaxBatchInvoiceService
{
    // ==================== 未开票发货单查询 ====================

    /// <summary>查询未开票发货单（U8 视图函数，日期参数化；并补全本地开票基础信息）</summary>
    Task<PagedResult<UninvoicedDispatchRowDto>> QueryDispatchForBatchAsync(TaxDispatchForBatchQueryParam param);

    /// <summary>查询指定日期范围内已生成批次的 idlsid 集合（前端颜色警示）</summary>
    Task<List<long>> GetGeneratedIdlsidsAsync(DateTime? dateFrom, DateTime? dateTo);

    // ==================== 批次 ====================

    /// <summary>创建批次（写批次主表+勾选明细），返回批次ID</summary>
    Task<long> CreateBatchAsync(TaxBatchCreateRequest request, long userId);

    /// <summary>执行生成：写 U8 中间表 → 调 SP → 结果落库 → 更新批次统计（单事务回滚）</summary>
    Task<TaxBatchGenerateResult> GenerateAsync(long batchId);

    /// <summary>批次详情（主表+明细+生成结果）</summary>
    Task<TaxBatchDto?> GetBatchAsync(long batchId);

    /// <summary>批次历史（分页）</summary>
    Task<PagedResult<TaxBatchDto>> ListBatchesAsync(int page, int pageSize);

    // ==================== 导出 ====================

    /// <summary>按模板版本导出开票 xlsx（模板列映射取生成结果 payload）</summary>
    Task<byte[]> ExportBatchAsync(long batchId, long templateId);

    // ==================== 模板 ====================

    /// <summary>上传模板 xlsx：解析表头 + 按字段字典自动映射，返回待人工核对草案</summary>
    Task<TaxTemplateDto> UploadTemplateAsync(byte[] fileBytes, string fileName, long userId);

    /// <summary>保存人工核对后的列映射并生效</summary>
    Task SaveTemplateMappingsAsync(long templateId, List<TaxTemplateColumnMapDto> mappings);

    /// <summary>模板列表（含列映射）</summary>
    Task<List<TaxTemplateDto>> ListTemplatesAsync();

    /// <summary>删除模板（含级联删除列映射）</summary>
    Task DeleteTemplateAsync(long templateId);

    /// <summary>切换生效模板版本</summary>
    Task ActivateTemplateAsync(long templateId);

    /// <summary>字段字典列表（SP 输出列，供模板映射人工核对时选择）</summary>
    Task<List<TaxFieldDictDto>> ListFieldDictAsync();

    // ==================== 基础数据 ====================

    /// <summary>商品税收编码列表（分页+关键字）</summary>
    Task<PagedResult<TaxGoodsTaxCodeDto>> ListGoodsTaxCodesAsync(string? keyword, int page, int pageSize);

    /// <summary>单个保存商品税收编码（新增或更新）</summary>
    Task<bool> SaveGoodsTaxCodeAsync(TaxGoodsTaxCodeDto item);

    /// <summary>删除商品税收编码</summary>
    Task<bool> DeleteGoodsTaxCodeAsync(string cinvccode);

    /// <summary>客户开票信息列表（分页+关键字）</summary>
    Task<PagedResult<TaxCustomerInfoDto>> ListCustomerInfosAsync(string? keyword, int page, int pageSize);

    /// <summary>单个保存客户开票信息（新增或更新）</summary>
    Task<bool> SaveCustomerInfoAsync(TaxCustomerInfoDto item);

    /// <summary>删除客户开票信息</summary>
    Task<bool> DeleteCustomerInfoAsync(int autoid);

    /// <summary>Excel 批量导入基础数据（商品税收编码 / 客户开票信息），返回导入结果</summary>
    Task<TaxBaseDataImportResult> ImportBaseDataAsync(byte[] fileBytes, string type);

    /// <summary>读取基础数据导入列名映射（type=goods|customer，未配置时返回默认官方列名）</summary>
    Task<Dictionary<string, string>> GetBaseDataColumnMapAsync(string type);

    /// <summary>保存基础数据导入列名映射（Excel 列名 → 目标字段）</summary>
    Task<bool> SaveBaseDataColumnMapAsync(string type, Dictionary<string, string> map, long? userId);

    /// <summary>清空基础数据（type=goods|customer；仅税票管理员，需二次确认标记）</summary>
    Task<int> ClearBaseDataAsync(string type, string confirmToken, long? userId);

    /// <summary>
    /// 检查并修复 U8 存货档案 inventory.cinvdefine5（商品税收编码页"检查修复 U8"按钮）：
    /// 以本地 tax_goods_tax_code 为准覆盖写（有值也覆盖，与保存/导入回写原则一致），
    /// WHERE cinvccode 命中该分类下全部存货行；U8 中不存在该分类仅统计不修改。
    /// </summary>
    Task<TaxU8RepairResult> RepairGoodsU8Async();

    /// <summary>
    /// 检查并修复 U8 客户档案 Customer（客户开票信息页"检查修复 U8"按钮）：
    /// 以本地 tax_customer_info 为准覆盖写（语义与保存一致）；同名多行全部覆盖更新并计入 Repaired；
    /// 匹配 0 行（U8 中未找到）→ 计入 Mismatch（仅统计不修改）。
    /// </summary>
    Task<TaxU8RepairResult> RepairCustomerU8Async();
}
