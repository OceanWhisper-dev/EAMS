-- ============================================================
-- System 模块 Data（合并整理，可重复执行）
-- 来源: 001_System_Data + 021 角色部门种子 + 011 角色收敛 + 010/013 数据权限种子
--       + 017/019 vouch 权限 + 020 system-config + 014/015 菜单 + 009 菜单可见性
--       + 006 政采菜单 + 016/018 清理 + Seed_TestPermissions
-- ============================================================
-- ============================================================
-- 001_System_Data.sql（合并生成，勿手改）
-- 来源: 054_SysConfigTables.sql（系统配置表+签呈默认值种子）
-- ============================================================
-- ============================================
-- 054_SysConfigTables.sql
-- 系统配置表 — 键值对存储系统级设置
-- ============================================

CREATE TABLE IF NOT EXISTS sys_config (
    id          BIGSERIAL       PRIMARY KEY,
    config_key  VARCHAR(100)    NOT NULL UNIQUE,
    config_value TEXT           NOT NULL DEFAULT '',
    description VARCHAR(500)    NOT NULL DEFAULT '',
    updated_by  BIGINT,
    updated_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  sys_config              IS '系统配置表';
COMMENT ON COLUMN sys_config.config_key   IS '配置键';
COMMENT ON COLUMN sys_config.config_value IS '配置值';
COMMENT ON COLUMN sys_config.description  IS '配置说明';

-- ============================================
-- 签呈默认值配置种子数据
-- ============================================
INSERT INTO sys_config (config_key, config_value, description) VALUES
    ('sign_default_address', '济南市历城区', '签呈默认地址（Add字段）'),
    ('sign_default_fax', '0531-88639863', '签呈默认传真（Fax字段）'),
    ('sign_default_tel', '0531-88639870', '签呈默认电话（Tel字段）')
ON CONFLICT (config_key) DO NOTHING;


-- [021] 角色/部门基础种子（M5）
-- ============================================================
-- 021. 角色/部门基础种子（M5 修复）
-- 背景：009~019 迁移大量按 code/id 引用 employee(3)/DepartmentManager(5)/
--       taxInvoiceManager(11)/CommercialManager(15) 等角色与商务部(5)/业务部(6)
--       部门，但 001 仅种子 super_admin + 总公司，其余角色/部门在本迁移集内
--       从未创建 → 全新库上 009~019 全部静默空转（数据权限规则、菜单授权、
--       角色收敛均不生效）。
-- 本脚本按开发库实际数据补齐角色/部门种子（id 与开发库一致，避免硬编码引用错位）。
-- 幂等说明：
--   * 按 id 判断存在性（部门 code 在开发库含 U+00A0 不间断空格，按 code 匹配不可靠）
--   * 序列名通过 pg_get_serial_sequence 动态解析（开发库为旧名 roles_id_seq）
-- ============================================================

-- 1. 角色种子（id 与开发库一致；super_admin 已由 001 创建，此处幂等跳过）
INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 3,  '员工',             'employee',           '普通员工（业务员/办公人员）',       1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 3);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 4,  '考勤管理员',       'attendance_manager', '考勤管理（导入/排班/报表）',       1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 4);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 5,  '部门主管',         'DepartmentManager',  '部门主管（查看本部门数据）',       1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 5);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 11, '税票管理员',       'taxInvoiceManager',  '税票管理员（财务）',               1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 11);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 15, '商务管理员',       'CommercialManager',  '商务管理员（商务部主管）',         1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 15);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 17, '政采',             'GovPurchase',        '政府采购',                         1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 17);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 18, 'ERP单据修改操作员', 'ErpSaleBillModifier', 'ERP 单据修改操作员',             1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 18);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 19, '签呈操作员',       'SignFormOperator',   '签呈操作员',                       1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 19);

INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
SELECT 20, '报表管理员',       'ReportManager',      '报表管理员',                       1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 20);

-- 2. 部门种子（id 与开发库一致；总公司已由 001 创建）
INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 2, '财务部', 'Financial Department', 1, 10, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 2);

INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 3, '储运部', 'Logistics Department', 1, 20, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 3);

INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 4, '技术部', 'Technical Department', 1, 30, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 4);

INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 5, '商务部', 'Commercial Department', 1, 40, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 5);

INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 6, '业务部', 'Sales Department', 1, 50, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 6);

INSERT INTO sys_departments (id, name, code, parent_id, sort_order, created_by, updated_by)
SELECT 7, '办公室', 'Administration Department', 1, 60, 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 7);

-- 3. 序列同步（显式 ID 不推进 BIGSERIAL；序列名动态解析，兼容开发库旧名 roles_id_seq）
SELECT SETVAL(pg_get_serial_sequence('sys_roles', 'id'),
              (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_roles));
SELECT SETVAL(pg_get_serial_sequence('sys_departments', 'id'),
              (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_departments));

-- 4. 依赖断言：009~019 依赖的角色/部门必须存在，否则报错提醒（防静默空转）
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 3 AND is_deleted = FALSE) THEN
        RAISE EXCEPTION 'M5 断言失败：employee 角色(id=3)缺失，009~019 将静默空转';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM sys_roles WHERE id = 15 AND is_deleted = FALSE) THEN
        RAISE EXCEPTION 'M5 断言失败：CommercialManager 角色(id=15)缺失';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 5 AND is_deleted = FALSE) THEN
        RAISE EXCEPTION 'M5 断言失败：商务部(5) 缺失';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM sys_departments WHERE id = 6 AND is_deleted = FALSE) THEN
        RAISE EXCEPTION 'M5 断言失败：业务部(6) 缺失';
    END IF;
END $$;


-- [011] 角色收敛
-- ============================================================
-- 011. 角色收敛（方案 A）：停用空角色 + 单一职责角色权限并入主干角色
--   test(2)/reportAll(14)            → 空角色，停用
--   erpAccessibility(6)              → erp-vouchmodify 系列权限并入 employee(3)
--   signFormEditer(9)                → oa-signform 编辑权限并入 employee(3)
--   signFormManager(10)              → oa-signform 管理权限并入 DepartmentManager(5)
--   taxInvoiceLookup(12)             → erp_tax/erp_tax:query 并入 employee(3)（009 已含，幂等）
--   govOrderGenerator(13)            → gpo 权限并入 employee(3)
-- 用户角色：目标用户均已持有 employee/DepartmentManager（除 test 角色用户 001 需补 employee）
-- 幂等：可重复执行。
-- ============================================================

-- 1. test 角色用户（001）补 employee 角色（停用 test 后仍有基本角色）
INSERT INTO sys_user_roles (user_id, role_id)
SELECT ur.user_id, (SELECT id FROM sys_roles WHERE code = 'employee' AND is_deleted = FALSE)
FROM sys_user_roles ur
JOIN sys_roles tr ON tr.id = ur.role_id AND tr.code = 'test' AND tr.is_deleted = FALSE
JOIN sys_users u ON u.id = ur.user_id AND u.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_user_roles ur2
    JOIN sys_roles r2 ON r2.id = ur2.role_id AND r2.code = 'employee'
    WHERE ur2.user_id = ur.user_id
);

-- 2. erpAccessibility(6) → employee(3)：erp-vouchmodify 系列权限
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT (SELECT id FROM sys_roles WHERE code = 'employee' AND is_deleted = FALSE), p.id
FROM sys_role_permissions rp
JOIN sys_roles r ON r.id = rp.role_id AND r.code = 'erpAccessibility' AND r.is_deleted = FALSE
JOIN sys_permissions p ON p.id = rp.permission_id AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    JOIN sys_roles r2 ON r2.id = rp2.role_id AND r2.code = 'employee'
    WHERE rp2.permission_id = p.id
);

-- 3. signFormEditer(9) → employee(3)：oa-signform 编辑权限
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT (SELECT id FROM sys_roles WHERE code = 'employee' AND is_deleted = FALSE), p.id
FROM sys_role_permissions rp
JOIN sys_roles r ON r.id = rp.role_id AND r.code = 'signFormEditer' AND r.is_deleted = FALSE
JOIN sys_permissions p ON p.id = rp.permission_id AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    JOIN sys_roles r2 ON r2.id = rp2.role_id AND r2.code = 'employee'
    WHERE rp2.permission_id = p.id
);

-- 4. signFormManager(10) → DepartmentManager(5)：oa-signform 管理权限
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT (SELECT id FROM sys_roles WHERE code = 'DepartmentManager' AND is_deleted = FALSE), p.id
FROM sys_role_permissions rp
JOIN sys_roles r ON r.id = rp.role_id AND r.code = 'signFormManager' AND r.is_deleted = FALSE
JOIN sys_permissions p ON p.id = rp.permission_id AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    JOIN sys_roles r2 ON r2.id = rp2.role_id AND r2.code = 'DepartmentManager'
    WHERE rp2.permission_id = p.id
);

-- 5. taxInvoiceLookup(12) → employee(3)：erp_tax/erp_tax:query（009 已含，幂等无新增）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT (SELECT id FROM sys_roles WHERE code = 'employee' AND is_deleted = FALSE), p.id
FROM sys_role_permissions rp
JOIN sys_roles r ON r.id = rp.role_id AND r.code = 'taxInvoiceLookup' AND r.is_deleted = FALSE
JOIN sys_permissions p ON p.id = rp.permission_id AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    JOIN sys_roles r2 ON r2.id = rp2.role_id AND r2.code = 'employee'
    WHERE rp2.permission_id = p.id
);

-- 6. govOrderGenerator(13) → employee(3)：gpo 权限
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT (SELECT id FROM sys_roles WHERE code = 'employee' AND is_deleted = FALSE), p.id
FROM sys_role_permissions rp
JOIN sys_roles r ON r.id = rp.role_id AND r.code = 'govOrderGenerator' AND r.is_deleted = FALSE
JOIN sys_permissions p ON p.id = rp.permission_id AND p.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    JOIN sys_roles r2 ON r2.id = rp2.role_id AND r2.code = 'employee'
    WHERE rp2.permission_id = p.id
);

-- 7. 停用被收敛/空角色（test/erpAccessibility/signFormEditer/signFormManager/taxInvoiceLookup/govOrderGenerator/reportAll）
UPDATE sys_roles
SET is_deleted = TRUE
WHERE code IN ('test', 'erpAccessibility', 'signFormEditer', 'signFormManager',
               'taxInvoiceLookup', 'govOrderGenerator', 'reportAll')
  AND is_deleted = FALSE;


-- [010] 签呈/税票数据权限种子
-- ============================================================
-- 010. 签呈/税票数据权限种子配置
-- 基于之前沟通的规则（Q1~Q12）按"角色×模块×范围"落库：
--   签呈(signform)：
--     employee(3 员工)          → SELF(3) 业务员/员工仅看自己 Attender 的签呈
--     DepartmentManager(5 主管) → ALL(0)  主管查看所有签呈
--   税票(tax_invoice)：
--     employee(3 员工)          → SELF(3) 业务员仅看自己销售员的已核销税票
--     DepartmentManager(5 主管) → ALL(0)  主管查看所有已核销税票（非 ALL 时强制已核销）
--     taxInvoiceManager(11 税票管理员) → ALL(0) 财务/税票管理员查看全部（含未核销）
-- 说明：data_scope 存枚举数值 ALL=0 DEPARTMENT=1 DEPT_AND_CHILDREN=2 SELF=3 CUSTOM=4。
-- 幂等：可重复执行。
-- ============================================================

-- 签呈：employee → SELF
INSERT INTO sys_data_permission_rules (role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'signform', 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'signform' AND rp.is_deleted = FALSE);

-- 签呈：DepartmentManager → ALL
INSERT INTO sys_data_permission_rules (role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'signform', 0, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'DepartmentManager' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'signform' AND rp.is_deleted = FALSE);

-- 税票：employee → SELF
INSERT INTO sys_data_permission_rules (role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'tax_invoice', 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'tax_invoice' AND rp.is_deleted = FALSE);

-- 税票：DepartmentManager → ALL
INSERT INTO sys_data_permission_rules (role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'tax_invoice', 0, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'DepartmentManager' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'tax_invoice' AND rp.is_deleted = FALSE);

-- 税票：taxInvoiceManager → ALL（财务/税票管理员可看全部含未核销）
INSERT INTO sys_data_permission_rules (role_id, module, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'tax_invoice', 0, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'taxInvoiceManager' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'tax_invoice' AND rp.is_deleted = FALSE);


-- [013] 数据权限差异化种子（M6）
-- ============================================================
-- 013. 数据权限差异化种子（方案 B 落地）：
--   1) 唯一索引改为 (role_id, module, department_id) —— 允许同一角色同一模块存在
--      全局规则（department_id NULL）+ 多个部门规则并存（取并集）
--   2) employee 差异化：
--        全局（其它部门员工）→ signform/tax_invoice = ALL（查看所有）
--        部门 6（销售部业务员）→ signform/tax_invoice = SELF（仅看自己）
--   3) DepartmentManager / taxInvoiceManager 全局规则保持不变（均为 ALL）
-- 说明：data_scope 枚举数值 ALL=0 DEPARTMENT=1 DEPT_AND_CHILDREN=2 SELF=3 CUSTOM=4
-- 幂等：可重复执行。
-- ============================================================

-- 1. 唯一索引调整：支持 role+module 下全局与多部门规则并存
-- M6 修复：索引列使用 COALESCE(department_id, 0) 表达式——
--    PostgreSQL 唯一索引中 NULL 互不相等，(role_id, module, NULL) 的全局规则
--    可重复插入，原索引形同虚设；归一为 0 后全局规则同样受唯一约束。
--    部门 id 从 1 起，0 不与任何真实部门冲突。
DROP INDEX IF EXISTS idx_sys_data_permission_rules_unique;
CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_data_permission_rules_unique
    ON sys_data_permission_rules(role_id, module, COALESCE(department_id, 0)) WHERE is_deleted = FALSE;

-- 2. employee 全局规则：SELF → ALL（覆盖"其它部门员工可查看所有签呈/税票"）
--    注意 data_scope 列为 VARCHAR，需用字符串比较
UPDATE sys_data_permission_rules rp
SET data_scope = '0', updated_at = NOW()
FROM sys_roles r
WHERE r.id = rp.role_id AND r.code = 'employee' AND r.is_deleted = FALSE
  AND rp.module IN ('signform', 'tax_invoice')
  AND rp.department_id IS NULL AND rp.is_deleted = FALSE AND rp.data_scope = '3';

-- 3. employee + 销售部(6)：signform = SELF（业务员仅看自己 Attender 的签呈）
INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'signform', 6, 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'signform' AND rp.department_id = 6 AND rp.is_deleted = FALSE);

-- 4. employee + 销售部(6)：tax_invoice = SELF（业务员仅看自己销售员的已核销税票）
INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'tax_invoice', 6, 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'tax_invoice' AND rp.department_id = 6 AND rp.is_deleted = FALSE);


-- [017] vouch_modify 数据权限种子
-- ============================================================
-- 017. 单据修改/修改日志数据权限种子配置（模块标识 vouch_modify）
-- 背景：单据修改查询已接入 DataPermissionContext（按 U8 cPersonCode 过滤）。
--       种子默认：employee = SELF（仅本人业务员的单据 + 仅本人操作日志），
--       管理员可在「数据权限配置 → 单据修改」页面调整为部门/全部/自定义。
-- 说明：data_scope 存枚举数值 ALL=0 DEPARTMENT=1 DEPT_AND_CHILDREN=2 SELF=3 CUSTOM=4
-- 幂等：可重复执行。
-- ============================================================

INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'vouch_modify', NULL, 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'vouch_modify' AND rp.is_deleted = FALSE);


-- [019] vouch 权限重构（M8）
-- ============================================================
-- 019. 单据修改权限重构种子（Q1~Q11 决策落地）
-- 目标规则：
--   vouch_modify：employee + 部门5(商务部) = ALL(0) —— 商务部员工可查看/修改所有单据
--   vouch_log  ：employee + 部门5(商务部) = SELF(3) —— 商务部员工仅看自己修改的日志
--   vouch_log  ：CommercialManager + 部门5(商务部) = ALL(0) —— 商务主管查看所有日志
-- 处理：删除 017 遗留的 vouch_modify employee 全局 SELF 规则
--       （其它部门员工无规则 → Context 白名单 DENY，不能查看/操作）
-- 说明：data_scope 存枚举数值 ALL=0 DEPARTMENT=1 DEPT_AND_CHILDREN=2 SELF=3 CUSTOM=4 DENY=5
-- 幂等：可重复执行。
-- ============================================================

-- 1. 删除旧全局规则（017 遗留：vouch_modify employee→SELF 全局，与重构冲突）
-- M8 修复：限定 employee 角色，避免把管理员为其它角色（super_admin/主管等）
--         配置的 vouch_modify 全局规则一并软删（原条件仅按 module+NULL 部门，范围过宽）
UPDATE sys_data_permission_rules rp
SET is_deleted = TRUE, updated_at = NOW()
FROM sys_roles r
WHERE r.id = rp.role_id AND r.code = 'employee' AND r.is_deleted = FALSE
  AND rp.module = 'vouch_modify' AND rp.department_id IS NULL AND rp.is_deleted = FALSE;

-- 2. vouch_modify：employee + 部门5 = ALL
INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'vouch_modify', 5, 0, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'vouch_modify' AND rp.department_id = 5 AND rp.is_deleted = FALSE);

-- 3. vouch_log：employee + 部门5 = SELF
INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'vouch_log', 5, 3, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'employee' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'vouch_log' AND rp.department_id = 5 AND rp.is_deleted = FALSE);

-- 4. vouch_log：CommercialManager + 部门5 = ALL
INSERT INTO sys_data_permission_rules (role_id, module, department_id, data_scope, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT r.id, 'vouch_log', 5, 0, FALSE, NOW(), 1, NOW(), 1
FROM sys_roles r
WHERE r.code = 'CommercialManager' AND r.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_data_permission_rules rp
                  WHERE rp.role_id = r.id AND rp.module = 'vouch_log' AND rp.department_id = 5 AND rp.is_deleted = FALSE);


-- [020] system-config 权限（S1）
-- ============================================================
-- 020. 系统配置写权限种子（S1 安全加固）
-- 背景：SysConfigController 原本仅 [Authorize]，任意登录用户可修改系统配置。
--       新增 system-config 权限码并授予 super_admin / CommercialManager
--       （与 oa-signform:settings 持有者一致，签呈默认值设置页依赖此接口）。
-- 说明：type 取值 menu=1 button=2 见 001 表结构；此处用 button(2) 不占菜单。
-- 幂等：可重复执行。
-- ============================================================

-- 1. 新建权限码（无则插入）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '系统配置', 'system-config', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'system' AND is_deleted = FALSE LIMIT 1),
       99, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'system-config' AND is_deleted = FALSE);

-- 2. 授予 super_admin / CommercialManager（幂等）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT r.id, p.id
FROM sys_roles r
CROSS JOIN sys_permissions p
WHERE r.code IN ('super_admin', 'CommercialManager') AND r.is_deleted = FALSE
  AND p.code = 'system-config' AND p.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_role_permissions rp
                  WHERE rp.role_id = r.id AND rp.permission_id = p.id);


-- [009] 菜单可见性修复
-- ============================================================
-- 009. 菜单可见性修复：
--   1) 签呈顶级菜单 oa-signform 的 path 为空 → 前端 SidebarMenu 只渲染
--      有 path 的叶子节点，导致业务员（employee 角色）看不到签呈菜单。
--      补齐为前端路由 /oa/sign-forms。
--   2) employee 角色缺少 erp_tax 权限码 → 动态菜单过滤后看不到税票菜单。
--      参照 005 种子模式给 employee 角色分配税票菜单权限。
-- 幂等：可重复执行。
-- ============================================================

-- 1. 签呈菜单 path 修复（仅当为空时补齐）
UPDATE sys_permissions
SET path = '/oa/sign-forms', updated_at = NOW()
WHERE code = 'oa-signform' AND is_deleted = FALSE
  AND (path IS NULL OR path = '');

-- 2. employee 角色(3) 分配税票菜单及子菜单权限
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 3, p.id
FROM sys_permissions p
WHERE p.code IN ('erp_tax', 'erp_tax:import', 'erp_tax:query', 'erp_tax:verify', 'erp_tax:dispatch')
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 3 AND rp.permission_id = p.id
  );


-- [006] 政采菜单
-- ============================================================
-- 006_SdzcOrder_Data.sql
-- 政采订单静态站入口菜单（数据-only，无 Schema 变更）
-- 说明: 全部幂等（WHERE NOT EXISTS / UPDATE），重复执行安全
-- 前端: 菜单 path=/gpo 为非 SPA 路径，MainLayout 菜单点击时在新标签页打开；
--       静态站由 EAMS API GovtPortalController 提供（/gpo 入口，需登录访问）
-- 兼容: 旧版本 code='sdzc'、path='/sdzc/' 的菜单在此自动迁移为 /gpo（去掉 sdzc 字样）
-- ============================================================

-- ============================================================
-- 〇、存量库迁移：旧菜单 sdzc → gpo（幂等，无匹配行则无效果）
-- ============================================================
UPDATE sys_permissions
SET code = 'gpo', path = '/gpo', updated_at = NOW()
WHERE code = 'sdzc' AND is_deleted = FALSE;

-- ============================================================
-- 一、顶级菜单：政采订单
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '政采订单', 'gpo', 'menu', NULL, '/gpo', 'List', 9, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'gpo' AND is_deleted = FALSE);

-- ============================================================
-- 二、超级管理员授权（role_id=1，幂等）
-- ============================================================
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code = 'gpo'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- ============================================================
-- 三、其他角色授权（如需要，取消注释并按需调整 role_id）
-- ============================================================
-- INSERT INTO sys_role_permissions (role_id, permission_id)
-- SELECT 2, p.id
-- FROM sys_permissions p
-- WHERE p.code = 'gpo'
--   AND p.is_deleted = FALSE
--   AND NOT EXISTS (
--     SELECT 1 FROM sys_role_permissions rp
--     WHERE rp.role_id = 2 AND rp.permission_id = p.id
--   );


-- [014]/[015] 菜单修复
-- ============================================================
-- 014. 修复重复菜单：软删除冗余的 oa-signform:list(id=75)
-- 背景：oa_sign_form 下存在两条同 path 菜单——id=48 oa-signform（父菜单，保留）
--       与 id=75 oa-signform:list（冗余列表菜单，功能由父菜单承载）。
-- 幂等：可重复执行。
-- ============================================================

-- 清理该权限的角色分配
DELETE FROM sys_role_permissions
WHERE permission_id IN (SELECT id FROM sys_permissions WHERE code = 'oa-signform:list' AND is_deleted = FALSE);

-- 软删除冗余菜单
UPDATE sys_permissions
SET is_deleted = TRUE, updated_at = NOW()
WHERE code = 'oa-signform:list' AND is_deleted = FALSE;
-- ============================================================
-- 015. 恢复 oa-signform:list——纠正 014 的误删
-- 背景：014 误将 oa-signform:list 判为重复菜单并软删除。
-- 实情：oa-signform:list 是「签呈」容器下的叶子菜单（parent_id=74，path=/oa/sign-forms），
--       是签呈列表页的导航入口，非重复项，必须恢复。
-- 恢复内容：
--   1) is_deleted 置回 FALSE
--   2) 重新分配角色关联：给拥有 oa-signform 主菜单权限码的角色补回 oa-signform:list
--      （014 删除的关联原本就属于这类角色；用 NOT EXISTS 幂等补齐，
--       不覆盖后续手动调整）
-- 幂等：可重复执行。
-- 注意：一律按 code 寻址，不硬编码权限 ID（M3 修复：014/015 曾硬编码 75/48，
--       全新库自动生成的 ID 不同导致 015 空转/错配）。
-- ============================================================

-- 1. 恢复菜单（按 code 寻址）
UPDATE sys_permissions
SET is_deleted = FALSE, updated_at = NOW()
WHERE code = 'oa-signform:list' AND is_deleted = TRUE;

-- 2. 恢复角色关联：拥有 oa-signform 主菜单权限的角色自动获得列表入口（按 code 寻址）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT rp.role_id, list_perm.id
FROM sys_role_permissions rp
JOIN sys_permissions main_perm ON main_perm.id = rp.permission_id
     AND main_perm.code = 'oa-signform' AND main_perm.is_deleted = FALSE
JOIN sys_permissions list_perm ON list_perm.code = 'oa-signform:list' AND list_perm.is_deleted = FALSE
WHERE NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp2
    WHERE rp2.role_id = rp.role_id AND rp2.permission_id = list_perm.id
);


-- [016]/[018] 清理
-- ============================================================
-- 016. 清理用户对已软删除角色的关联（角色收敛遗留）
-- 背景：011 角色收敛停用了 erpAccessibility/signFormEditer/signFormManager/
--       taxInvoiceLookup/govOrderGenerator/test/reportAll，但 sys_user_roles
--       中仍残留这些角色的用户关联；即使 GetByUserIdAsync 已加角色过滤，
--       数据层残留也应清理（消除隐患、便于排查）。
-- 幂等：可重复执行。
-- ============================================================

DELETE FROM sys_user_roles ur
USING sys_roles r
WHERE r.id = ur.role_id AND r.is_deleted = TRUE;
-- ============================================================
-- 018. 清理已删角色的 role_permissions 残留（数据卫生）
-- 背景：011 角色收敛停用了 erpAccessibility/signFormEditer/signFormManager/
--       taxInvoiceLookup/govOrderGenerator 等角色，但 sys_role_permissions
--       仍残留 21 条关联（权限码本身有效，但角色已停用）。
-- 说明：GetWithRolesAsync/GetByUserIdAsync 均已过滤 r.is_deleted=FALSE，
--       这些残留已不生效；本迁移为彻底清理孤儿数据。
-- 幂等：可重复执行。
-- ============================================================

DELETE FROM sys_role_permissions rp
USING sys_roles r
WHERE r.id = rp.role_id AND r.is_deleted = TRUE;

-- ========== 数据库备份菜单（原 040 迁移并入） ==========
-- 推进 sys_permissions id 序列（防主键冲突，幂等）
SELECT setval(pg_get_serial_sequence('sys_permissions', 'id'),
              COALESCE(MAX(id), 0) + 1, false)
FROM sys_permissions;

-- 新增菜单（挂系统管理 id=61 下，sort=10 位于仪表盘配置之后；前端路由 system/db-backup）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '数据库备份', 'db-backup', 'menu', 61, '/system/db-backup', 'FolderOpened', 10, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'db-backup' AND is_deleted = FALSE);

-- 授权：super_admin（role_id=1）——幂等
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id FROM sys_permissions p
WHERE p.code = 'db-backup' AND p.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_role_permissions rp WHERE rp.role_id = 1 AND rp.permission_id = p.id);

-- 授权：已拥有 system-config 权限的角色同样获得 db-backup（幂等，保持配置一致）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT rp.role_id, p.id
FROM sys_role_permissions rp
JOIN sys_permissions sc ON sc.id = rp.permission_id AND sc.code = 'system-config' AND sc.is_deleted = FALSE
JOIN sys_permissions p ON p.code = 'db-backup' AND p.is_deleted = FALSE
WHERE NOT EXISTS (SELECT 1 FROM sys_role_permissions rp2 WHERE rp2.role_id = rp.role_id AND rp2.permission_id = p.id);

