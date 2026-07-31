namespace EAMS2026.Domain.Entities.Oa;

/// <summary>
/// 签呈模板 — 定义每种提案类型的表单字段配置
/// </summary>
public class SignFormTemplate
{
    public long Id { get; set; }
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string Category { get; set; } = "other";
    public string FieldsConfig { get; set; } = "{}";
    public string LayoutConfig { get; set; } = "{}";
    public string? LayoutHtml { get; set; }
    public string? LayoutCss { get; set; }
    public string? ErpReadConfig { get; set; }
    public string? ErpWriteConfig { get; set; }
    public bool IsSystem { get; set; }
    public int Version { get; set; } = 1;
    public bool IsEnabled { get; set; } = true;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
