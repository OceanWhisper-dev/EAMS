-- ============================================
-- 047_SignFormPrintTables.sql
-- 签呈打印模板 + 打印日志表
-- ============================================

-- 打印模板表
CREATE TABLE IF NOT EXISTS oa_print_template (
    id BIGSERIAL PRIMARY KEY,
    template_code VARCHAR(50) NOT NULL UNIQUE,
    template_name VARCHAR(200) NOT NULL,
    sign_form_type_code VARCHAR(50) NOT NULL REFERENCES oa_sign_form_template(template_code),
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
