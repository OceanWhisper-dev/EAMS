namespace EAMS2026.Application.Common;

public class CardRecordSearchRequest
{
    public string? EmployeeName { get; set; }
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class AttendanceReportSearchRequest
{
    public long? EmployeeId { get; set; }
    public DateTime StartDate { get; set; }
    public DateTime EndDate { get; set; }
}

public class AttendanceRecordSearchRequest
{
    public long? EmployeeId { get; set; }
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class AttendanceImportRequest
{
    public long? EmployeeId { get; set; }
    public DateTime BeginDate { get; set; }
    public DateTime EndDate { get; set; }
}

public class AttendanceAllEmployeeRequest
{
    public DateTime DoDate { get; set; }
    public DateTime? EndDate { get; set; }
}

// ========== 基础员工同步响应（所有数据源通用） ==========
public class SyncEmployeesResponse
{
    public int SyncedCount { get; set; }
    public int TotalCount { get; set; }
}

/// <summary>
/// HWATT 员工同步响应 - 在基础响应上增加 UpdatedCount
/// </summary>
public class AttendanceSyncEmployeesResponse : SyncEmployeesResponse
{
    public int UpdatedCount { get; set; }
}

// ========== 打卡记录同步 DTOs（HWATT/钉钉通用） ==========

public class AttendanceSyncCardRecordsResponse
{
    public int SyncedCount { get; set; }
}

public class AttendanceCardRecordsSyncRequest
{
    public DateTime? StartDate { get; set; }
    public DateTime? EndDate { get; set; }
}

// ========== 钉钉数据导入 DTOs（独有） ==========

public class DingTalkImportRecordRequest
{
    public string? UserId { get; set; }
    public DateTime BeginDate { get; set; }
    public DateTime EndDate { get; set; }
}

public class DingTalkImportAllRequest
{
    public DateTime DoDate { get; set; }
    public DateTime? EndDate { get; set; }
}

public class UpdateEmployeeMappingRequest
{
    public long? SystemEmployeeId { get; set; }
}