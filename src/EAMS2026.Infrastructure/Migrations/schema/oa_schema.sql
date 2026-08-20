-- Oa 模块 Schema（合并整理，可重复执行）
-- ============================================================
-- 004_OaSignForm_Schema.sql（合并生成，勿手改）
-- 来源: 044_SignFormTables + 046 + 047 + 049 + 050 + 052 + 056 + 057 + 058（最终版结构）
-- ============================================================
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
COMMENT ON COLUMN oa_sign_form_template.fields_config IS '字段配置JSON: 定义动态表单的字段结构';
COMMENT ON COLUMN oa_sign_form_template.layout_config IS '布局配置JSON: 分栏/分组/样式';
COMMENT ON COLUMN oa_sign_form_template.erp_read_config IS 'ERP读映射: 字段→ERP查询SQL';
COMMENT ON COLUMN oa_sign_form_template.erp_write_config IS 'ERP写映射: 审批通过后→ERP回写';
COMMENT ON COLUMN oa_sign_form_template.is_system IS '系统预置模板(不可删除)';
COMMENT ON COLUMN oa_sign_form_template.version IS '版本号，每次更新+1';

CREATE INDEX IF NOT EXISTS idx_oa_sign_form_template_enabled ON oa_sign_form_template(is_enabled);

-- ============================================
-- 2. 签呈主表 oa_sign_form
-- ============================================
CREATE TABLE IF NOT EXISTS oa_sign_form (
    id BIGSERIAL PRIMARY KEY,
    form_no VARCHAR(30) NOT NULL UNIQUE,
    template_code VARCHAR(50) NOT NULL REFERENCES oa_sign_form_template(template_code),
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
COMMENT ON COLUMN oa_sign_form.template_code IS '关联模板类型编码';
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

-- M10 修复：删除冗余索引 idx_oa_sign_form_form_no（form_no 已有 UNIQUE 约束覆盖）
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_template_type ON oa_sign_form(template_code);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_proposer ON oa_sign_form(proposer_id);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_status ON oa_sign_form(status);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_created_at ON oa_sign_form(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_not_deleted ON oa_sign_form(is_deleted) WHERE is_deleted = FALSE;

-- 单号计数器表（M9 修复：替代 MAX+1 无锁查询，ON CONFLICT 原子自增保证并发安全）
CREATE TABLE IF NOT EXISTS oa_sign_form_no_counter (
    no_date DATE PRIMARY KEY,
    seq     INT NOT NULL DEFAULT 0
);

-- 从既有数据回填今日计数器（防止与历史当日单号重复）
INSERT INTO oa_sign_form_no_counter (no_date, seq)
SELECT CURRENT_DATE, COALESCE(MAX(CAST(SUBSTRING(form_no FROM 10 FOR 4) AS INTEGER)), 0)
FROM oa_sign_form
WHERE form_no LIKE 'QC' || to_char(CURRENT_DATE, 'YYYYMMDD') || '%' AND is_deleted = FALSE
ON CONFLICT (no_date) DO NOTHING;

-- 单号序列生成函数（M9：并发安全，原子自增；不再扫描 oa_sign_form，消除 LIKE 通配符注入）
CREATE OR REPLACE FUNCTION generate_oa_sign_form_no()
RETURNS TEXT AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    INSERT INTO oa_sign_form_no_counter (no_date, seq)
    VALUES (CURRENT_DATE, 1)
    ON CONFLICT (no_date) DO UPDATE SET seq = oa_sign_form_no_counter.seq + 1
    RETURNING seq INTO seq_num;
    RETURN 'QC' || today_date || LPAD(seq_num::TEXT, 4, '0');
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
-- M11 修复：按 erp_code 同步查询（签呈 ERP 关联反查）为高频查询，补齐普通索引
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_erp_link_erp_code ON oa_sign_form_erp_link(erp_code);
-- ============================================
-- 046_SignFormContactMapping.sql
-- 签呈 TO/ATT/CC 员工映射表
-- 定义哪些员工出现在 TO/ATT/CC 下拉框中
-- ============================================

CREATE TABLE IF NOT EXISTS oa_sign_form_contact_mapping (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    contact_type VARCHAR(30) NOT NULL CHECK (contact_type IN ('receiver', 'attender', 'cc')),
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(employee_id, contact_type)
);

COMMENT ON TABLE oa_sign_form_contact_mapping IS '签呈联系人映射（员工→TO/ATT/CC）';
COMMENT ON COLUMN oa_sign_form_contact_mapping.employee_id IS '员工ID（关联 Employees 表）';
COMMENT ON COLUMN oa_sign_form_contact_mapping.contact_type IS '联系人类型: receiver=TO, attender=ATT, cc=CC';

CREATE INDEX IF NOT EXISTS idx_oa_sign_contact_map_type ON oa_sign_form_contact_mapping(contact_type);
CREATE INDEX IF NOT EXISTS idx_oa_sign_contact_map_employee ON oa_sign_form_contact_mapping(employee_id);
-- ============================================
-- 047_SignFormPrintTables.sql
-- 签呈打印模板 + 打印日志表
-- ============================================

-- 打印模板表
-- 注意：sign_form_type_code 的外键在 004_OaSignForm_Data.sql 中模板创建完成后补充添加（M1 修复：
--   打印模板种子在本文件执行时 oa_sign_form_template 尚无数据，若在建表时直接声明 FK，
--   按 README"先 Schema 后 Data"顺序执行会触发外键 violation 导致 7 条默认打印模板全部缺失）
CREATE TABLE IF NOT EXISTS oa_print_template (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(50) NOT NULL UNIQUE,
    template_name VARCHAR(200) NOT NULL,
    sign_form_type_code VARCHAR(50) NOT NULL,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    content_html TEXT NOT NULL DEFAULT '',
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE oa_print_template IS '签呈打印模板';
COMMENT ON COLUMN oa_print_template.sign_form_type_code IS '关联签呈类型';
COMMENT ON COLUMN oa_print_template.is_default IS '是否为默认模板';
COMMENT ON COLUMN oa_print_template.content_html IS '打印HTML模板（{{变量}}占位符）';

CREATE INDEX IF NOT EXISTS idx_oa_print_tpl_type ON oa_print_template(sign_form_type_code);
CREATE INDEX IF NOT EXISTS idx_oa_print_tpl_default ON oa_print_template(is_default) WHERE is_default = TRUE;

-- 打印日志表
CREATE TABLE IF NOT EXISTS oa_print_log (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id),
    print_template_id BIGINT NOT NULL REFERENCES oa_print_template(id),
    printed_by BIGINT NOT NULL,
    printed_by_name VARCHAR(100) NOT NULL DEFAULT '',
    printed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE oa_print_log IS '签呈打印日志';
CREATE INDEX IF NOT EXISTS idx_oa_print_log_form ON oa_print_log(sign_form_id);

-- ============================================
-- 默认打印模板种子数据
-- ============================================

-- 发票模板（开票申请）的默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'invoice_default', '开票申请默认模板', 'invoice', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 15mm; }
  body { width:210mm; margin:0 auto; font-family:"SimSun","宋体",serif; font-size:14px; line-height:1.6; padding:10px; box-sizing:border-box; }
  table { border-collapse:collapse; width:100%; margin:6px 0; }
  .border-table td { border:1px solid #333; padding:6px 10px; vertical-align:top; }
  .no-border-table td { border:none; padding:2px 0; vertical-align:middle; }
  .text-right { text-align:right; }
  .title-main { font-size:36px; text-align:left; margin:18px 0; padding-left:20px; letter-spacing:10px; }
  .wave-text { text-decoration:underline wavy black; text-decoration-thickness:1px; text-underline-offset:3px; }
  .proposer-wrap-outer { background:black; padding:8px 18px; display:inline-block; }
  .proposer-wrap-inner { background:blue; padding:4px 12px; white-space:nowrap; color:white; }
  .about-row { display:flex; align-items:center; justify-content:space-between; margin:10px 0; gap:12px; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <table class="no-border-table">
    <tr>
      <td width="65%">Add：济南市历城区<br/>Fax：0531-88639863</td>
      <td width="35%" class="text-right">
        <span class="proposer-wrap-outer"><span class="proposer-wrap-inner">PROPOSER：{{companyCode}}</span></span>
      </td>
    </tr>
  </table>
  <div class="title-main">签呈</div>
  <table class="no-border-table">
    <tr>
      <td width="33%">TO:<span class="wave-text">{{receiver}}</span></td>
      <td width="33%">ATT:<span class="wave-text">{{attender}}</span></td>
      <td width="33%">CC：<span class="wave-text">{{ccList}}</span></td>
    </tr>
    <tr>
      <td>Tel:0531-88888888</td>
      <td>Date:<span class="wave-text">{{createdAt}}</span></td>
      <td>Page: 1</td>
    </tr>
  </table>
  <div class="about-row">
    <div>About：{{title}}</div>
    <div>客户信息：<span class="wave-text">{{customerInfo}}</span></div>
  </div>
  <table class="border-table">
    <tr><td width="15%"></td><td>内　容　描　述</td></tr>
    <tr><td>提案原因</td><td>{{reasonType}}</td></tr>
    <tr><td>提案内容</td><td>{{reasonDesc}}</td></tr>
    <tr>
      <td rowspan="2">签呈品牌<br/>是否延续</td>
      <td>是（{{brandContYn}}） 上次进货时间：{{brandLastDate}}；</td>
    </tr>
    <tr><td>否（{{brandContNn}}）　　差异：{{brandDiff}}</td></tr>
    <tr>
      <td rowspan="2">签呈价格<br/>是否延续</td>
      <td>是（{{priceContYn}}） 上次进货时间：{{priceLastDate}}；</td>
    </tr>
    <tr><td>否（{{priceContNn}}）　　差异：{{priceDiff}}</td></tr>
    <tr><td colspan="2">{{printYear}}年　　月　　日提案人（签字）：</td></tr>
    <tr><td colspan="2">制单人（签字）：</td></tr>
    <tr><td colspan="2">复核人（签字）：</td></tr>
  </table>
  <table class="border-table">
    <tr><td rowspan="2" width="15%">是否同意</td><td>是（　　） 签字：</td></tr>
    <tr><td>否（　　） 签字：</td></tr>
  </table>
  <div class="footer">第 1 页 / 共 1 页</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'invoice_default');

-- 订购申请默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'order_default', '订购申请默认模板', 'order', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>订购申请</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <p><strong>提案人：</strong>{{proposerName}}&nbsp;&nbsp;<strong>公司：</strong>{{companyCode}}</p>
  <h3>订购明细</h3>
  <table><tr><th>存货编码</th><th>存货名称</th><th>规格型号</th><th>数量</th><th>单位</th><th>执行价格</th></tr>
  {{#orderDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{spec}}</td><td>{{quantity}}</td><td>{{unit}}</td><td>{{price}}</td></tr>{{/orderDetails}}
  </table>
  <p><strong>储运地址：</strong>{{storageAddress}}</p>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'order_default');

-- 返款申请默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'rebate_default', '返款申请默认模板', 'rebate', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>返款申请</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <p><strong>提案人：</strong>{{proposerName}}</p>
  <h3>返款信息</h3>
  <table><tr><th>返款金额</th><th>返款期间</th><th>折出订单编号</th></tr>
  <tr><td>{{rebateAmount}}</td><td>{{rebatePeriod}}</td><td>{{sourceOrderNo}}</td></tr></table>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'rebate_default');

-- 低于政策价申请默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'below_policy_default', '低于政策价默认模板', 'below_policy', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>低于政策价申请</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <p><strong>提案人：</strong>{{proposerName}}&nbsp;&nbsp;<strong>公司：</strong>{{companyCode}}</p>
  <table><tr><th>商品编码</th><th>商品名称</th><th>政策价</th><th>执行价</th><th>差额说明</th></tr>
  <tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{policyPrice}}</td><td>{{execPrice}}</td><td>{{priceDiff}}</td></tr></table>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'below_policy_default');

-- 工程品订购默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'engineering_default', '工程品订购默认模板', 'engineering', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>工程品订购</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <h3>工程品明细</h3>
  <table><tr><th>商品编码</th><th>商品名称</th><th>规格</th><th>数量</th><th>单位</th></tr>
  {{#engDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{spec}}</td><td>{{quantity}}</td><td>{{unit}}</td></tr>{{/engDetails}}
  </table>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'engineering_default');

-- 跨月配购默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'cross_month_default', '跨月配购默认模板', 'cross_month', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>跨月配购</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <table><tr><th>原订单编号</th><th>原订单配额</th><th>配购比例</th><th>剩余配额</th></tr>
  <tr><td>{{originalOrderNo}}</td><td>{{originalQuota}}</td><td>{{purchaseRatio}}</td><td>{{remainingQuota}}</td></tr></table>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'cross_month_default');

-- 备货申请默认打印模板
INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html)
SELECT 'stock_prep_default', '备货申请默认模板', 'stock_prep', TRUE,
'<!DOCTYPE html>
<html><head><meta charset="utf-8">
<style>
  @page { size: A4; margin: 20mm 25mm; }
  body { font-family: SimSun, serif; font-size: 12pt; width: 160mm; margin: 0 auto; }
  h1 { text-align:center; font-size:18pt; }
  table { width:100%; border-collapse:collapse; margin:12px 0; }
  td, th { padding:4px 8px; border:1px solid #000; font-size:11pt; }
  .footer { text-align:center; font-size:10pt; margin-top:24px; border-top:1px solid #ccc; padding-top:8px; }
</style>
</head><body>
  <h1>备货申请</h1>
  <p><strong>事由：</strong>{{title}}</p>
  <h3>备货明细</h3>
  <table><tr><th>商品编码</th><th>商品名称</th><th>备货数量</th><th>单位</th></tr>
  {{#stockDetails}}<tr><td>{{productCode}}</td><td>{{productName}}</td><td>{{quantity}}</td><td>{{unit}}</td></tr>{{/stockDetails}}
  </table>
  <p><strong>备货地址：</strong>{{stockAddress}}&nbsp;&nbsp;<strong>加备货费：</strong>{{withFee}}</p>
  <div class="footer">打印时间：{{printDate}}</div>
</body></html>'
WHERE NOT EXISTS (SELECT 1 FROM oa_print_template WHERE template_code = 'stock_prep_default');
-- ============================================
-- 049_SignFormCustomerInfo.sql
-- 签呈表增加客户信息字段 + 更新编号生成函数
-- ============================================

ALTER TABLE oa_sign_form ADD COLUMN IF NOT EXISTS customer_info VARCHAR(200) NOT NULL DEFAULT '';
COMMENT ON COLUMN oa_sign_form.customer_info IS '客户信息（用于J/W地区判断）';

-- 先删后重建（参数名变更需要 DROP）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);

-- 更新编号生成函数: 规则 {ATT值}{J/W}{YYYYMMDD}{nn}
CREATE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT)
RETURNS TEXT AS $$
DECLARE
    region_code TEXT;
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    -- 根据客户信息判断地区
    IF p_customer_info LIKE '%济南%' THEN
        region_code := 'J';
    ELSE
        region_code := 'W';
    END IF;

    today_date := to_char(NOW(), 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(SUBSTRING(company_code FROM LENGTH(COALESCE(p_attender, '未知')) + 2 + 8 + 2 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || region_code || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;
-- ============================================
-- 050_SignFormContactDisplayName.sql
-- 联系人映射表增加显示名称字段（支持手动输入的非员工条目）
-- ============================================

ALTER TABLE oa_sign_form_contact_mapping ADD COLUMN IF NOT EXISTS display_name VARCHAR(100) NOT NULL DEFAULT '';
ALTER TABLE oa_sign_form_contact_mapping ADD COLUMN IF NOT EXISTS department VARCHAR(100) NOT NULL DEFAULT '';

-- 允许 employee_id=0 表示非员工手动条目
-- 唯一约束仅针对员工条目（employee_id>0），手动条目（employee_id=0）可多条共存
ALTER TABLE oa_sign_form_contact_mapping DROP CONSTRAINT IF EXISTS oa_sign_form_contact_mapping_employee_id_contact_type_key;
DROP INDEX IF EXISTS idx_oa_sign_contact_map_unique;
CREATE UNIQUE INDEX idx_oa_sign_contact_map_unique
    ON oa_sign_form_contact_mapping(employee_id, contact_type)
    WHERE employee_id > 0;
-- ============================================
-- 052_SignFormLayoutTemplate.sql
-- 增加 layout_html / layout_css 字段，支持运行时编译的 Vue 模板
-- ============================================

ALTER TABLE oa_sign_form_template
  ADD COLUMN IF NOT EXISTS layout_html TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS layout_css  TEXT DEFAULT NULL;
-- ============================================
-- 056_SignFormCompanyCodeRegion.sql
-- 签呈编码生成函数增加地区参数，允许前端传递客户地区信息
-- ============================================

-- 先删后建（参数变更需要 DROP）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT, DATE);

-- 公司编码计数器表（M9 修复：替代 MAX+1 无锁 + LIKE 扫描，按 业务员+地区+日期 原子自增）
CREATE TABLE IF NOT EXISTS oa_sign_company_code_counter (
    attender    TEXT   NOT NULL,
    region_code CHAR(1) NOT NULL,
    code_date   DATE   NOT NULL,
    seq         INT    NOT NULL DEFAULT 0,
    PRIMARY KEY (attender, region_code, code_date)
);

-- 从既有数据回填计数器（按业务员+地区+日期维度取当日最大值，防止与历史编码重复）
INSERT INTO oa_sign_company_code_counter (attender, region_code, code_date, seq)
SELECT COALESCE(LEFT(company_code, LENGTH(company_code) - 11), '未知'),
       CASE WHEN company_code LIKE '%.J%' OR company_code ~ 'J[0-9]{8}[0-9]{2}$' THEN 'J' ELSE 'W' END,
       COALESCE(to_date(SUBSTRING(company_code FROM LENGTH(company_code) - 9 FOR 8), 'YYYYMMDD'), CURRENT_DATE),
       COALESCE(MAX(CAST(RIGHT(company_code, 2) AS INTEGER)), 0)
FROM oa_sign_form
WHERE company_code IS NOT NULL AND company_code <> '' AND is_deleted = FALSE
GROUP BY 1, 2, 3
ON CONFLICT (attender, region_code, code_date) DO NOTHING;

-- 重建签呈编码生成函数，增加 p_region 和 p_date 参数
-- p_region 优先级高于 p_customer_info：若有则直接用于判断 J/W
-- p_date 指定签呈日期，默认当天
-- M9 修复：不再扫描 oa_sign_form（消除 LIKE 通配符注入与 RIGHT cast 隐患），
--         改为按 业务员+地区+日期 计数器原子自增，并发安全
CREATE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT, p_region TEXT DEFAULT '', p_date DATE DEFAULT CURRENT_DATE)
RETURNS TEXT AS $$
DECLARE
    v_region_code TEXT;  -- 前缀 v_ 避免与计数器表列 region_code 在 ON CONFLICT 中歧义
    today_date TEXT;
    seq_num INT;
    attender_key TEXT;
BEGIN
    -- 根据地区信息判断 J/W，优先使用 p_region
    IF p_region IS NOT NULL AND p_region != '' THEN
        IF p_region LIKE '%济南%' THEN
            v_region_code := 'J';
        ELSE
            v_region_code := 'W';
        END IF;
    ELSIF p_customer_info LIKE '%济南%' THEN
        v_region_code := 'J';
    ELSE
        v_region_code := 'W';
    END IF;

    today_date := to_char(p_date, 'YYYYMMDD');
    attender_key := COALESCE(p_attender, '未知');

    INSERT INTO oa_sign_company_code_counter (attender, region_code, code_date, seq)
    VALUES (attender_key, v_region_code, p_date, 1)
    ON CONFLICT (attender, region_code, code_date)
        DO UPDATE SET seq = oa_sign_company_code_counter.seq + 1
    RETURNING seq INTO seq_num;

    RETURN attender_key || v_region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
END;
$$ LANGUAGE plpgsql;
-- ============================================
-- 057_AddSignFormDateColumn.sql
-- 签呈表增加 form_date 列，用于业务日期查询和排序
-- ============================================

-- 1. 增加业务日期列
ALTER TABLE oa_sign_form ADD COLUMN IF NOT EXISTS form_date DATE;

COMMENT ON COLUMN oa_sign_form.form_date IS '业务日期（取自content_data->>date）';

-- 2. 从现有 content_data 回填数据
UPDATE oa_sign_form
SET form_date = (content_data::jsonb->>'date')::DATE
WHERE (content_data::jsonb->>'date') IS NOT NULL
  AND (content_data::jsonb->>'date') != ''
  AND form_date IS NULL;

-- 3. 添加索引
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_form_date ON oa_sign_form(form_date DESC);
-- ============================================
-- 058_AddSignFormAttachment.sql
-- 签呈审批附件表 — 存储审批结果图片/PDF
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
COMMENT ON COLUMN oa_sign_form_attachment.file_type    IS 'MIME类型';
COMMENT ON COLUMN oa_sign_form_attachment.file_size    IS '文件大小(字节)';
COMMENT ON COLUMN oa_sign_form_attachment.file_data    IS '文件二进制数据';
COMMENT ON COLUMN oa_sign_form_attachment.uploaded_by  IS '上传人ID';

CREATE INDEX IF NOT EXISTS idx_oa_attachment_sign_form_id ON oa_sign_form_attachment(sign_form_id);

-- ========== 签呈编号计数器（原 027 迁移并入） ==========
-- 签呈单号计数器表（no_date 维度原子自增）
CREATE TABLE IF NOT EXISTS oa_sign_form_no_counter (
    no_date DATE PRIMARY KEY,
    seq     INT NOT NULL DEFAULT 0
);

-- 存量回填：从既有签呈单号提取当日最大序号（新库无数据时 0 行，无害）
INSERT INTO oa_sign_form_no_counter (no_date, seq)
SELECT CURRENT_DATE, COALESCE(MAX(CAST(SUBSTRING(form_no FROM 10 FOR 4) AS INTEGER)), 0)
FROM oa_sign_form
WHERE form_no LIKE 'QC' || to_char(CURRENT_DATE, 'YYYYMMDD') || '%' AND is_deleted = FALSE
ON CONFLICT (no_date) DO NOTHING;

-- 签呈单号生成函数（并发安全，原子自增）
CREATE OR REPLACE FUNCTION generate_oa_sign_form_no()
RETURNS TEXT AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    INSERT INTO oa_sign_form_no_counter (no_date, seq)
    VALUES (CURRENT_DATE, 1)
    ON CONFLICT (no_date) DO UPDATE SET seq = oa_sign_form_no_counter.seq + 1
    RETURNING seq INTO seq_num;
    RETURN 'QC' || today_date || LPAD(seq_num::TEXT, 4, '0');
END;
$$ LANGUAGE plpgsql;

-- 公司编码计数器表（业务员+地区+日期 维度原子自增）
CREATE TABLE IF NOT EXISTS oa_sign_company_code_counter (
    attender    TEXT   NOT NULL,
    region_code CHAR(1) NOT NULL,
    code_date   DATE   NOT NULL,
    seq         INT    NOT NULL DEFAULT 0,
    PRIMARY KEY (attender, region_code, code_date)
);

-- 存量回填：按业务员+地区+日期维度取当日最大值（新库无数据时 0 行，无害）
INSERT INTO oa_sign_company_code_counter (attender, region_code, code_date, seq)
SELECT COALESCE(LEFT(company_code, LENGTH(company_code) - 11), '未知'),
       CASE WHEN company_code LIKE '%.J%' OR company_code ~ 'J[0-9]{8}[0-9]{2}$' THEN 'J' ELSE 'W' END,
       COALESCE(to_date(SUBSTRING(company_code FROM LENGTH(company_code) - 9 FOR 8), 'YYYYMMDD'), CURRENT_DATE),
       COALESCE(MAX(CAST(RIGHT(company_code, 2) AS INTEGER)), 0)
FROM oa_sign_form
WHERE company_code IS NOT NULL AND company_code <> '' AND is_deleted = FALSE
GROUP BY 1, 2, 3
ON CONFLICT (attender, region_code, code_date) DO NOTHING;

-- 公司编码生成函数（M9 版，4 参数；p_region 优先于 p_customer_info 判断 J/W）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT);
CREATE OR REPLACE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT, p_region TEXT DEFAULT '', p_date DATE DEFAULT CURRENT_DATE)
RETURNS TEXT AS $$
DECLARE
    v_region_code TEXT;
    today_date TEXT;
    seq_num INT;
    attender_key TEXT;
BEGIN
    IF p_region IS NOT NULL AND p_region != '' THEN
        IF p_region LIKE '%济南%' THEN
            v_region_code := 'J';
        ELSE
            v_region_code := 'W';
        END IF;
    ELSIF p_customer_info LIKE '%济南%' THEN
        v_region_code := 'J';
    ELSE
        v_region_code := 'W';
    END IF;

    today_date := to_char(p_date, 'YYYYMMDD');
    attender_key := COALESCE(p_attender, '未知');

    INSERT INTO oa_sign_company_code_counter (attender, region_code, code_date, seq)
    VALUES (attender_key, v_region_code, p_date, 1)
    ON CONFLICT (attender, region_code, code_date)
        DO UPDATE SET seq = oa_sign_company_code_counter.seq + 1
    RETURNING seq INTO seq_num;

    RETURN attender_key || v_region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
END;
$$ LANGUAGE plpgsql;
