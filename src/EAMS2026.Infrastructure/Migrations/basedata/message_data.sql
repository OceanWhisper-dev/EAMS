-- ============================================================
-- 消息模块基础数据
-- 页面入口：顶栏下拉（收件箱/已发送/写消息），路由经 HIDDEN_ROUTE_PATHS 静态注册，
-- 路由守卫校验 PERM.message；历史缺陷：sys_permissions 无 message 权限行且
-- /message/* 无菜单行，导致路由未安装、下拉跳转空白页。
-- ============================================================

-- 模块级权限码（页面可见/后端 Authorize 共用；无 path，不出现在菜单树）
INSERT INTO sys_permissions (name, code, type, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '消息', 'message', 'button', 12, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'message' AND is_deleted = FALSE);

-- 授予超级管理员角色（普通角色按需在"角色管理"授权 message）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code = 'message'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );
