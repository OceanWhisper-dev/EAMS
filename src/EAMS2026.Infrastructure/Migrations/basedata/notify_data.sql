-- ============================================================
-- 通知/告警框架基础数据（P2：来电聚合页菜单）
-- 设计: docs/01-developer/16-notify-framework-design.md
-- 页面: /phone/call（componentMap 已注册，登录即可访问，无权限码）
-- 来源: Windows 客户端来电弹窗点击直达，也可从菜单进入手动查询
-- ============================================================

-- 顶级菜单：来电信息（幂等：按 code 判重）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '来电信息', 'notify-phone-call', 'menu', NULL, '/phone/call', 'Phone', 9, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'notify-phone-call' AND is_deleted = FALSE);

-- ============================================================
-- P5 通知路由配置管理页（可视化维护 notify_route_extension / notify_route_event）
-- 【通知模块独立分割标志】菜单/权限码均以 notify: 前缀独立成组，随模块整体迁移
-- 页面: /notify/routes（componentMap 已注册，需 notify:route:view 权限）
-- ============================================================

-- 1. 管理页菜单（叶子菜单，登录后经菜单进入）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '通知路由配置', 'notify:route:view', 'menu', NULL, '/notify/routes', 'Bell', 10, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'notify:route:view' AND is_deleted = FALSE);

-- 1.1 通知列表菜单（登录即可见；数据内容由数据权限模块 "notify" 逐用户过滤）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '通知列表', 'notify-events', 'menu', NULL, '/notify/events', 'List', 11, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'notify-events' AND is_deleted = FALSE);

-- 1.2 菜单升级：通知列表 → 统一消息中心（旧部署菜单行原地升级；EventLog 旧路径经 HIDDEN_ROUTE_PATHS 兼容）
UPDATE sys_permissions
SET name = '消息中心', path = '/message-center', icon = 'ChatDotRound', updated_at = NOW(), updated_by = 1
WHERE code = 'notify-events' AND is_deleted = FALSE;

-- 2. 管理按钮权限（写操作：新增/修改/删除/启停；无 path，不出现在菜单树）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '通知路由维护', 'notify:route:manage', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'notify:route:view' LIMIT 1),
       1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'notify:route:manage' AND is_deleted = FALSE);

-- 3. 授予超级管理员角色
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN ('notify:route:view', 'notify:route:manage', 'notify-events')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- ============================================================
-- 4. 菜单层级重构（2026-10-24）：消息中心容器 + 三个子菜单
--    消息中心
--    ├─ 消息中心（/message-center）
--    ├─ 来电信息（/phone/call）
--    └─ 通知路由配置（/notify/routes）
-- ============================================================

-- 容器节点（无 path，侧边栏仅展开不导航）
INSERT INTO sys_permissions (name, code, type, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '消息中心', 'notify-center', 'menu', NULL, 'ChatDotRound', 9, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'notify-center' AND is_deleted = FALSE);

-- 三个子菜单挂到容器下（幂等：重复执行保持同一父级）
UPDATE sys_permissions
SET parent_id = (SELECT id FROM sys_permissions WHERE code = 'notify-center' AND is_deleted = FALSE),
    sort_order = CASE code
        WHEN 'notify-events' THEN 1
        WHEN 'notify-phone-call' THEN 2
        WHEN 'notify:route:view' THEN 3
        ELSE sort_order END,
    updated_at = NOW()
WHERE code IN ('notify-events', 'notify-phone-call', 'notify:route:view')
  AND is_deleted = FALSE;

-- 容器授予超管角色
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code = 'notify-center'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );
