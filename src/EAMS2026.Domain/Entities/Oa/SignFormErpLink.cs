namespace EAMS2026.Domain.Entities.Oa;

/// <summary>
/// 签呈ERP关联 — 记录签呈与U8 ERP数据的关联和同步状态
/// </summary>
public class SignFormErpLink
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public string LinkType { get; set; } = string.Empty;
    public string ErpTable { get; set; } = string.Empty;
    public string ErpField { get; set; } = string.Empty;
    public string ErpKey { get; set; } = string.Empty;
    public string ErpCode { get; set; } = string.Empty;
    public string Action { get; set; } = "readwrite";
    public string SyncStatus { get; set; } = "pending";
    public string? SyncResult { get; set; }
    public DateTime? SyncAt { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
