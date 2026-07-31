namespace EAMS2026.Domain.DTOs.Oa;

public class OaPrintTemplateDto
{
    public long Id { get; set; }
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string SignFormTypeCode { get; set; } = string.Empty;
    public bool IsDefault { get; set; }
    public string ContentHtml { get; set; } = string.Empty;
    public bool IsEnabled { get; set; }
}

public class OaPrintTemplateCreateRequest
{
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string SignFormTypeCode { get; set; } = string.Empty;
    public bool IsDefault { get; set; }
    public string ContentHtml { get; set; } = string.Empty;
}

public class OaPrintTemplateUpdateRequest
{
    public string TemplateName { get; set; } = string.Empty;
    public bool IsDefault { get; set; }
    public string ContentHtml { get; set; } = string.Empty;
    public bool IsEnabled { get; set; } = true;
}

public class OaPrintLogDto
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public string TemplateName { get; set; } = string.Empty;
    public string PrintedByName { get; set; } = string.Empty;
    public DateTime PrintedAt { get; set; }
}
