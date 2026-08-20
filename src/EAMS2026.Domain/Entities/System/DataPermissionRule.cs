using EAMS2026.Domain.Enums;

namespace EAMS2026.Domain.Entities.System;

public class DataPermissionRule : BaseEntity
{
    public long RoleId { get; set; }
    public string Module { get; set; } = string.Empty;

    /// <summary>适用部门ID（NULL=全局规则，对角色所有用户生效；指定值=仅该部门用户生效，与全局规则并集）</summary>
    public long? DepartmentId { get; set; }

    public DataScope DataScope { get; set; } = DataScope.DEPARTMENT;

    /// <summary>CUSTOM 目标类型：department=部门, employee=员工, salesperson=销售员（仅 CUSTOM 档有效）</summary>
    public string? TargetType { get; set; }

    /// <summary>CUSTOM 目标 ID/编码列表（部门ID/员工ID/销售员编码，字符串存储，仅 CUSTOM 档有效）</summary>
    /// <remarks>使用 string[] 而非 List&lt;string&gt;：与 PG text[]（Npgsql 返回 string[]）类型一致，Dapper 可直接映射</remarks>
    public string[]? TargetIds { get; set; }

    /// <summary>冗余展示字段：角色名称（查询 JOIN 填充）</summary>
    public string? RoleName { get; set; }

    public Role? Role { get; set; }
}
