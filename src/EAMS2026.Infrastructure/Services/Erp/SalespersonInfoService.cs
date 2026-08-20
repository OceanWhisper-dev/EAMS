using Dapper;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp.Report;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>
/// 当前用户业务员信息解析实现（共享 helper，ReportService 与税票数据权限共用）。
/// 逻辑来源：原 ReportService.GetCurrentUserSalespersonInfoAsync，提取为独立服务避免重复。
/// </summary>
public class SalespersonInfoService : ISalespersonInfoProvider
{
    private readonly DbConnectionFactory _connectionFactory;
    private readonly ILogger<SalespersonInfoService> _logger;

    public SalespersonInfoService(DbConnectionFactory connectionFactory, ILogger<SalespersonInfoService> logger)
    {
        _connectionFactory = connectionFactory;
        _logger = logger;
    }

    public async Task<CurrentUserSalespersonDto> GetCurrentUserSalespersonInfoAsync(long userId)
    {
        try
        {
            using var conn = _connectionFactory.CreateConnection();
            var row = await conn.QueryFirstOrDefaultAsync(
                @"SELECT sp.salesperson_code, sp.salesperson_name, sp.type
                  FROM erp_settings_salesperson_map sp
                  INNER JOIN sys_users u ON u.employee_id = sp.employee_id
                  WHERE u.id = @UserId AND u.is_deleted = FALSE",
                new { UserId = userId });

            var code = row?.salesperson_code as string;
            var name = row?.salesperson_name as string;
            var type = row?.type as string;

            return new CurrentUserSalespersonDto
            {
                IsSalesperson = code != null,
                SalespersonCode = code,
                SalespersonName = name,
                Type = type
            };
        }
        catch (Exception ex) when (ex.Message.Contains("does not exist"))
        {
            _logger.LogWarning(ex, "业务员映射表不存在，返回默认值");
            return new CurrentUserSalespersonDto { IsSalesperson = false };
        }
    }

    public async Task<Dictionary<string, string>> GetSalespersonNamesByCodesAsync(IEnumerable<string> codes)
    {
        var codeList = codes.Where(c => !string.IsNullOrWhiteSpace(c)).Distinct().ToList();
        if (codeList.Count == 0)
            return new Dictionary<string, string>();

        using var conn = _connectionFactory.CreateConnection();
        var rows = await conn.QueryAsync<(string Code, string? Name)>(
            @"SELECT salesperson_code AS Code, salesperson_name AS Name
              FROM erp_settings_salesperson_map
              WHERE salesperson_code = ANY(@Codes)",
            new { Codes = codeList });
        return rows.ToDictionary(r => r.Code, r => r.Name ?? "");
    }

    public async Task<Dictionary<long, string>> GetSalespersonNamesByEmployeeIdsAsync(IEnumerable<long> employeeIds)
    {
        var idList = employeeIds.Distinct().ToList();
        if (idList.Count == 0)
            return new Dictionary<long, string>();

        using var conn = _connectionFactory.CreateConnection();
        var rows = await conn.QueryAsync<(long EmployeeId, string? Name)>(
            @"SELECT employee_id AS EmployeeId, salesperson_name AS Name
              FROM erp_settings_salesperson_map
              WHERE employee_id = ANY(@EmployeeIds)",
            new { EmployeeIds = idList });
        return rows.ToDictionary(r => r.EmployeeId, r => r.Name ?? "");
    }

    public async Task<Dictionary<long, string>> GetSalespersonCodesByEmployeeIdsAsync(IEnumerable<long> employeeIds)
    {
        var idList = employeeIds.Distinct().ToList();
        if (idList.Count == 0)
            return new Dictionary<long, string>();

        using var conn = _connectionFactory.CreateConnection();
        var rows = await conn.QueryAsync<(long EmployeeId, string? Code)>(
            @"SELECT employee_id AS EmployeeId, salesperson_code AS Code
              FROM erp_settings_salesperson_map
              WHERE employee_id = ANY(@EmployeeIds)",
            new { EmployeeIds = idList });
        return rows.ToDictionary(r => r.EmployeeId, r => r.Code ?? "");
    }

    public async Task<List<string>> GetSalespersonCodesByDepartmentIdsAsync(IEnumerable<long> departmentIds)
    {
        var idList = departmentIds.Distinct().ToList();
        if (idList.Count == 0)
            return new List<string>();

        using var conn = _connectionFactory.CreateConnection();
        var rows = await conn.QueryAsync<string>(
            @"SELECT DISTINCT sp.salesperson_code
              FROM erp_settings_salesperson_map sp
              INNER JOIN sys_employees e ON e.id = sp.employee_id AND e.is_deleted = FALSE
              WHERE e.department_id = ANY(@DepartmentIds)
                AND sp.salesperson_code IS NOT NULL AND sp.salesperson_code <> ''",
            new { DepartmentIds = idList });
        return rows.ToList();
    }

    public async Task<List<string>> GetSalespersonNamesByDepartmentIdsAsync(IEnumerable<long> departmentIds)
    {
        var idList = departmentIds.Distinct().ToList();
        if (idList.Count == 0)
            return new List<string>();

        using var conn = _connectionFactory.CreateConnection();
        var rows = await conn.QueryAsync<string>(
            @"SELECT DISTINCT sp.salesperson_name
              FROM erp_settings_salesperson_map sp
              INNER JOIN sys_employees e ON e.id = sp.employee_id AND e.is_deleted = FALSE
              WHERE e.department_id = ANY(@DepartmentIds)
                AND sp.salesperson_name IS NOT NULL AND sp.salesperson_name <> ''",
            new { DepartmentIds = idList });
        return rows.ToList();
    }
}
