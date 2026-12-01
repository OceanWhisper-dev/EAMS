-- ============================================================
-- U8 EAI 数据交换模块数据：菜单/权限（erp_eai + 子权限）
-- 来源: WinForms 工具 EAIExchange_0.3 Web 化迁移（完整迁移：6 Tab 能力）
-- 设计: 复用发货签回模式——
--   · erp_eai           = 叶子菜单（path=/erp/eai-exchange），点击进入页面，内部功能区分区切换
--   · erp_eai:query     = button（查询测试区权限码，无 path）
--   · erp_eai:import    = button（导入测试区权限码；导入直接写 U8 单据，从严授权）
--   · erp_eai:config    = button（查询条件/值替换配置区权限码）
-- ============================================================

-- 确保 erp 顶级菜单存在（幂等，已有则跳过）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- EAI 数据交换叶子菜单（erp_eai，挂 erp 下；点击进入 /erp/eai-exchange 页面）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'EAI数据交换', 'erp_eai', 'menu',
       (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1),
       '/erp/eai-exchange', 'Connection', 50, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_eai' AND is_deleted = FALSE);

-- 查询测试（页面内分区权限码，button 不出现在菜单树）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '查询测试', 'erp_eai:query', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_eai' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_eai:query' AND is_deleted = FALSE);

-- 导入测试（页面内分区权限码；Add/Edit/Delete 直接写 U8 单据，从严授权）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '导入测试', 'erp_eai:import', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_eai' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_eai:import' AND is_deleted = FALSE);

-- 条件/替换配置（页面内分区权限码）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '交换配置', 'erp_eai:config', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_eai' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_eai:config' AND is_deleted = FALSE);
