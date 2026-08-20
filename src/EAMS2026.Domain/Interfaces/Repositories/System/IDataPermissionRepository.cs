using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;

namespace EAMS2026.Domain.Interfaces.Repositories.System;

public interface IDataPermissionRepository
{
    Task<DataPermissionRule?> GetByRoleAndModuleAsync(long roleId, string module);

    /// <summary>按角色+模块获取全部适用规则（含全局规则与指定部门规则，部门差异化并集用）</summary>
    Task<IEnumerable<DataPermissionRule>> GetByRoleModuleAndDeptAsync(long roleId, string module, long? userDepartmentId);

    Task<IEnumerable<DataPermissionRule>> GetByModuleAsync(string module);
    Task<IEnumerable<DataPermissionRule>> GetAllAsync();
    Task<bool> SaveAsync(DataPermissionRule rule);
    /// <summary>按规则行 id 删除（P2-DP：精确删单行，不再连带 role+module 全部规则）</summary>
    Task<bool> DeleteAsync(long id);
}