using EAMS2026.Domain.Entities.Attendance;

namespace EAMS2026.Application.Common.Interfaces.Attendance;

public interface IAttendanceCalculationService
{
    Task<int> DoAllEmployeeAttendanceAsync(DateTime doDate, DateTime? endDate = null, long operatorId = 0);
    Task<int> ImportFromHwattDeviceAsync(long employeeId, DateTime beginDate, DateTime endDate, Func<long, DateTime, Task<(TimeSpan? cardBegin, TimeSpan? cardEnd)>> hwattCardQuery, long operatorId = 0);
    Task<long> SaveAttendanceRecordAsync(long employeeId, DateTime sDate, TimeSpan? cardBegin, TimeSpan? cardEnd, long operatorId = 0);
    /// <summary>
    /// 为单员工单日排班。批量导入场景请传入循环外预加载的 planRefClasses/planTimes，
    /// 避免每员工每天循环内重复全表加载排班配置（N+1）。
    /// </summary>
    Task ScheduleOneDayAsync(long employeeId, DateTime scheduleDate, long operatorId = 0, long? existingRecordId = null,
        IReadOnlyList<AttendancePlanRefClass>? planRefClasses = null, IReadOnlyList<AttendancePlanTime>? planTimes = null);
    Task<int> ResetSchedulePeriodAsync(long employeeId, DateTime sDate, int currentPeriod);
    Task ReCalculateOneDayAsync(long employeeId, DateTime attDate, long? existingRecordId = null);
}