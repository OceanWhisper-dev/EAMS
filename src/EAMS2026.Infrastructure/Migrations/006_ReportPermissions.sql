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
INSERT INTO permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- ============================================================
-- 2. 创建 erp-report 子菜单（报表管理，挂载到 erp 下）
-- ============================================================
INSERT INTO permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表管理', 'erp-report', 'menu', (SELECT id FROM permissions WHERE code = 'erp' LIMIT 1), '/main/reports', 'TrendCharts', 10, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report' AND is_deleted = FALSE);

-- ============================================================
-- 3. 报表按钮权限（挂载到 erp-report 下）
-- ============================================================
INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表查看', 'erp-report:view', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:view' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表创建', 'erp-report:create', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:create' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表编辑', 'erp-report:edit', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:edit' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表删除', 'erp-report:delete', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:delete' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表导出', 'erp-report:export', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:export' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表权限', 'erp-report:permission', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:permission' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表设计', 'erp-report:designer', 'button', (SELECT id FROM permissions WHERE code = 'erp-report' LIMIT 1), 7, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-report:designer' AND is_deleted = FALSE);

-- ============================================================
-- 4. 将所有报表权限授予超级管理员角色
-- ============================================================
INSERT INTO role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM permissions p
WHERE p.code LIKE 'erp-report:%'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );