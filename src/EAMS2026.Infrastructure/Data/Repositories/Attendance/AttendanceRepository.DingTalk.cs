using Dapper;
using EAMS2026.Domain.Entities.Attendance;
using EAMS2026.Domain.Interfaces.Repositories.Attendance;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Attendance;

/// <summary>
/// 钉钉数据缓存操作（partial 类）
/// </summary>
public partial class AttendanceRepository
{
    public async Task<int> SaveDingTalkEmployeesAsync(IEnumerable<DingTalkEmployeeDto> employees)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"INSERT INTO attendance_dingtalk_employees (user_id, user_name, department_id, department_name, status, created_at, synced_at)
                    VALUES (@UserId, @UserName, @DepartmentId, @DepartmentName, @Status, NOW(), NOW())
                    ON CONFLICT (user_id) DO UPDATE SET
                        user_name = EXCLUDED.user_name,
                        department_id = EXCLUDED.department_id,
                        department_name = EXCLUDED.department_name,
                        status = EXCLUDED.status,
                        synced_at = NOW()";
        return await conn.ExecuteAsync(sql, employees);
    }

    public async Task<IEnumerable<DingTalkEmployeeDto>> GetDingTalkEmployeesFromCacheAsync()
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT user_id AS UserId, user_name AS UserName, department_id AS DepartmentId,
                           department_name AS DepartmentName, status AS Status
                    FROM attendance_dingtalk_employees WHERE is_deleted = FALSE AND status = 1 ORDER BY user_id";
        return await conn.QueryAsync<DingTalkEmployeeDto>(sql);
    }

    public async Task<int> SaveDingTalkCardRecordsAsync(IEnumerable<DingTalkCardRecordDto> records)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"INSERT INTO attendance_dingtalk_card_records (user_id, user_name, work_date, check_time, check_type, time_result, base_check_time, source_type, created_at, synced_at)
                    VALUES (@UserId, @UserName, @WorkDate::date, @CheckTime, @CheckType, @TimeResult, @BaseCheckTime, 'dingtalk', NOW(), NOW())
                    ON CONFLICT (user_id, check_time) DO NOTHING";
        return await conn.ExecuteAsync(sql, records);
    }

    public async Task<IEnumerable<DingTalkCardRecordDto>> GetDingTalkCardRecordsByDateRangeAsync(DateTime startDate, DateTime endDate)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT user_id AS UserId, user_name AS UserName, work_date AS WorkDate,
                           check_time AS CheckTime, check_type AS CheckType, time_result AS TimeResult,
                           base_check_time AS BaseCheckTime
                    FROM attendance_dingtalk_card_records
                    WHERE work_date >= @StartDate::date AND work_date <= @EndDate::date AND is_deleted = FALSE
                    ORDER BY user_id, check_time";
        return await conn.QueryAsync<DingTalkCardRecordDto>(sql, new { StartDate = startDate, EndDate = endDate });
    }

    public async Task<IEnumerable<DingTalkCardRecordDto>> GetDingTalkCardRecordsByEmployeeAsync(string userId, DateTime startDate, DateTime endDate)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT user_id AS UserId, user_name AS UserName, work_date AS WorkDate,
                           check_time AS CheckTime, check_type AS CheckType, time_result AS TimeResult,
                           base_check_time AS BaseCheckTime
                    FROM attendance_dingtalk_card_records
                    WHERE user_id = @UserId AND work_date >= @StartDate::date AND work_date <= @EndDate::date AND is_deleted = FALSE
                    ORDER BY work_date, check_time";
        return await conn.QueryAsync<DingTalkCardRecordDto>(sql, new { UserId = userId, StartDate = startDate, EndDate = endDate });
    }
}
