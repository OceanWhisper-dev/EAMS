namespace EAMS2026.Domain.Entities.Oa;

public class OaPrintTemplate
{
    public long Id { get; set; }
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string SignFormTypeCode { get; set; } = string.Empty;
    public bool IsDefault { get; set; }
    public string ContentHtml { get; set; } = string.Empty;
    public bool IsEnabled { get; set; } = true;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
