using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.DTOs.Oa;

public class SignFormListItemDto
{
    public long Id { get; set; }
    public string FormNo { get; set; } = string.Empty;
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string ProposerName { get; set; } = string.Empty;
    public string CompanyCode { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string ApprovedBy { get; set; } = string.Empty;
    public DateTime? ApprovedAt { get; set; }
    public DateTime CreatedAt { get; set; }
    public long CreatedBy { get; set; }
    public string CustomerInfo { get; set; } = string.Empty;
    public string Receiver { get; set; } = string.Empty;
    public string Attender { get; set; } = string.Empty;
    public string ReasonType { get; set; } = string.Empty;
    public string Region { get; set; } = string.Empty;
    public string FormDate { get; set; } = string.Empty;
}

public class SignFormDetailDto
{
    public long Id { get; set; }
    public string FormNo { get; set; } = string.Empty;
    public string TemplateCode { get; set; } = string.Empty;
    public string TemplateName { get; set; } = string.Empty;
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
    public string Status { get; set; } = string.Empty;
    public string ApprovedBy { get; set; } = string.Empty;
    public DateTime? ApprovedAt { get; set; }
    public long CreatedBy { get; set; }
    public DateTime CreatedAt { get; set; }
    public long UpdatedBy { get; set; }
    public DateTime UpdatedAt { get; set; }
    public List<SignFormFlowDto> FlowRecords { get; set; } = new();
    public List<SignFormErpLinkDto> ErpLinks { get; set; } = new();
}

public class SignFormCreateRequest
{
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
    public string? CustomerInfo { get; set; }
}

public class SignFormUpdateRequest
{
    public string Title { get; set; } = string.Empty;
    public string ContentData { get; set; } = "{}";
    public string CompanyCode { get; set; } = string.Empty;
    public string Receiver { get; set; } = string.Empty;
    public string Attender { get; set; } = string.Empty;
    public string CcList { get; set; } = string.Empty;
    public string? BrandContinuation { get; set; }
    public string? PriceContinuation { get; set; }
    public string LimitOrderNo { get; set; } = string.Empty;
    public string ShippingAddress { get; set; } = string.Empty;
    public string FreightPayer { get; set; } = string.Empty;
    public string? CustomerInfo { get; set; }
}

public class SignFormApproveRequest
{
    public string Comment { get; set; } = string.Empty;
    public string? Signatory { get; set; }
}

public class SignFormListQuery
{
    public string? Status { get; set; }
    public string? TemplateCode { get; set; }
    public long? ProposerId { get; set; }
    public string? Keyword { get; set; }
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public string? Attender { get; set; }
    public string? Receiver { get; set; }
    public string? CustomerInfo { get; set; }
    public string? ReasonType { get; set; }
    public string? FormNo { get; set; }
    public string? Region { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class SignFormFlowDto
{
    public long Id { get; set; }
    public long UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string RoleType { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string Comment { get; set; } = string.Empty;
    public DateTime OperatedAt { get; set; }
}

public class SignFormErpLinkDto
{
    public long Id { get; set; }
    public string LinkType { get; set; } = string.Empty;
    public string ErpTable { get; set; } = string.Empty;
    public string ErpField { get; set; } = string.Empty;
    public string ErpKey { get; set; } = string.Empty;
    public string ErpCode { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string SyncStatus { get; set; } = string.Empty;
    public string? SyncResult { get; set; }
    public DateTime? SyncAt { get; set; }
}
