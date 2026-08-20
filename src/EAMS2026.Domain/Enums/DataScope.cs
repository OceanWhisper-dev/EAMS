namespace EAMS2026.Domain.Enums;

/// <summary>
/// 数据权限范围（按模块配置，角色×模块一条规则）
/// </summary>
public enum DataScope
{
    /// <summary>全部数据</summary>
    ALL,

    /// <summary>本部门数据（用户所属部门）</summary>
    DEPARTMENT,

    /// <summary>本部门及以下（含子部门）</summary>
    DEPT_AND_CHILDREN,

    /// <summary>仅本人数据</summary>
    SELF,

    /// <summary>自定义目标清单（配合 TargetType/TargetIds 使用）</summary>
    CUSTOM,

    /// <summary>拒绝访问（无规则默认白名单模块：vouch_modify/vouch_log 等）</summary>
    DENY
}
