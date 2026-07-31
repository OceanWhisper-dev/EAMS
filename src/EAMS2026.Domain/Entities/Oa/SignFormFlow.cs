namespace EAMS2026.Domain.Entities.Oa;

/// <summary>
/// 签呈审批流记录
/// </summary>
public class SignFormFlow
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public long UserId { get; set; }
    public string UserName { get; set; } = string.Empty;
    public string RoleType { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string Comment { get; set; } = string.Empty;
    public DateTime OperatedAt { get; set; } = DateTime.UtcNow;
}
