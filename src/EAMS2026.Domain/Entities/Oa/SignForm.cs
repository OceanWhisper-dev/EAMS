namespace EAMS2026.Domain.Entities.Oa;

/// <summary>
/// 签呈主表 — 一份签呈审批单
/// </summary>
public class SignForm
{
    public long Id { get; set; }
    public string FormNo { get; set; } = string.Empty;
    public string TemplateCode { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string ContentData { get; set; } = "{}";
    public long ProposerId { get; set; }
    public string ProposerName { get; set; } = string.Empty;
    public string CompanyCode { get; set; } = string.Empty;
    public string Receiver { get; set; } = string.Empty;
    public string Attender { get; set; } = string.Empty;
    public string CcList { get; set; } = string.Empty;
    public string? BrandContinuation { get; set; }
    public string? PriceContinuation { get; set; }
    public string LimitOrderNo { get; set; } = string.Empty;
    public string ShippingAddress { get; set; } = string.Empty;
    public string FreightPayer { get; set; } = string.Empty;
    public string CustomerInfo { get; set; } = string.Empty;
    public DateOnly? FormDate { get; set; }
    public string Status { get; set; } = "Draft";
    public string ApprovedBy { get; set; } = string.Empty;
    public DateTime? ApprovedAt { get; set; }
    public long CreatedBy { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public long UpdatedBy { get; set; }
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
    public bool IsDeleted { get; set; }
}
