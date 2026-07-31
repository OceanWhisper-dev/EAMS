namespace EAMS2026.Domain.DTOs.Oa;

public class SignFormContactMappingDto
{
    public long Id { get; set; }
    public long EmployeeId { get; set; }
    public string EmployeeName { get; set; } = string.Empty;
    public string? Department { get; set; }
    public string ContactType { get; set; } = string.Empty;
    public int SortOrder { get; set; }
}

public class SignFormContactMappingCreateRequest
{
    public long EmployeeId { get; set; }
    public string ContactType { get; set; } = string.Empty;
    public int SortOrder { get; set; } = 0;
    public string? ManualName { get; set; }
    public string? ManualDept { get; set; }
}

public class EmployeeOptionDto
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? DepartmentName { get; set; }
    public long? DepartmentId { get; set; }
}
