-- ============================================================
-- Erp 模块 Data（合并整理，可重复执行）
-- ============================================================
-- ============================================================
-- 003_Erp_Data.sql（合并生成，勿手改）
-- 来源: 006_ReportPermissions.sql（报表权限）+ 060_ErpDelDispatch.sql（发货单保护）
-- ============================================================
-- ============================================================
-- 006_ReportPermissions.sql（合并自 024 + 026 + 027 + 032 + 042 最终结果）
-- 报表模块权限 + ERP 辅助菜单（不含单据修改和设置子模块）
-- 说明：本文件创建最终形态的报表权限结构：
--   - erp 顶级菜单（ERP辅助）
--   - erp-report 子菜单（报表管理）及其所有按钮
--   合并来源：024_ReportPermissions + 026_ReportAdditionalPermissions
--          + 027_ReportDesignerPermission + 032（菜单结构调整）
--          + 042（模块层次重组：report → erp-report）
-- ============================================================

-- ============================================================
-- 1. 创建 erp 顶级菜单（ERP辅助，不存在则创建）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- ============================================================
-- 2. 创建 erp-report 子菜单（报表管理，挂载到 erp 下）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表管理', 'erp-report', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), '/main/reports', 'TrendCharts', 10, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report' AND is_deleted = FALSE);

-- ============================================================
-- 3. 报表按钮权限（挂载到 erp-report 下）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表查看', 'erp-report:view', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:view' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表创建', 'erp-report:create', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:create' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表编辑', 'erp-report:edit', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:edit' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表删除', 'erp-report:delete', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:delete' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表导出', 'erp-report:export', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:export' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表权限', 'erp-report:permission', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:permission' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表设计', 'erp-report:designer', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), 7, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:designer' AND is_deleted = FALSE);

-- ============================================================
-- 4. 将所有报表权限授予超级管理员角色
-- ============================================================
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code LIKE 'erp-report:%'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );-- ============================================================
-- 060_ErpDelDispatch.sql
-- ERP 发货单删除保护开关（erp-deldispatch 子模块）
-- 说明：控制 U8 数据库中 dflTri_Dispatchlist_ToHistory_Delete 触发器
--       RAISERROR 行的注释状态，从而启用/禁用发货单删除功能。
--   - erp-deldispatch 子菜单（发货单删除保护，挂载到 erp 下）
--   - erp-deldispatch:toggle 按钮权限
-- ============================================================

-- 确保 erp 顶级菜单已存在（006/007 已创建，此处幂等）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- ============================================================
-- 1. 发货单删除保护子菜单（erp-deldispatch）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货单删除保护', 'erp-deldispatch', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), '/main/erp-deldispatch', 'Lock', 40, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-deldispatch' AND is_deleted = FALSE);

-- ============================================================
-- 2. 按钮权限（挂载到 erp-deldispatch 下）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '删除保护切换', 'erp-deldispatch:toggle', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-deldispatch' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-deldispatch:toggle' AND is_deleted = FALSE);

-- ============================================================
-- 3. 将以上权限授予超级管理员角色
-- ============================================================
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN ('erp-deldispatch', 'erp-deldispatch:toggle')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );
