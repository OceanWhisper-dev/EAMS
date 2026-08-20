using Dapper;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.System;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.System;

public class DataPermissionRepository : IDataPermissionRepository
{
    private readonly DbConnectionFactory _connectionFactory;

    public DataPermissionRepository(DbConnectionFactory connectionFactory)
    {
        _connectionFactory = connectionFactory;
    }

    public async Task<DataPermissionRule?> GetByRoleAndModuleAsync(long roleId, string module)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT id, role_id AS RoleId, module, department_id AS DepartmentId, data_scope AS DataScope,
                           target_type AS TargetType, target_ids AS TargetIds,
                           is_deleted AS IsDeleted, created_at AS CreatedAt, created_by AS CreatedBy,
                           updated_at AS UpdatedAt, updated_by AS UpdatedBy
                    FROM sys_data_permission_rules
                    WHERE role_id = @RoleId AND module = @Module AND is_deleted = FALSE
                    ORDER BY department_id NULLS LAST";
        return await conn.QueryFirstOrDefaultAsync<DataPermissionRule>(sql, new { RoleId = roleId, Module = module });
    }

    /// <summary>按角色+模块获取全部适用规则（含全局规则与指定部门规则，用于部门差异化并集）</summary>
    public async Task<IEnumerable<DataPermissionRule>> GetByRoleModuleAndDeptAsync(long roleId, string module, long? userDepartmentId)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT id, role_id AS RoleId, module, department_id AS DepartmentId, data_scope AS DataScope,
                           target_type AS TargetType, target_ids AS TargetIds,
                           is_deleted AS IsDeleted, created_at AS CreatedAt, created_by AS CreatedBy,
                           updated_at AS UpdatedAt, updated_by AS UpdatedBy
                    FROM sys_data_permission_rules
                    WHERE role_id = @RoleId AND module = @Module AND is_deleted = FALSE
                      AND (department_id IS NULL OR department_id = @UserDepartmentId)
                    ORDER BY department_id NULLS LAST";
        return await conn.QueryAsync<DataPermissionRule>(sql,
            new { RoleId = roleId, Module = module, UserDepartmentId = userDepartmentId });
    }

    public async Task<IEnumerable<DataPermissionRule>> GetByModuleAsync(string module)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT dpr.id, dpr.role_id AS RoleId, dpr.module, dpr.department_id AS DepartmentId, dpr.data_scope AS DataScope,
                           dpr.target_type AS TargetType, dpr.target_ids AS TargetIds,
                           dpr.is_deleted AS IsDeleted, dpr.created_at AS CreatedAt, dpr.created_by AS CreatedBy,
                           dpr.updated_at AS UpdatedAt, dpr.updated_by AS UpdatedBy,
                           r.name AS RoleName
                    FROM sys_data_permission_rules dpr
                    LEFT JOIN sys_roles r ON dpr.role_id = r.id AND r.is_deleted = FALSE
                    WHERE dpr.module = @Module AND dpr.is_deleted = FALSE
                    ORDER BY r.name, dpr.department_id NULLS LAST";
        return await conn.QueryAsync<DataPermissionRule>(sql, new { Module = module });
    }

    public async Task<IEnumerable<DataPermissionRule>> GetAllAsync()
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT dpr.id, dpr.role_id AS RoleId, dpr.module, dpr.department_id AS DepartmentId, dpr.data_scope AS DataScope,
                           dpr.target_type AS TargetType, dpr.target_ids AS TargetIds,
                           dpr.is_deleted AS IsDeleted, dpr.created_at AS CreatedAt, dpr.created_by AS CreatedBy,
                           dpr.updated_at AS UpdatedAt, dpr.updated_by AS UpdatedBy,
                           r.name AS RoleName
                    FROM sys_data_permission_rules dpr
                    LEFT JOIN sys_roles r ON dpr.role_id = r.id AND r.is_deleted = FALSE
                    WHERE dpr.is_deleted = FALSE
                    ORDER BY dpr.module, r.name, dpr.department_id NULLS LAST";
        return await conn.QueryAsync<DataPermissionRule>(sql);
    }

    public async Task<bool> SaveAsync(DataPermissionRule rule)
    {
        using var conn = _connectionFactory.CreateConnection();
        // P2-DP 修复：ON CONFLICT 目标匹配三键唯一索引 (role_id, module, COALESCE(department_id,0))——
        // 原 (role_id, module) 两列不匹配任何唯一约束，实测报 "no unique constraint matching"（保存全失败）。
        // 现全局规则（dept NULL→0）与部门规则（dept N）可共存，同 dept 再存走 UPDATE。
        var sql = @"INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, target_type, target_ids, is_deleted, created_at, created_by, updated_at, updated_by)
                    VALUES (@RoleId, @Module, @DepartmentId, @DataScope, @TargetType, @TargetIds, FALSE, NOW(), @CreatedBy, NOW(), @UpdatedBy)
                    ON CONFLICT (role_id, module, (COALESCE(department_id, 0))) WHERE is_deleted = FALSE
                    DO UPDATE SET data_scope = @DataScope, department_id = @DepartmentId,
                                  target_type = @TargetType, target_ids = @TargetIds,
                                  updated_at = NOW(), updated_by = @UpdatedBy";
        return await conn.ExecuteAsync(sql, rule) > 0;
    }

    /// <summary>P2-DP 修复：按规则行 id 精确删除（不再按 roleId+module 连带删除全局/部门全部规则）</summary>
    public async Task<bool> DeleteAsync(long id)
    {
        using var conn = _connectionFactory.CreateConnection();
        var sql = @"UPDATE sys_data_permission_rules
                    SET is_deleted = TRUE, updated_at = NOW()
                    WHERE id = @Id AND is_deleted = FALSE";
        return await conn.ExecuteAsync(sql, new { Id = id }) > 0;
    }
}