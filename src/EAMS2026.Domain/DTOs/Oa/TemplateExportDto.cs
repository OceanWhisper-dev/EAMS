namespace EAMS2026.Domain.DTOs.Oa;

/// <summary>
/// 签呈模板导入导出数据传输对象
/// </summary>
public class TemplateExportDto
{
    public string LayoutHtml { get; set; } = string.Empty;
    public string LayoutCss { get; set; } = string.Empty;
    public string PrintHtml { get; set; } = string.Empty;
}
