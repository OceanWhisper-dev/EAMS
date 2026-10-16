-- ============================================================
-- 发货签回模块数据：菜单/权限（erp_dispatch + 子权限）
-- 来源: WinFormsErpDispatchSignback Web 化迁移（方案 A）
-- 设计: 侧边栏仅 2 个入口，避免菜单与页面内 Tab 重复——
--   · erp_dispatch           = 叶子菜单（path=/erp/dispatch-signback），点击进入页面，内部 5 Tab 切换
--   · erp_dispatch:operator  = 独立并列菜单（送货人字典维护页）
--   · assign/signback/query/over/report = button（无 path，仅作页面内 Tab 显隐权限码，不出现菜单树）
-- ============================================================

-- 确保 erp 顶级菜单存在（幂等，已有则跳过）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- 发货签回菜单（erp_dispatch，挂 erp 下；叶子菜单，点击进入 /erp/dispatch-signback 页面）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货签回', 'erp_dispatch', 'menu',
       (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1),
       '/erp/dispatch-signback', 'Van', 40, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch' AND is_deleted = FALSE);

-- 派工（页面内 Tab 权限码，button 不出现在菜单树）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '派工', 'erp_dispatch:assign', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_dispatch' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:assign' AND is_deleted = FALSE);

-- 签回（页面内 Tab 权限码）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '签回', 'erp_dispatch:signback', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_dispatch' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:signback' AND is_deleted = FALSE);

-- 查询（页面内 Tab 权限码）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '查询', 'erp_dispatch:query', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_dispatch' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:query' AND is_deleted = FALSE);

-- 发货结束（页面内 Tab 权限码）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货结束', 'erp_dispatch:over', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_dispatch' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:over' AND is_deleted = FALSE);

-- 报表（页面内 Tab 权限码；报表本体在报表管理中配置）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货签回报表', 'erp_dispatch:report', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_dispatch' LIMIT 1), 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:report' AND is_deleted = FALSE);

-- 送货人字典维护（独立并列菜单，挂 erp 下，path=/erp/dispatch-operator）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '送货人字典', 'erp_dispatch:operator', 'menu',
       (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), '/erp/dispatch-operator', 'Avatar', 41, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_dispatch:operator' AND is_deleted = FALSE);

-- ============================================================
-- 兼容修复（针对已部署的旧版数据：5 功能曾为 menu 带 path；operator 曾挂 erp_dispatch 下）
-- ============================================================

-- 1) 5 个功能权限：menu（带 path）→ button（清 path/icon），仅作页面内 Tab 权限码
UPDATE sys_permissions SET type = 'button', path = NULL, icon = NULL, updated_at = NOW()
WHERE code IN ('erp_dispatch:assign', 'erp_dispatch:signback', 'erp_dispatch:query',
               'erp_dispatch:over', 'erp_dispatch:report')
  AND is_deleted = FALSE AND type = 'menu';

-- 2) erp_dispatch：补 path=/erp/dispatch-signback（旧版可能为 NULL 或误置）
UPDATE sys_permissions SET path = '/erp/dispatch-signback', updated_at = NOW()
WHERE code = 'erp_dispatch' AND is_deleted = FALSE
  AND (path IS NULL OR path <> '/erp/dispatch-signback');

-- 3) operator：parent 改挂 erp 并列（旧版挂 erp_dispatch 下会使 erp_dispatch 变成容器而不可点击）
UPDATE sys_permissions
   SET parent_id = (SELECT id FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE LIMIT 1),
       sort_order = 41,
       updated_at = NOW()
WHERE code = 'erp_dispatch:operator' AND is_deleted = FALSE
  AND parent_id <> (SELECT id FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE LIMIT 1);
