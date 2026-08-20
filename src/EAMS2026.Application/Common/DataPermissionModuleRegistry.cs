namespace EAMS2026.Application.Common;

/// <summary>数据权限模块元数据：供配置页前端自枚举、Context 默认行为使用（方案 A+B 决策）</summary>
public class DataPermissionModuleInfo
{
    /// <summary>模块标识（与 Service 中 ResolveAsync 的 module 参数一致）</summary>
    public string Code { get; set; } = string.Empty;

    /// <summary>显示名称（配置页下拉）</summary>
    public string Name { get; set; } = string.Empty;

    /// <summary>支持的目标类型（CUSTOM 档）：department=部门, employee=员工, salesperson=销售员</summary>
    public List<string> TargetTypes { get; set; } = new();

    /// <summary>无规则默认行为：true=拒绝(DENY)，false=仅本人(SELF)</summary>
    public bool DenyByDefault { get; set; }
}

/// <summary>
/// 数据权限模块注册表（单一数据源）：
/// - 前端「数据权限配置 → 模块下拉 / 目标类型」从 GET /api/data-permission/modules 读取（免改前端）
/// - Context 的无规则默认白名单（DenyByDefault）从此读取（免改 Context）
/// - 新增模块：此处加一条 + 对应 Service 实现过滤逻辑即可
/// </summary>
public static class DataPermissionModuleRegistry
{
    public static readonly IReadOnlyList<DataPermissionModuleInfo> Modules = new List<DataPermissionModuleInfo>
    {
        new() { Code = "attendance", Name = "考勤管理", TargetTypes = { "department", "employee" } },
        new() { Code = "erp_report", Name = "ERP报表", TargetTypes = { "department", "employee", "salesperson" } },
        new() { Code = "signform", Name = "签呈", TargetTypes = { "department", "employee", "salesperson" } },
        new() { Code = "tax_invoice", Name = "税票", TargetTypes = { "department", "employee", "salesperson" } },
        new() { Code = "vouch_modify", Name = "单据修改", TargetTypes = { "department", "employee", "salesperson" }, DenyByDefault = true },
        new() { Code = "vouch_log", Name = "单据修改日志", TargetTypes = { "department" }, DenyByDefault = true }
    };

    /// <summary>无规则默认拒绝的模块集合（Q7A 决策白名单，从注册表派生）</summary>
    public static HashSet<string> DenyByDefaultCodes =>
        Modules.Where(m => m.DenyByDefault).Select(m => m.Code).ToHashSet(StringComparer.Ordinal);
}
