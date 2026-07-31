namespace EAMS2026.Domain.DTOs.Oa;

public class SignFormTemplateDto
{
    public long Id { get; set; }
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string FieldsConfig { get; set; } = "{}";
    public string LayoutConfig { get; set; } = "{}";
    public string? LayoutHtml { get; set; }
    public string? LayoutCss { get; set; }
    public string? ErpReadConfig { get; set; }
    public string? ErpWriteConfig { get; set; }
    public bool IsSystem { get; set; }
    public int Version { get; set; }
    public bool IsEnabled { get; set; }
    public DateTime UpdatedAt { get; set; }
}

public class SignFormTemplateCreateRequest
{
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string Category { get; set; } = "other";
    public string FieldsConfig { get; set; } = "{}";
    public string LayoutConfig { get; set; } = "{}";
    public string? LayoutHtml { get; set; }
    public string? LayoutCss { get; set; }
    public string? ErpReadConfig { get; set; }
    public string? ErpWriteConfig { get; set; }
}

public class SignFormTemplateUpdateRequest
{
    public string TemplateName { get; set; } = string.Empty;
    public string Category { get; set; } = "other";
    public string FieldsConfig { get; set; } = "{}";
    public string LayoutConfig { get; set; } = "{}";
    public string? LayoutHtml { get; set; }
    public string? LayoutCss { get; set; }
    public string? ErpReadConfig { get; set; }
    public string? ErpWriteConfig { get; set; }
    public bool IsEnabled { get; set; } = true;
}
