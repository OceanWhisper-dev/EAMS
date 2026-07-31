-- ============================================
-- 044_SignFormSchema_Consolidated.sql
-- 签呈审批模块 — 完整建表脚本（整合 044~058）
-- 适用于全新部署，已有表使用 IF NOT EXISTS 跳过
-- ============================================

-- ============================================
-- 1. 签呈主表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form (
    id BIGSERIAL PRIMARY KEY,
    form_no VARCHAR(50) NOT NULL UNIQUE,
    template_code VARCHAR(50) NOT NULL,
    title VARCHAR(500) NOT NULL DEFAULT '',
    content_data JSONB NOT NULL DEFAULT '{}',
    proposer_id BIGINT NOT NULL DEFAULT 0,
    proposer_name VARCHAR(100) NOT NULL DEFAULT '',
    company_code VARCHAR(100) NOT NULL DEFAULT '',
    receiver VARCHAR(200) NOT NULL DEFAULT '',
    attender VARCHAR(200) NOT NULL DEFAULT '',
    cc_list VARCHAR(500) NOT NULL DEFAULT '',
    brand_continuation JSONB,
    price_continuation JSONB,
    limit_order_no VARCHAR(100) NOT NULL DEFAULT '',
    shipping_address VARCHAR(500) NOT NULL DEFAULT '',
    freight_payer VARCHAR(100) NOT NULL DEFAULT '',
    customer_info VARCHAR(200) NOT NULL DEFAULT '',
    form_date DATE,
    status VARCHAR(20) NOT NULL DEFAULT 'Draft',
    approved_by VARCHAR(100) NOT NULL DEFAULT '',
    approved_at TIMESTAMPTZ,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_by BIGINT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by BIGINT NOT NULL DEFAULT 0,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  oa_sign_form              IS '签呈主表';
COMMENT ON COLUMN oa_sign_form.form_no       IS '系统单号（QC+日期+流水）';
COMMENT ON COLUMN oa_sign_form.template_code IS '模板类型编码';
COMMENT ON COLUMN oa_sign_form.company_code  IS '签呈编码（经办人+J/W+日期+流水）';
COMMENT ON COLUMN oa_sign_form.customer_info IS '客户信息（用于J/W地区判断）';
COMMENT ON COLUMN oa_sign_form.form_date     IS '业务日期（取自content_data->>date）';
COMMENT ON COLUMN oa_sign_form.status        IS '状态: Draft/Pending/Approved/Rejected';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_form_no     ON oa_sign_form(form_no);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_proposer    ON oa_sign_form(proposer_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_status      ON oa_sign_form(status);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_created_at  ON oa_sign_form(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_form_date   ON oa_sign_form(form_date DESC);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_not_deleted ON oa_sign_form(is_deleted) WHERE is_deleted = FALSE;

-- ============================================
-- 2. 签呈模板表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_template (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(50) NOT NULL UNIQUE,
    template_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL DEFAULT 'other',
    fields_config JSONB NOT NULL DEFAULT '{}',
    layout_config JSONB NOT NULL DEFAULT '{}',
    layout_html TEXT,
    layout_css TEXT,
    erp_read_config JSONB NOT NULL DEFAULT '{}',
    erp_write_config JSONB NOT NULL DEFAULT '{}',
    is_system BOOLEAN NOT NULL DEFAULT FALSE,
    version INT NOT NULL DEFAULT 1,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  oa_sign_form_template               IS '签呈模板表';
COMMENT ON COLUMN oa_sign_form_template.version        IS '版本号，每次更新+1';
COMMENT ON COLUMN oa_sign_form_template.is_system      IS '系统预置模板(不可删除)';

-- ============================================
-- 3. 审批流表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_flow (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id),
    user_id BIGINT NOT NULL,
    user_name VARCHAR(100) NOT NULL,
    role_type VARCHAR(20) NOT NULL CHECK (role_type IN ('proposer', 'creator', 'reviewer', 'approver')),
    action VARCHAR(20) NOT NULL CHECK (action IN ('submit', 'approve', 'reject', 'withdraw', 'manual_approve')),
    comment TEXT NOT NULL DEFAULT '',
    operated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_form_id   ON oa_sign_form_flow(sign_form_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_user_id   ON oa_sign_form_flow(user_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_operated_at ON oa_sign_form_flow(operated_at DESC);

-- ============================================
-- 4. ERP关联表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_erp_link (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id),
    link_type VARCHAR(50) NOT NULL DEFAULT '',
    erp_table VARCHAR(100) NOT NULL DEFAULT '',
    erp_field VARCHAR(100) NOT NULL DEFAULT '',
    erp_key VARCHAR(100) NOT NULL DEFAULT '',
    erp_code VARCHAR(100) NOT NULL DEFAULT '',
    action VARCHAR(20) NOT NULL DEFAULT '',
    sync_status VARCHAR(20) NOT NULL DEFAULT 'pending',
    sync_result TEXT NOT NULL DEFAULT '',
    sync_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================
-- 5. 联系人映射表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_contact_mapping (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL DEFAULT 0,
    contact_type VARCHAR(20) NOT NULL CHECK (contact_type IN ('receiver', 'attender', 'cc')),
    display_name VARCHAR(200) NOT NULL DEFAULT '',
    department VARCHAR(200) NOT NULL DEFAULT '',
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_contact_type ON oa_sign_form_contact_mapping(contact_type);

-- ============================================
-- 6. 打印模板表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_print_template (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(100) NOT NULL,
    template_name VARCHAR(200) NOT NULL,
    sign_form_type_code VARCHAR(50) NOT NULL DEFAULT '',
    content_html TEXT NOT NULL DEFAULT '',
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================
-- 7. 打印日志表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_print_log (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id),
    print_template_id BIGINT NOT NULL,
    printed_by BIGINT NOT NULL,
    printed_by_name VARCHAR(100) NOT NULL DEFAULT '',
    printed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_oa_print_log_form_id ON oa_print_log(sign_form_id);

-- ============================================
-- 8. 系统配置表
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
-- 9. 单号生成函数
-- ============================================
CREATE OR REPLACE FUNCTION generate_oa_sign_form_no()
RETURNS TEXT AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    SELECT COALESCE(MAX(CAST(SUBSTRING(form_no FROM 10 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE form_no LIKE 'QC' || today_date || '%';
    result := 'QC' || today_date || LPAD(seq_num::TEXT, 4, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- 10. 签呈编码生成函数（含地区和日期参数）
-- ============================================
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT, DATE);

CREATE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT, p_region TEXT DEFAULT '', p_date DATE DEFAULT CURRENT_DATE)
RETURNS TEXT AS $$
DECLARE
    region_code TEXT;
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    -- 根据地区信息判断 J/W，优先使用 p_region
    IF p_region IS NOT NULL AND p_region != '' THEN
        IF p_region LIKE '%济南%' THEN
            region_code := 'J';
        ELSE
            region_code := 'W';
        END IF;
    ELSIF p_customer_info LIKE '%济南%' THEN
        region_code := 'J';
    ELSE
        region_code := 'W';
    END IF;

    today_date := to_char(p_date, 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(RIGHT(company_code, 2) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || region_code || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- 11. 权限数据
-- ============================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'OA审批', 'oa-signform', 'menu', NULL, 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '查看签呈', 'oa-signform:view', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:view' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '新建签呈（含编辑）', 'oa-signform:create', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:create' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '审批签呈', 'oa-signform:approve', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:approve' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '删除签呈', 'oa-signform:delete', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:delete' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '模板管理', 'oa-signform:template', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:template' AND is_deleted = FALSE);

-- 授予管理员
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id FROM sys_permissions p
WHERE p.code LIKE 'oa-signform%' AND p.is_deleted = FALSE
  AND NOT EXISTS (SELECT 1 FROM sys_role_permissions rp WHERE rp.role_id = 1 AND rp.permission_id = p.id);

-- ============================================
-- 12. 系统配置默认值
-- ============================================
INSERT INTO sys_config (config_key, config_value, description) VALUES
    ('sign_default_address', '济南市历城区', '签呈默认地址（Add字段）'),
    ('sign_default_fax', '0531-88639863', '签呈默认传真（Fax字段）'),
    ('sign_default_tel', '0531-88639870', '签呈默认电话（Tel字段）')
ON CONFLICT (config_key) DO NOTHING;

-- ============================================
-- 13. 审批附件表
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_attachment (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id) ON DELETE CASCADE,
    file_name VARCHAR(200) NOT NULL,
    file_type VARCHAR(100) NOT NULL DEFAULT '',
    file_size INT NOT NULL DEFAULT 0,
    file_data BYTEA NOT NULL,
    uploaded_by BIGINT NOT NULL DEFAULT 0,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  oa_sign_form_attachment              IS '签呈审批附件表';
COMMENT ON COLUMN oa_sign_form_attachment.sign_form_id IS '签呈ID';
COMMENT ON COLUMN oa_sign_form_attachment.file_name    IS '原始文件名';
COMMENT ON COLUMN oa_sign_form_attachment.file_data    IS '文件二进制数据';

CREATE INDEX IF NOT EXISTS idx_oa_attachment_sign_form_id ON oa_sign_form_attachment(sign_form_id);
