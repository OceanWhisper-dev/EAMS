using EAMS2026.Domain.Enums;

namespace EAMS2026.Application.Common.Interfaces.System;

/// <summary>
/// 数据权限解析结果：多角色规则取并集，ALL 优先；无规则时默认 SELF。
/// 各模块据此生成行级过滤条件（考勤按部门/员工，报表按销售员）。
/// </summary>
public class DataPermissionResult
{
    /// <summary>最终有效范围（无规则时 SELF）</summary>
    public DataScope Scope { get; set; } = DataScope.SELF;

    /// <summary>当前用户员工 ID（SELF 档 / 部门归属用）</summary>
    public long? UserEmployeeId { get; set; }

    /// <summary>当前用户所属部门 ID（DEPARTMENT/DEPT_AND_CHILDREN 基准）</summary>
    public long? UserDepartmentId { get; set; }

    /// <summary>部门目标集合（DEPARTMENT/DEPT_AND_CHILDREN 展开 + CUSTOM-department），ALL 时为 null</summary>
    public List<long>? DepartmentIds { get; set; }

    /// <summary>员工目标集合（CUSTOM-employee），ALL 时为 null</summary>
    public List<long>? EmployeeIds { get; set; }

    /// <summary>销售员目标集合（CUSTOM-salesperson），ALL 时为 null</summary>
    public List<string>? SalespersonCodes { get; set; }

    /// <summary>是否全部数据（不过滤）</summary>
    public bool IsAll => Scope == DataScope.ALL;

    /// <summary>是否拒绝访问（无规则默认拒绝白名单模块，如 vouch_modify/vouch_log）</summary>
    public bool IsDenied => Scope == DataScope.DENY;
}

public interface IDataPermissionContext
{
    /// <summary>
    /// 解析用户在某模块的有效数据范围。
    /// 合并规则：任一角色 ALL → 全部；其余档取并集（部门/员工/销售员集合合并）；
    /// 所有角色均无规则 → 默认 SELF（本人数据）。
    /// </summary>
    Task<DataPermissionResult> ResolveAsync(long userId, string module);
}
