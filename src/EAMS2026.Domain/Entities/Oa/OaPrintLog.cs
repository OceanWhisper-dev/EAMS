namespace EAMS2026.Domain.Entities.Oa;

public class OaPrintLog
{
    public long Id { get; set; }
    public long SignFormId { get; set; }
    public long PrintTemplateId { get; set; }
    public long PrintedBy { get; set; }
    public string PrintedByName { get; set; } = string.Empty;
    public DateTime PrintedAt { get; set; } = DateTime.UtcNow;
}
