using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.System;

namespace EAMS2026.Application.Services.System;

/// <summary>
/// 数据权限统一解析服务（Q8 决策：考勤/报表共用）。
/// 多角色规则取并集（ALL 优先）；无规则默认 SELF（白名单模块默认 DENY）。
/// </summary>
public class DataPermissionContext : IDataPermissionContext
{
    private readonly IDataPermissionRepository _dataPermissionRepository;
    private readonly IUserRepository _userRepository;
    private readonly IEmployeeRepository _employeeRepository;
    private readonly IDepartmentRepository _departmentRepository;

    public DataPermissionContext(
        IDataPermissionRepository dataPermissionRepository,
        IUserRepository userRepository,
        IEmployeeRepository employeeRepository,
        IDepartmentRepository departmentRepository)
    {
        _dataPermissionRepository = dataPermissionRepository;
        _userRepository = userRepository;
        _employeeRepository = employeeRepository;
        _departmentRepository = departmentRepository;
    }

    public async Task<DataPermissionResult> ResolveAsync(long userId, string module)
    {
        var user = await _userRepository.GetWithRolesAsync(userId);
        if (user == null)
            return new DataPermissionResult { Scope = DataScope.SELF };

        // Q-DENY 修复：super_admin 在数据权限层直接放行 ALL（与 PermissionHandler 的功能权限放行一致）。
        // 曾因仅在功能权限层放行、数据权限层未放行，super_admin（如 028，部门为空）在 vouch_modify 等
        // DenyByDefault 白名单模块被解析为 DENY → 哨兵过滤 → 查询 0 条（"应该有条数"问题根因）。
        // 勿删此分支：super_admin 必须能看到全部数据。
        if (user.Roles.Any(r => r.Code == "super_admin"))
        {
            return new DataPermissionResult
            {
                Scope = DataScope.ALL,
                UserEmployeeId = user.EmployeeId
            };
        }

        // 当前用户部门（SELF/DEPARTMENT 基准）
        long? userDeptId = null;
        if (user.EmployeeId.HasValue)
        {
            var emp = await _employeeRepository.GetByIdAsync(user.EmployeeId.Value);
            userDeptId = emp?.DepartmentId;
        }

        var deptIds = new HashSet<long>();
        var empIds = new HashSet<long>();
        var salespersonCodes = new HashSet<string>();

        // 逐角色取规则（含全局规则与适用部门规则，取并集；ALL 优先短路）
        foreach (var role in user.Roles)
        {
            var rules = await _dataPermissionRepository.GetByRoleModuleAndDeptAsync(role.Id, module, userDeptId);

            // 部门差异化（方案 B）：部门规则优先于全局规则。
            // 仓储已按"全局 OR 用户部门"过滤，此处区分二者——有部门规则时仅按部门规则判定，
            // 避免全局 ALL 覆盖部门 SELF（如 employee：销售部=SELF、其它部门=ALL）。
            var deptRules = rules.Where(r => r.DepartmentId.HasValue).ToList();
            var globalRules = rules.Where(r => !r.DepartmentId.HasValue).ToList();
            var effectiveRules = deptRules.Count > 0 ? deptRules : globalRules;

            foreach (var rule in effectiveRules)
            {
                switch (rule.DataScope)
                {
                    case DataScope.ALL:
                        return new DataPermissionResult
                        {
                            Scope = DataScope.ALL,
                            UserEmployeeId = user.EmployeeId,
                            UserDepartmentId = userDeptId
                        };
                    case DataScope.DEPARTMENT:
                        if (userDeptId.HasValue) deptIds.Add(userDeptId.Value);
                        break;
                    case DataScope.DEPT_AND_CHILDREN:
                        if (userDeptId.HasValue)
                        {
                            deptIds.Add(userDeptId.Value);
                            await CollectChildrenAsync(userDeptId.Value, deptIds);
                        }
                        break;
                    case DataScope.SELF:
                        if (user.EmployeeId.HasValue) empIds.Add(user.EmployeeId.Value);
                        break;
                    case DataScope.CUSTOM:
                        MergeCustomTargets(rule, deptIds, empIds, salespersonCodes);
                        break;
                }
            }
        }

        // 所有角色均无规则 → 默认行为：
        //   白名单模块（vouch_modify/vouch_log 等）→ 拒绝访问（DENY），保证"其它部门员工不能操作"（Q7A 决策）
        //   其它模块 → 默认 SELF（Q6 决策，行为不变）
        if (deptIds.Count == 0 && empIds.Count == 0 && salespersonCodes.Count == 0)
        {
            if (DataPermissionModuleRegistry.DenyByDefaultCodes.Contains(module))
            {
                return new DataPermissionResult
                {
                    Scope = DataScope.DENY,
                    UserEmployeeId = user.EmployeeId,
                    UserDepartmentId = userDeptId
                };
            }

            if (user.EmployeeId.HasValue) empIds.Add(user.EmployeeId.Value);
            return new DataPermissionResult
            {
                Scope = DataScope.SELF,
                UserEmployeeId = user.EmployeeId,
                UserDepartmentId = userDeptId,
                EmployeeIds = empIds.Count > 0 ? empIds.ToList() : null
            };
        }

        // 并集：有部门 → 按部门集合过滤；有员工/销售员 → 按目标集合过滤
        var scope = deptIds.Count > 0 ? DataScope.DEPARTMENT : DataScope.CUSTOM;
        return new DataPermissionResult
        {
            Scope = scope,
            UserEmployeeId = user.EmployeeId,
            UserDepartmentId = userDeptId,
            DepartmentIds = deptIds.Count > 0 ? deptIds.ToList() : null,
            EmployeeIds = empIds.Count > 0 ? empIds.ToList() : null,
            SalespersonCodes = salespersonCodes.Count > 0 ? salespersonCodes.ToList() : null
        };
    }

    /// <summary>递归收集部门及其全部子部门</summary>
    private async Task CollectChildrenAsync(long parentId, HashSet<long> result)
    {
        var children = await _departmentRepository.GetChildrenAsync(parentId);
        foreach (var child in children)
        {
            if (result.Add(child.Id))
                await CollectChildrenAsync(child.Id, result);
        }
    }

    private static void MergeCustomTargets(
        Domain.Entities.System.DataPermissionRule rule,
        HashSet<long> deptIds, HashSet<long> empIds, HashSet<string> salespersonCodes)
    {
        if (rule.TargetIds == null || rule.TargetIds.Length == 0)
            return;

        switch (rule.TargetType)
        {
            case "department":
                foreach (var id in rule.TargetIds)
                    if (long.TryParse(id, out var v)) deptIds.Add(v);
                break;
            case "employee":
                foreach (var id in rule.TargetIds)
                    if (long.TryParse(id, out var v)) empIds.Add(v);
                break;
            case "salesperson":
                foreach (var code in rule.TargetIds)
                    if (!string.IsNullOrWhiteSpace(code)) salespersonCodes.Add(code);
                break;
        }
    }
}
