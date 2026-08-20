using EAMS2026.Domain.DTOs.Erp.Report;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 当前用户业务员信息解析（数据权限/报表过滤共用，Q4A 决策）。
/// 实现复用 erp_settings_salesperson_map 映射：用户 → 员工 → 销售员编码。
/// </summary>
public interface ISalespersonInfoProvider
{
    /// <summary>解析当前用户映射的业务员信息；未映射时 IsSalesperson=false</summary>
    Task<CurrentUserSalespersonDto> GetCurrentUserSalespersonInfoAsync(long userId);

    /// <summary>按销售员编码批量查询姓名（数据权限 CUSTOM-salesperson 目标 → 姓名集合，签呈 attender 匹配用）</summary>
    Task<Dictionary<string, string>> GetSalespersonNamesByCodesAsync(IEnumerable<string> codes);

    /// <summary>按系统员工 ID 批量查询映射的销售员姓名（数据权限员工目标 → 税票 salesperson_name 过滤用）</summary>
    Task<Dictionary<long, string>> GetSalespersonNamesByEmployeeIdsAsync(IEnumerable<long> employeeIds);

    /// <summary>按部门 ID 批量查询该部门员工的销售员姓名（数据权限部门目标 → 税票 salesperson_name 过滤用）</summary>
    Task<List<string>> GetSalespersonNamesByDepartmentIdsAsync(IEnumerable<long> departmentIds);

    /// <summary>按系统员工 ID 批量查询映射的销售员编码（单据修改 U8 cPersonCode 过滤用）</summary>
    Task<Dictionary<long, string>> GetSalespersonCodesByEmployeeIdsAsync(IEnumerable<long> employeeIds);

    /// <summary>按部门 ID 批量查询该部门员工的销售员编码（单据修改 U8 cPersonCode 过滤用）</summary>
    Task<List<string>> GetSalespersonCodesByDepartmentIdsAsync(IEnumerable<long> departmentIds);
}
