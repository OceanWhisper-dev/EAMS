-- ============================================================
-- 007_ErpVouchModify.sql（合并自 030 + 031 + 032 + 033 + 042 最终结果）
-- ERP 单据修改模块 DDL + 权限（含 erp-settings 子模块）
-- 说明：本文件为合并后的最终形态：
--   - 建表直接用 erp_vouch_modify_logs（跳过重命名步骤）
--   - 权限编码用最终格式 erp-vouchmodify:* / erp-settings:*
-- 合并来源：030_ErpVouchModify + 031_ErpVouchModifyPermissions
--          + 032_ErpPermissionAdjustment + 033_RenameVouchModifyLogs
--          + 042_RestructurePermissions
-- ============================================================

-- ============================================================
-- 一、表结构
-- ============================================================

-- 修改日志表
CREATE TABLE IF NOT EXISTS erp_vouch_modify_logs (
    id              BIGSERIAL       PRIMARY KEY,
    vouch_type      VARCHAR(20)     NOT NULL CHECK (vouch_type IN ('order', 'dispatch')),
    vouch_id        BIGINT          NOT NULL,
    vouch_code      VARCHAR(100)    NOT NULL,
    field_name      VARCHAR(50)     NOT NULL,
    old_value       TEXT,
    new_value       TEXT,
    operator_id     BIGINT          NOT NULL,
    operator_name   VARCHAR(100)    NOT NULL,
    operate_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    status          VARCHAR(20)     NOT NULL DEFAULT 'SUCCESS' CHECK (status IN ('SUCCESS', 'FAILED')),
    error_msg       TEXT
);

CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_vouch_type ON erp_vouch_modify_logs(vouch_type);
CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_operator_id ON erp_vouch_modify_logs(operator_id);
CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_operate_at ON erp_vouch_modify_logs(operate_at DESC);

COMMENT ON TABLE erp_vouch_modify_logs IS 'ERP单据修改操作日志';
COMMENT ON COLUMN erp_vouch_modify_logs.vouch_id IS '单据ID (soid / dlid)';
COMMENT ON COLUMN erp_vouch_modify_logs.vouch_code IS '单据编号 (cSOCode / cDLCode)';
COMMENT ON COLUMN erp_vouch_modify_logs.field_name IS '修改的字段名';
COMMENT ON COLUMN erp_vouch_modify_logs.status IS '操作状态: SUCCESS=成功, FAILED=失败';

-- ============================================================
-- 二、权限
-- ============================================================

-- 确保 erp 顶级菜单已存在（006 已创建，此处幂等）
INSERT INTO permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- ============================================================
-- 1. 单据修改子菜单（erp-vouchmodify）
-- ============================================================
INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '单据修改', 'erp-vouchmodify', 'menu', (SELECT id FROM permissions WHERE code = 'erp' LIMIT 1), 20, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-vouchmodify' AND is_deleted = FALSE);

-- 单据修改按钮（挂载到 erp-vouchmodify 下）
INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货日期修改', 'erp-vouchmodify:date', 'button', (SELECT id FROM permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-vouchmodify:date' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '订单客户修改', 'erp-vouchmodify:order', 'button', (SELECT id FROM permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-vouchmodify:order' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货单客户修改', 'erp-vouchmodify:dispatch', 'button', (SELECT id FROM permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-vouchmodify:dispatch' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '修改日志', 'erp-vouchmodify:log', 'button', (SELECT id FROM permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-vouchmodify:log' AND is_deleted = FALSE);

-- ============================================================
-- 2. 设置子菜单（erp-settings）
-- ============================================================
INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '设置', 'erp-settings', 'menu', (SELECT id FROM permissions WHERE code = 'erp' LIMIT 1), 30, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-settings' AND is_deleted = FALSE);

-- 设置按钮（挂载到 erp-settings 下）
INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '数据源配置', 'erp-settings:datasource', 'button', (SELECT id FROM permissions WHERE code = 'erp-settings' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-settings:datasource' AND is_deleted = FALSE);

INSERT INTO permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '业务员对照', 'erp-settings:salesperson', 'button', (SELECT id FROM permissions WHERE code = 'erp-settings' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM permissions WHERE code = 'erp-settings:salesperson' AND is_deleted = FALSE);

-- ============================================================
-- 3. 将以上所有新权限授予超级管理员角色
-- ============================================================
INSERT INTO role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM permissions p
WHERE p.code IN (
    'erp-vouchmodify', 'erp-vouchmodify:date', 'erp-vouchmodify:order',
    'erp-vouchmodify:dispatch', 'erp-vouchmodify:log',
    'erp-settings', 'erp-settings:datasource', 'erp-settings:salesperson'
)
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );