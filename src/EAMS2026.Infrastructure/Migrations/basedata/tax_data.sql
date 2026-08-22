-- ============================================================
-- Tax 模块 Data（合并整理，可重复执行）
-- ============================================================
-- ============================================================
-- 005_TaxInvoice_Data.sql（合并生成，勿手改）
-- 税票管理模块数据：菜单/权限/字段字典/角色授权 + 本批次跨模块菜单补齐与修正
-- 来源: 005（税票菜单与授权）+ 006（系统/ERP/考勤/OA 菜单补齐）+ 007（菜单修正）+ 008（字段字典/批量开票权限）
-- 说明: 全部幂等（WHERE NOT EXISTS / ON CONFLICT DO NOTHING / UPDATE），重复执行安全
-- ============================================================

-- ============================================================
-- 一、系统管理模块菜单（原 006，顶级 system + 子菜单）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '系统管理', 'system', 'menu', NULL, NULL, 'Setting', 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'system' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '部门管理', 'department', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/department', 'OfficeBuilding', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'department' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '员工管理', 'employee', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/employee', 'User', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'employee' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '用户管理', 'user', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/user', 'Avatar', 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'user' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '角色管理', 'role', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/role', 'Key', 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'role' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '权限管理', 'permission', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/permission', 'Lock', 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'permission' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '数据权限配置', 'data-permission', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/data-permission', 'Setting', 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'data-permission' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '字典管理', 'dict', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/dict', 'Notebook', 7, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'dict' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '操作日志', 'operation-log', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/operation-log', 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'operation-log' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '仪表盘配置', 'dashboard-config', 'menu', (SELECT id FROM sys_permissions WHERE code = 'system' LIMIT 1), '/system/dashboard-config', 'Monitor', 9, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'dashboard-config' AND is_deleted = FALSE);

-- ============================================================
-- 二、ERP 菜单 path 修正（原 006，数据库旧值为 /main/*，前端路由为 /erp/*）
-- ============================================================
-- erp-report 改为容器（path=NULL），报表列表拆为子项 erp-report:list
UPDATE sys_permissions SET path = NULL, updated_at = NOW()
WHERE code = 'erp-report' AND is_deleted = FALSE AND path IN ('/main/reports', '/erp/reports');

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '报表列表', 'erp-report:list', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp-report' LIMIT 1), '/erp/reports', 'List', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-report:list' AND is_deleted = FALSE);

UPDATE sys_permissions SET path = '/erp/del-dispatch', updated_at = NOW()
WHERE code = 'erp-deldispatch' AND is_deleted = FALSE AND path = '/main/erp-deldispatch';

-- 单据修改/设置容器补 icon，子项 button → menu（带 path）
UPDATE sys_permissions SET icon = 'Document', updated_at = NOW()
WHERE code = 'erp-vouchmodify' AND is_deleted = FALSE AND (icon IS NULL OR icon = '');

UPDATE sys_permissions SET icon = 'Tools', updated_at = NOW()
WHERE code = 'erp-settings' AND is_deleted = FALSE AND (icon IS NULL OR icon = '');

UPDATE sys_permissions SET type = 'menu', path = '/erp/vouch-date', icon = 'Calendar', updated_at = NOW()
WHERE code = 'erp-vouchmodify:date' AND is_deleted = FALSE AND type = 'button';

UPDATE sys_permissions SET type = 'menu', path = '/erp/vouch-order', icon = 'Tickets', updated_at = NOW()
WHERE code = 'erp-vouchmodify:order' AND is_deleted = FALSE AND type = 'button';

UPDATE sys_permissions SET type = 'menu', path = '/erp/vouch-dispatch', icon = 'Tickets', updated_at = NOW()
WHERE code = 'erp-vouchmodify:dispatch' AND is_deleted = FALSE AND type = 'button';

UPDATE sys_permissions SET type = 'menu', path = '/erp/vouch-log', icon = 'Document', updated_at = NOW()
WHERE code = 'erp-vouchmodify:log' AND is_deleted = FALSE AND type = 'button';

UPDATE sys_permissions SET type = 'menu', path = '/erp/settings/datasources', icon = 'Coin', updated_at = NOW()
WHERE code = 'erp-settings:datasource' AND is_deleted = FALSE AND type = 'button';

UPDATE sys_permissions SET type = 'menu', path = '/erp/settings/salespersons', icon = 'Avatar', updated_at = NOW()
WHERE code = 'erp-settings:salesperson' AND is_deleted = FALSE AND type = 'button';

-- 报表设计（子页面，前端菜单项）
UPDATE sys_permissions SET type = 'menu', path = '/erp/reports/designer', icon = 'Edit', updated_at = NOW()
WHERE code = 'erp-report:designer' AND is_deleted = FALSE AND type = 'button';

-- ============================================================
-- 三、考勤菜单补齐（原 006：设置容器 + 数据导入；废弃的考勤员工页标记删除）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '考勤设置', 'attendance:settings', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), NULL, 'Tools', 20, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:settings' AND is_deleted = FALSE);

-- 将考勤子项挂到"考勤设置"容器下（day-type/scheme-class/plan-time/holiday/fee-calculator/employee-ref-class）
UPDATE sys_permissions SET parent_id = (SELECT id FROM sys_permissions WHERE code = 'attendance:settings' LIMIT 1), updated_at = NOW()
WHERE code IN ('attendance:day-type', 'attendance:scheme-class', 'attendance:plan-time',
               'attendance:holiday', 'attendance:fee-calculator', 'attendance:employee-ref-class')
  AND is_deleted = FALSE;

-- 数据导入菜单（前端路径 /attendance/import）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '数据导入', 'attendance:import-data', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance:settings' LIMIT 1), '/attendance/import', 'User', 7, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:import-data' AND is_deleted = FALSE);

-- 考勤员工页（前端已无此路由，标记删除避免动态菜单出现无效项）
UPDATE sys_permissions SET is_deleted = TRUE, updated_at = NOW()
WHERE code = 'attendance:employee-list' AND is_deleted = FALSE;

-- ============================================================
-- 四、OA 子菜单补齐（原 006：容器 icon + 签呈列表/模板/联系人/默认值）
-- ============================================================
UPDATE sys_permissions SET icon = 'Edit', updated_at = NOW()
WHERE code = 'oa-signform' AND is_deleted = FALSE AND (icon IS NULL OR icon = '');

-- 签呈容器
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '签呈', 'oa-signform:menu', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform' LIMIT 1), NULL, 'Document', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:menu' AND is_deleted = FALSE);

-- 签呈列表
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '签呈列表', 'oa-signform:list', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:menu' LIMIT 1), '/oa/sign-forms', 'List', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:list' AND is_deleted = FALSE);

-- 模板容器 + 子项
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '模板', 'oa-signform:templates', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:menu' LIMIT 1), NULL, 'Setting', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:templates' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '显示模板', 'oa-signform:template-list', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:templates' LIMIT 1), '/oa/sign-templates', 'Setting', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:template-list' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '打印模板', 'oa-signform:print-templates', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:templates' LIMIT 1), '/oa/print-templates', 'Printer', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:print-templates' AND is_deleted = FALSE);

-- 联系人管理 / 默认值设置（挂签呈容器下）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '联系人管理', 'oa-signform:contacts', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:menu' LIMIT 1), '/oa/sign-contacts', 'Avatar', 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:contacts' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '默认值设置', 'oa-signform:settings', 'menu', (SELECT id FROM sys_permissions WHERE code = 'oa-signform:menu' LIMIT 1), '/oa/sign-settings', 'Setting', 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:settings' AND is_deleted = FALSE);

-- ============================================================
-- 五、税票管理菜单（原 005：erp_tax 容器 + 子菜单，挂载到 erp 父菜单下）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '税票管理', 'erp_tax', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), NULL, 'Tickets', 41, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发票导入', 'erp_tax:import', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp_tax' LIMIT 1), '/erp/tax-import', 'Upload', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:import' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发票查询', 'erp_tax:query', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp_tax' LIMIT 1), '/erp/tax-query', 'Search', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:query' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '核销处理', 'erp_tax:verify', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp_tax' LIMIT 1), '/erp/tax-verify', 'CircleCheck', 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:verify' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '未开票发货单', 'erp_tax:dispatch', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp_tax' LIMIT 1), '/erp/tax-dispatch', 'Tickets', 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:dispatch' AND is_deleted = FALSE);

-- ============================================================
-- 六、菜单数据修正（原 007：税票子菜单 button→menu 补 path/icon、考勤图标、ERP 设置路径）
-- ============================================================
UPDATE sys_permissions SET icon = 'Tickets', updated_at = NOW()
WHERE code = 'erp_tax' AND is_deleted = FALSE AND (icon IS NULL OR icon = '');

-- 发票导入：button → menu + path/icon
UPDATE sys_permissions SET type = 'menu', path = '/erp/tax-import', icon = 'Upload', updated_at = NOW()
WHERE code = 'erp_tax:import' AND is_deleted = FALSE AND type = 'button';

-- 发票查询
UPDATE sys_permissions SET type = 'menu', path = '/erp/tax-query', icon = 'Search', updated_at = NOW()
WHERE code = 'erp_tax:query' AND is_deleted = FALSE AND type = 'button';

-- 核销处理
UPDATE sys_permissions SET type = 'menu', path = '/erp/tax-verify', icon = 'CircleCheck', updated_at = NOW()
WHERE code = 'erp_tax:verify' AND is_deleted = FALSE AND type = 'button';

-- 未开票发货单
UPDATE sys_permissions SET type = 'menu', path = '/erp/tax-dispatch', icon = 'Tickets', updated_at = NOW()
WHERE code = 'erp_tax:dispatch' AND is_deleted = FALSE AND type = 'button';

-- 考勤管理顶级菜单补图标（原为空 → Calendar）
UPDATE sys_permissions SET icon = 'Calendar', updated_at = NOW()
WHERE code = 'attendance' AND is_deleted = FALSE AND (icon IS NULL OR icon = '');

-- ERP 设置子菜单补 path/icon（原缺失，叶子菜单无 path 不渲染）
UPDATE sys_permissions SET path = '/erp/settings/datasources', icon = 'Coin', updated_at = NOW()
WHERE code = 'erp-settings:datasource' AND is_deleted = FALSE AND (path IS NULL OR path = '');

UPDATE sys_permissions SET path = '/erp/settings/salespersons', icon = 'Avatar', updated_at = NOW()
WHERE code = 'erp-settings:salesperson' AND is_deleted = FALSE AND (path IS NULL OR path = '');

-- ============================================================
-- 七、字段字典初始化（原 008，基于 U8 SP dflproc_taxGenerateTaxInvoiceData 输出列）
-- result_set=1 发票明细 / result_set=2 发票基本信息
-- ============================================================
INSERT INTO erp_tax_field_dict (result_set, field_name, label) VALUES
-- 结果集1：发票明细
(1, 'orderid', '发票流水号'),
(1, 'cinvname', '存货名称'),
(1, 'goodsTaxCode', '税收分类编码'),
(1, 'cinvstd', '规格型号'),
(1, 'cComUnitName', '单位'),
(1, 'quantity', '数量'),
(1, 'sum_inv', '金额'),
(1, 'itaxrate', '税率'),
(1, 'invZK', '折扣额'),
-- 结果集2：发票基本信息
(2, '发票流水号', '发票流水号'),
(2, '发票类型', '发票类型'),
(2, '是否含税', '是否含税'),
(2, 'customerName', '购买方名称'),
(2, 'taxpayerID', '购买方纳税人识别号'),
(2, 'address', '购买方地址'),
(2, 'phone', '购买方电话'),
(2, 'bankName', '购买方开户银行'),
(2, 'bankAccountNumber', '购买方银行账号'),
(2, 'memo_fhd', '备注(发货单号)'),
(2, 'email', '购买方邮箱')
ON CONFLICT (result_set, field_name) DO NOTHING;

-- ============================================================
-- 八、批量开票权限（原 008：erp_tax:batch-invoice，挂到 未开票发货单 菜单下）
-- 子权限：生成 / 导出 / 模板管理 / 基础数据
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票', 'erp_tax:batch-invoice', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:dispatch' LIMIT 1),
       NULL, 'Ticket', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-生成', 'erp_tax:batch-invoice:generate', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'DocumentAdd', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:generate' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-导出', 'erp_tax:batch-invoice:export', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'Download', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:export' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-模板', 'erp_tax:batch-invoice:template', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'Grid', 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:template' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-基础数据', 'erp_tax:batch-invoice:base-data', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'Files', 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:base-data' AND is_deleted = FALSE);

-- 清空基础数据（仅税票管理员 role 11 + 超管 role 1）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '批量开票-清空基础数据', 'erp_tax:batch-invoice:base-data:clear', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'erp_tax:batch-invoice' LIMIT 1),
       NULL, 'Delete', 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp_tax:batch-invoice:base-data:clear' AND is_deleted = FALSE);

-- 清空基础数据权限授权：超管(1) + 税票管理员(11)（仅这两个角色可执行清空）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT r.role_id, p.id
FROM (SELECT 1 AS role_id UNION ALL SELECT 11) r
JOIN sys_permissions p ON p.code = 'erp_tax:batch-invoice:base-data:clear' AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = r.role_id AND rp.permission_id = p.id
);

-- ============================================================
-- 九、超级管理员授权（role_id=1，幂等）
-- ============================================================
-- 税票菜单（原 005）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN ('erp_tax', 'erp_tax:import', 'erp_tax:query', 'erp_tax:verify', 'erp_tax:dispatch')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- 批量开票（原 008）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN ('erp_tax:batch-invoice',
                 'erp_tax:batch-invoice:generate',
                 'erp_tax:batch-invoice:export',
                 'erp_tax:batch-invoice:template',
                 'erp_tax:batch-invoice:base-data')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- 跨模块菜单（原 006：系统管理 / ERP 单据修改 / ERP 设置 / 考勤 / OA 签呈）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN (
    'system', 'department', 'employee', 'user', 'role', 'permission',
    'data-permission', 'dict', 'operation-log', 'dashboard-config',
    'erp-vouchmodify:date', 'erp-vouchmodify:order', 'erp-vouchmodify:dispatch', 'erp-vouchmodify:log',
    'erp-settings:datasource', 'erp-settings:salesperson', 'erp-report:designer',
    'attendance:settings', 'attendance:import-data',
    'oa-signform:menu', 'oa-signform:list', 'oa-signform:templates',
    'oa-signform:template-list', 'oa-signform:print-templates',
    'oa-signform:contacts', 'oa-signform:settings'
)
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );
