-- ============================================
-- 044_签呈审批系统
-- 创建签呈审批模块所需的PostgreSQL表
-- ============================================

-- ============================================
-- 1. 签呈模板表 oa_sign_form_template
-- 定义每种提案类型的表单字段配置
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_template (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(50) NOT NULL UNIQUE,
    template_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL DEFAULT 'other',
    fields_config JSONB NOT NULL DEFAULT '{}',
    layout_config JSONB NOT NULL DEFAULT '{}',
    erp_read_config JSONB,
    erp_write_config JSONB,
    is_system BOOLEAN NOT NULL DEFAULT FALSE,
    version INT NOT NULL DEFAULT 1,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE oa_sign_form_template IS '签呈模板表';
COMMENT ON COLUMN oa_sign_form_template.template_code IS '类型编码: invoice/order/rebate/engineering/below_policy/cross_month/stock_prep';
COMMENT ON COLUMN oa_sign_form_template.template_name IS '中文名: 开票申请/订购申请/返款申请/工程品订购/低于政策价申请/跨月配购/备货申请';
COMMENT ON COLUMN oa_sign_form_template.category IS '分类: price/purchase/finance/logistics/other';
COMMENT ON COLUMN oa_sign_form_template.fields_config IS '字段配置JSON: 定义动态表单的字段结构';
COMMENT ON COLUMN oa_sign_form_template.layout_config IS '布局配置JSON: 分栏/分组/样式';
COMMENT ON COLUMN oa_sign_form_template.erp_read_config IS 'ERP读映射: 字段→ERP查询SQL';
COMMENT ON COLUMN oa_sign_form_template.erp_write_config IS 'ERP写映射: 审批通过后→ERP回写';
COMMENT ON COLUMN oa_sign_form_template.is_system IS '系统预置模板(不可删除)';
COMMENT ON COLUMN oa_sign_form_template.version IS '版本号，每次更新+1';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_template_category ON oa_sign_form_template(category);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_template_enabled ON oa_sign_form_template(is_enabled);

-- ============================================
-- 2. 签呈主表 oa_sign_form
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form (
    id BIGSERIAL PRIMARY KEY,
    form_no VARCHAR(30) NOT NULL UNIQUE,
    template_template_code VARCHAR(50) NOT NULL REFERENCES oa_sign_form_template(template_code),
    title VARCHAR(500) NOT NULL DEFAULT '',
    content_data JSONB NOT NULL DEFAULT '{}',
    proposer_id BIGINT NOT NULL,
    proposer_name VARCHAR(100) NOT NULL,
    company_code VARCHAR(50) NOT NULL DEFAULT '',
    receiver VARCHAR(100) NOT NULL DEFAULT '',
    attender VARCHAR(100) NOT NULL DEFAULT '',
    cc_list VARCHAR(200) NOT NULL DEFAULT '',
    brand_continuation JSONB,
    price_continuation JSONB,
    limit_order_no VARCHAR(100) NOT NULL DEFAULT '',
    shipping_address TEXT NOT NULL DEFAULT '',
    freight_payer VARCHAR(50) NOT NULL DEFAULT '',
    status VARCHAR(20) NOT NULL DEFAULT 'Draft' CHECK (status IN ('Draft', 'Pending', 'Approved', 'Rejected')),
    approved_by VARCHAR(100) NOT NULL DEFAULT '',
    approved_at TIMESTAMPTZ,
    created_by BIGINT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by BIGINT NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    is_deleted BOOLEAN NOT NULL DEFAULT FALSE
);

COMMENT ON TABLE oa_sign_form IS '签呈主表';
COMMENT ON COLUMN oa_sign_form.form_no IS '单号 QC{yyyyMMdd}{4位序列}';
COMMENT ON COLUMN oa_sign_form.template_template_code IS '关联模板类型编码';
COMMENT ON COLUMN oa_sign_form.title IS '事由: "关于 xx公司 政策申请"';
COMMENT ON COLUMN oa_sign_form.content_data IS '提案内容数据(按模板字段结构存储的键值对)';
COMMENT ON COLUMN oa_sign_form.proposer_id IS '提案人ID';
COMMENT ON COLUMN oa_sign_form.proposer_name IS '提案人姓名';
COMMENT ON COLUMN oa_sign_form.company_code IS '提案公司编码';
COMMENT ON COLUMN oa_sign_form.receiver IS 'TO (接收人/领导)';
COMMENT ON COLUMN oa_sign_form.attender IS 'ATT (经办公司/部门)';
COMMENT ON COLUMN oa_sign_form.cc_list IS 'CC (抄送)';
COMMENT ON COLUMN oa_sign_form.brand_continuation IS '品牌延续: {isContinued, lastPurchaseDate, difference}';
COMMENT ON COLUMN oa_sign_form.price_continuation IS '价格延续: {isContinued, lastPurchaseDate, difference}';
COMMENT ON COLUMN oa_sign_form.limit_order_no IS '限单号';
COMMENT ON COLUMN oa_sign_form.shipping_address IS '发货地址';
COMMENT ON COLUMN oa_sign_form.freight_payer IS '运费方';
COMMENT ON COLUMN oa_sign_form.status IS '状态: Draft→Pending→Approved/Rejected';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_form_no ON oa_sign_form(form_no);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_template_type ON oa_sign_form(template_template_code);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_proposer ON oa_sign_form(proposer_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_status ON oa_sign_form(status);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_created_at ON oa_sign_form(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_not_deleted ON oa_sign_form(is_deleted) WHERE is_deleted = FALSE;

-- 单号序列生成函数
CREATE OR REPLACE FUNCTION generate_oa_sign_form_no()
RETURNS TEXT AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    -- 获取今天已生成的序号最大值
    SELECT COALESCE(MAX(CAST(SUBSTRING(form_no FROM 10 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE form_no LIKE 'QC' || today_date || '%';
    result := 'QC' || today_date || LPAD(seq_num::TEXT, 4, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- 3. 审批流表 oa_sign_form_flow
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

COMMENT ON TABLE oa_sign_form_flow IS '签呈审批流记录表';
COMMENT ON COLUMN oa_sign_form_flow.role_type IS '角色: proposer/creator/reviewer/approver';
COMMENT ON COLUMN oa_sign_form_flow.action IS '操作: submit/approve/reject/withdraw/manual_approve(纸质录入)';
COMMENT ON COLUMN oa_sign_form_flow.comment IS '审批意见/备注';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_form_id ON oa_sign_form_flow(sign_form_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_user_id ON oa_sign_form_flow(user_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_flow_operated_at ON oa_sign_form_flow(operated_at DESC);

-- ============================================
-- 4. ERP关联表 oa_sign_form_erp_link
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form_erp_link (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id),
    link_type VARCHAR(30) NOT NULL CHECK (link_type IN ('order', 'dispatch', 'product', 'customer', 'invoice')),
    erp_table VARCHAR(100) NOT NULL DEFAULT '',
    erp_field VARCHAR(100) NOT NULL DEFAULT '',
    erp_key VARCHAR(50) NOT NULL DEFAULT '',
    erp_code VARCHAR(100) NOT NULL DEFAULT '',
    action VARCHAR(20) NOT NULL DEFAULT 'readwrite' CHECK (action IN ('read', 'write', 'readwrite')),
    sync_status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (sync_status IN ('pending', 'synced', 'failed')),
    sync_result JSONB,
    sync_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE oa_sign_form_erp_link IS '签呈ERP关联表';
COMMENT ON COLUMN oa_sign_form_erp_link.link_type IS '关联类型: order/dispatch/product/customer/invoice';
COMMENT ON COLUMN oa_sign_form_erp_link.erp_table IS 'U8表名(SO_SOMain/Dispatch/...)';
COMMENT ON COLUMN oa_sign_form_erp_link.erp_field IS '字段名';
COMMENT ON COLUMN oa_sign_form_erp_link.erp_key IS '主键值(soid/dlid)';
COMMENT ON COLUMN oa_sign_form_erp_link.erp_code IS '单据编号';
COMMENT ON COLUMN oa_sign_form_erp_link.action IS '操作: read/write/readwrite';
COMMENT ON COLUMN oa_sign_form_erp_link.sync_status IS '同步状态: pending/synced/failed';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_erp_link_form_id ON oa_sign_form_erp_link(sign_form_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_erp_link_sync_status ON oa_sign_form_erp_link(sync_status);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_erp_link_type ON oa_sign_form_erp_link(link_type);
