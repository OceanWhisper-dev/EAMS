using Dapper;
using EAMS2026.Domain.Entities.Attendance;
using EAMS2026.Domain.Interfaces.Repositories.Attendance;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Attendance;

/// <summary>
/// HWATT 考勤机数据缓存操作（partial 类）
/// </summary>
public partial class AttendanceRepository
{
    public async Task<int> SaveHwattCardRecordsAsync(IEnumerable<HwattCardRecordDto> records)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"INSERT INTO attendance_hwatt_card_records (employee_id, card_time, card_type_id, dev_id, created_at)
                    VALUES (@EmployeeId, @CardTime, @CardTypeId, @DevId, NOW())
                    ON CONFLICT (employee_id, card_time) DO NOTHING";
        return await conn.ExecuteAsync(sql, records);
    }

    public async Task<int> SaveHwattEmployeesAsync(IEnumerable<HwattEmployeeDto> employees)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"INSERT INTO attendance_hwatt_employees (employee_id, employee_name, status, created_at, synced_at)
                    VALUES (@EmployeeId, @EmployeeName, @Status, NOW(), NOW())
                    ON CONFLICT (employee_id) DO UPDATE SET
                        employee_name = EXCLUDED.employee_name,
                        status = EXCLUDED.status,
                        synced_at = NOW()";
        return await conn.ExecuteAsync(sql, employees);
    }

    public async Task<IEnumerable<HwattEmployeeDto>> GetHwattEmployeesFromCacheAsync()
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT employee_id AS EmployeeId, employee_name AS EmployeeName, status AS Status, synced_at AS SyncedAt
                    FROM attendance_hwatt_employees WHERE is_deleted = FALSE AND status = 1 ORDER BY employee_id";
        return await conn.QueryAsync<HwattEmployeeDto>(sql);
    }

    public async Task<IEnumerable<HwattCardRecordDto>> GetCardRecordsFromCacheAsync(long employeeId, DateTime date)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT employee_id AS EmployeeId, card_time AS CardTime, card_type_id AS CardTypeId, dev_id AS DevId
                    FROM attendance_hwatt_card_records
                    WHERE employee_id = @EmployeeId AND card_date = @Date::date AND is_deleted = FALSE
                    ORDER BY card_time";
        return await conn.QueryAsync<HwattCardRecordDto>(sql, new { EmployeeId = employeeId, Date = date });
    }

    public async Task<IEnumerable<HwattCardRecordDto>> GetCardRecordsByDateRangeAsync(long employeeId, DateTime startDate, DateTime endDate)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT employee_id AS EmployeeId, card_time AS CardTime, card_type_id AS CardTypeId, dev_id AS DevId
                    FROM attendance_hwatt_card_records
                    WHERE employee_id = @EmployeeId AND card_date >= @StartDate AND card_date <= @EndDate AND is_deleted = FALSE
                    ORDER BY card_time";
        return await conn.QueryAsync<HwattCardRecordDto>(sql, new { EmployeeId = employeeId, StartDate = startDate, EndDate = endDate });
    }

    public async Task<HwattEmployeeDto?> GetHwattEmployeeByIdAsync(long employeeId)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT employee_id AS EmployeeId, employee_name AS EmployeeName, status AS Status, synced_at AS SyncedAt
                    FROM attendance_hwatt_employees
                    WHERE employee_id = @EmployeeId AND is_deleted = FALSE";
        return await conn.QueryFirstOrDefaultAsync<HwattEmployeeDto>(sql, new { EmployeeId = employeeId });
    }
}
