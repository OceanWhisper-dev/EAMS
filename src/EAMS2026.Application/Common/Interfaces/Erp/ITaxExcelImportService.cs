using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 数电票平台 xlsx 导入解析服务接口（实现位于 Infrastructure）
/// </summary>
public interface ITaxExcelImportService
{
    /// <summary>解析数电票平台导出的 xlsx，返回税票聚合列表（按开票日期升序）</summary>
    List<TaxInvoiceDto> GetInvoices(byte[] fileBytes);
}
