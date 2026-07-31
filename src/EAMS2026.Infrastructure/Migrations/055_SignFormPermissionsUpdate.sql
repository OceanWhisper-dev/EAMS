-- ============================================
-- 055_SignFormPermissionsUpdate.sql
-- 签呈权限更新：增加查看/删除权限，调整create范围
-- ============================================

-- 1. 增加「查看签呈」权限
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '查看签呈', 'oa-signform:view', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:view' AND is_deleted = FALSE);

-- 2. 增加「删除签呈」权限
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '删除签呈', 'oa-signform:delete', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:delete' AND is_deleted = FALSE);

-- 3. 更新「新建签呈」权限说明（覆盖新建+编辑）
UPDATE sys_permissions
SET name = '新建签呈（含编辑）', updated_at = NOW()
WHERE code = 'oa-signform:create' AND is_deleted = FALSE;

-- 4. 调整排序：view(1) create(2) approve(3) delete(4) template(5)
UPDATE sys_permissions SET sort_order = 2, updated_at = NOW() WHERE code = 'oa-signform:create' AND is_deleted = FALSE;
UPDATE sys_permissions SET sort_order = 3, updated_at = NOW() WHERE code = 'oa-signform:approve' AND is_deleted = FALSE;
UPDATE sys_permissions SET sort_order = 5, updated_at = NOW() WHERE code = 'oa-signform:template' AND is_deleted = FALSE;

-- 5. 将新权限授予超级管理员角色（角色ID=1）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN ('oa-signform:view', 'oa-signform:delete')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );
