namespace EAMS2026.Domain.Entities.Oa;

public class SignFormContactMapping
{
    public long Id { get; set; }
    public long EmployeeId { get; set; }
    public string ContactType { get; set; } = string.Empty;
    public int SortOrder { get; set; }
    public string DisplayName { get; set; } = string.Empty;
    public string Department { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}
