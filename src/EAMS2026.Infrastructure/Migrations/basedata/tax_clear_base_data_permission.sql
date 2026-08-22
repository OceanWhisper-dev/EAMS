-- ============================================================
-- 清空基础数据 权限点注册 + 授权（生产库执行一次）
-- 说明：Policy 'erp_tax:batch-invoice:base-data:clear' 已加入
--       ModulePermissionCodes（代码静态注册），数据库只需注册权限点
--       并授权给 超管(1) + 税票管理员(11)。执行后重启 API 生效。
-- ============================================================

-- 1) 注册权限点（幂等：已存在则跳过）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-清空基础数据', 'erp_tax:batch-invoice:base-data:clear', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'Delete', 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:base-data:clear' AND is_deleted = FALSE);

-- 2) 授权：超管(1) + 税票管理员(11)（仅这两个角色可执行清空，幂等）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT r.role_id, p.id
FROM (SELECT 1 AS role_id UNION ALL SELECT 11) r
JOIN sys_permissions p ON p.code = 'erp_tax:batch-invoice:base-data:clear' AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = r.role_id AND rp.permission_id = p.id
);

-- 3) 验证
SELECT p.code, p.name, array_agg(r.code ORDER BY r.code) AS granted_roles
FROM sys_permissions p
LEFT JOIN sys_role_permissions rp ON rp.permission_id = p.id
LEFT JOIN sys_roles r ON r.id = rp.role_id
WHERE p.code = 'erp_tax:batch-invoice:base-data:clear' AND p.is_deleted = FALSE
GROUP BY p.code, p.name;
