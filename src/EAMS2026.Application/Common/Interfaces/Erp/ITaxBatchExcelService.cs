using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 批量开票 Excel 辅助服务接口（模板解析/导出，实现位于 Infrastructure，使用 EPPlus）
/// </summary>
public interface ITaxBatchExcelService
{
    /// <summary>解析上传模板 xlsx 的表头，按字段字典自动映射，返回待人工核对草案</summary>
    Task<TaxTemplateDto> ParseTemplateAsync(byte[] fileBytes, string fileName);

    /// <summary>按模板列映射从生成结果生成开票 xlsx（多 sheet 由模板 sheet_count 决定）</summary>
    Task<byte[]> ExportBatchAsync(TaxTemplateDto template, List<TaxBatchResultSetDto> resultSets);

    /// <summary>解析基础数据导入 xlsx（type=goods|customer），返回待入库列表</summary>
    Task<(List<TaxGoodsTaxCodeDto> Goods, List<TaxCustomerInfoDto> Customers, List<string> Errors)>
        ParseBaseDataAsync(byte[] fileBytes, string type);

    /// <summary>读取基础数据导入列名映射（type=goods|customer，未配置时返回默认官方列名）</summary>
    Task<Dictionary<string, string>> GetColumnMapAsync(string type);

    /// <summary>保存基础数据导入列名映射（Excel 列名 → 目标字段）</summary>
    Task<bool> SaveColumnMapAsync(string type, Dictionary<string, string> map, long? userId);
}
