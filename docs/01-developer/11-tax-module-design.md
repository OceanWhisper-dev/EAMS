# 金税平台模块设计文档

> **文档版本**: v0.1 | **项目版本**: v0.8.26289.08010+ | **更新日期**: 2026-07-07

---

## 1. 概述

### 1.1 背景

将原有 WinForms 税票查询系统（`Project_to_be_Imported/taxViewCoding/`）完整迁移至 EAMS2026 项目，作为 B/S 架构的 Web 模块，复用现有 ASP.NET Core 8 + Vue 3 技术栈。

### 1.2 模块定位

```
财务管理 ─┬─ 金税平台 ─┬─ 导入税票
          │            ├─ 税票发货核销
          │            ├─ 税票查询
          │            └─ 税票生成 (下一版)
```

- **英文名**: Golden Tax Platform / Tax Module
- **表前缀**: `tax_`
- **API 前缀**: `/api/tax/`
- **前端路由前缀**: `/tax/`
- **权限前缀**: `tax:`
- **C# 命名空间**: `EAMS2026.Domain.Entities.Tax`

### 1.3 功能范围（核心优先）

| 功能 | 优先级 | 说明 |
|------|--------|------|
| 导入税票 | P0 | 上传数电票平台导出的 XLSX，解析并存储 |
| 税票查询 | P0 | 按条件查询已导入的税票，展示明细 |
| 备注解析与ERP关联 | P0 | 自动解析发票备注中的 ERP 编码（F/D/T） |
| 自动核销 | P0 | 金额比对，一致时自动核销 |
| 手工核销 | P0 | 人工选择候选、确认核销 |
| 歧义匹配人工选择 | P0 | 多条候选时的人工确认界面 |
| 未开票发货单查询 | P1 | 查询 ERP 中未开票的发货单 |
| 核销日志审计 | P0 | 记录每一次核销操作 |
| 税票生成 | P2 | 批量生成开票数据（下一版） |

---

## 2. 原系统 Bug 分析与修复

### 2.1 Bug 场景

原系统 `BLLtaxInvoice.cs` 中，核销匹配使用以下逻辑：

```csharp
// fillTaxRefErpModel (line 170)
var lstDL = dalErpDispatch.Filter(string.Format("cdlcode like '%{0}'", codeNum));

// autoVerification (line 431)
mains.AddRange(dalErpDispatch.Filter(string.Format("cdlcode like '%{0}'", dlc)));
```

此查询按尾号后缀匹配 U8 单据编码。`LIKE '%{codeNum}'` 语法本身正确（U8 标准做法），但当 ERP 中存在如 `DP20260600001` 和 `DZ20260600001` 这类**前缀不同但尾号相同的单据**时，一次查询会返回多条记录。

**原代码缺陷**：匹配到多条时未做去重或待确认处理，把所有候选都加入核销流程，导致：
- 金额汇总时误加无关单据的金额
- 核销比对失败或核销到错误的单据
- 写回 ERP 自定义字段时污染了不应核销的单据

### 2.2 修复方案

```
匹配到唯一 1 条 → 正常自动核销流程
匹配到 0 条   → 记录日志，标记"待处理"
匹配到 >1 条  → 全部写入 erp_link (is_ambiguous=true)
               → 跳过自动核销，标记"待人工选择"
               → 用户从候选列表中选择正确的 → 执行核销
```

### 2.3 核销完整流程图

```
导入 XLSX
    ↓
解析发票主表+明细
    ↓
解析备注中的编码 (F/D/T)
    ↓
ERP 查询: cdlcode LIKE '%{codeNum}'
    ↓
┌─ 匹配 0 条 ──→ 记录核销日志(match_failed) → 标记"待处理"
│
├─ 匹配 1 条 ──→ 写入 erp_link (is_ambiguous=false)
│                  → 自动金额比对
│                    ├─ 一致 → 自动核销 ✅
│                    └─ 不一致 → 标记"待处理"
│
└─ 匹配 >1 条 ──→ 全部候选写入 erp_link (is_ambiguous=true)
                   → 记录核销日志(pending_review)，保存候选快照
                   → 前端显示"待人工选择"列表
                     ↓
                   用户查看候选列表，选择正确的单据
                     ↓
                   写入核销日志(manual_select)
                   更新 erp_link (选中 is_ambiguous=false, 其他废弃)
                   执行核销
```

---

## 3. 数据库表设计

### 3.1 建表规范

- 表名：`snake_case`，以 `tax_` 为前缀
- 字段名：`snake_case`
- 主键：`id BIGSERIAL PRIMARY KEY`
- 审计字段：`created_at` / `created_by` / `updated_at` / `updated_by` / `is_deleted`
- 外键：`{引用表单数}_id`
- 索引：`idx_{表名}_{字段}`
- 注释：每条 SQL 必须包含 `COMMENT ON TABLE/COLUMN`

### 3.2 表总览

| # | 表名 | 中文名 | 替代原系统 | 说明 |
|---|------|--------|-----------|------|
| 1 | `tax_invoice` | 税票主表 | `TaxBillMain` | 数电票发票头信息 |
| 2 | `tax_invoice_item` | 税票明细表 | `TaxBillDetails` | 发票行商品明细 |
| 3 | `tax_invoice_erp_link` | 税票-ERP关联表 | `TaxRefErp` | 发票与ERP单据的关联（含歧义候选） |
| 4 | `tax_verification` | 核销主表 | `TaxVerificationMain` | 核销操作头 |
| 5 | `tax_verification_item` | 核证明细表 | `TaxVerificationDetail` | 核销行级明细 |
| 6 | `tax_verification_log` | 核销日志表 | **(新增)** | 记录每一次核销操作审计 |
| 7 | `tax_import_log` | 导入日志表 | (新增) | 记录 XLSX 导入历史 |

### 3.3 tax_invoice — 税票主表

```sql
CREATE TABLE IF NOT EXISTS tax_invoice (
    id                  BIGSERIAL PRIMARY KEY,
    digital_invoice_no  VARCHAR(20) NOT NULL,            -- 数电票号码（20位）
    invoice_code        VARCHAR(20) NOT NULL DEFAULT '', -- 发票代码
    invoice_no          VARCHAR(20) NOT NULL DEFAULT '', -- 发票号码
    invoice_type        VARCHAR(20) NOT NULL DEFAULT '', -- 发票种类: 专票/普票/电子票
    issue_date          DATE NOT NULL,                   -- 开票日期
    buyer_name          VARCHAR(200) NOT NULL DEFAULT '',-- 购方名称
    buyer_tax_id        VARCHAR(30) NOT NULL DEFAULT '', -- 购方税号
    buyer_bank_account  VARCHAR(100) NOT NULL DEFAULT '',-- 购方银行账号
    buyer_address_phone VARCHAR(200) NOT NULL DEFAULT '',-- 购方地址电话
    seller_name         VARCHAR(200) NOT NULL DEFAULT '',-- 销方名称
    seller_tax_id       VARCHAR(30) NOT NULL DEFAULT '', -- 销方税号
    seller_bank_account VARCHAR(100) NOT NULL DEFAULT '',-- 销方银行账号
    seller_address_phone VARCHAR(200) NOT NULL DEFAULT '',-- 销方地址电话
    total_amount        DECIMAL(18,2),                   -- 合计金额（不含税）
    total_tax           DECIMAL(18,2),                   -- 合计税额
    total_with_tax      DECIMAL(18,2),                   -- 价税合计
    is_tax_inclusive    BOOLEAN NOT NULL DEFAULT FALSE,   -- 含税标志
    is_positive         BOOLEAN NOT NULL DEFAULT TRUE,    -- TRUE=正数发票 FALSE=红字发票
    is_void             BOOLEAN NOT NULL DEFAULT FALSE,   -- 作废标志
    remark              TEXT NOT NULL DEFAULT '',         -- 备注（含ERP发货单编码）
    issuer              VARCHAR(50) NOT NULL DEFAULT '',  -- 开票人
    reviewer            VARCHAR(50) NOT NULL DEFAULT '',  -- 复核人
    payee               VARCHAR(50) NOT NULL DEFAULT '',  -- 收款人
    source              VARCHAR(20) NOT NULL DEFAULT 'import', -- 来源: import/manual/sync
    risk_level          VARCHAR(10) NOT NULL DEFAULT '',  -- 风险等级
    invoice_status      VARCHAR(20) NOT NULL DEFAULT 'normal', -- 状态: normal/void/reversed
    product_code_version VARCHAR(20) NOT NULL DEFAULT '', -- 商品编码版本号
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_by          BIGINT NOT NULL DEFAULT 0,
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_by          BIGINT NOT NULL DEFAULT 0,
    is_deleted          BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE INDEX idx_tax_invoice_digital_no ON tax_invoice(digital_invoice_no);
CREATE INDEX idx_tax_invoice_issue_date ON tax_invoice(issue_date);
CREATE INDEX idx_tax_invoice_buyer_name ON tax_invoice(buyer_name);
CREATE INDEX idx_tax_invoice_is_deleted ON tax_invoice(is_deleted) WHERE is_deleted = FALSE;

COMMENT ON TABLE tax_invoice IS '税票主表 — 数电票发票头信息';
COMMENT ON COLUMN tax_invoice.digital_invoice_no IS '数电票号码，20位全国统一编码';
COMMENT ON COLUMN tax_invoice.invoice_type IS '发票种类：增值税专用发票/增值税普通发票/电子发票等';
COMMENT ON COLUMN tax_invoice.remark IS '备注信息，含 ERP 发货单号(F前缀)或红冲票号(T前缀)';
COMMENT ON COLUMN tax_invoice.is_positive IS 'TRUE=正数，FALSE=红字（负数）发票';
COMMENT ON COLUMN tax_invoice.source IS '发票来源：import=导入，manual=手工，sync=接口同步';
COMMENT ON COLUMN tax_invoice.invoice_status IS '发票状态：normal=正常，void=作废，reversed=已红冲';
```

### 3.4 tax_invoice_item — 税票明细表

```sql
CREATE TABLE IF NOT EXISTS tax_invoice_item (
    id                  BIGSERIAL PRIMARY KEY,
    invoice_id          BIGINT NOT NULL REFERENCES tax_invoice(id),
    line_no             INT NOT NULL DEFAULT 0,           -- 行号
    product_name        VARCHAR(200) NOT NULL DEFAULT '', -- 商品名称
    specification       VARCHAR(200) NOT NULL DEFAULT '', -- 规格型号
    unit                VARCHAR(20) NOT NULL DEFAULT '',  -- 计量单位
    quantity            DECIMAL(18,4),                    -- 数量
    unit_price          DECIMAL(18,6),                    -- 单价
    amount              DECIMAL(18,2),                    -- 金额
    tax_rate            DECIMAL(6,2),                     -- 税率(%)
    tax_amount          DECIMAL(18,2),                    -- 税额
    total_with_tax      DECIMAL(18,2),                    -- 价税合计
    product_code        VARCHAR(50) NOT NULL DEFAULT '',  -- 商品编码
    internal_product_code VARCHAR(50) NOT NULL DEFAULT '',-- 企业商品编码
    preferential_flag   INT NOT NULL DEFAULT 0,            -- 优惠政策标识
    zero_tax_flag       VARCHAR(10) NOT NULL DEFAULT '',  -- 零税率标识
    preferential_desc   TEXT NOT NULL DEFAULT '',         -- 优惠政策说明
    business_type       VARCHAR(50) NOT NULL DEFAULT '',  -- 特定业务类型
    digital_invoice_no  VARCHAR(20) NOT NULL DEFAULT ''   -- 数电票号码（冗余）
);

CREATE INDEX idx_tax_invoice_item_invoice_id ON tax_invoice_item(invoice_id);

COMMENT ON TABLE tax_invoice_item IS '税票明细表 — 发票行商品明细';
COMMENT ON COLUMN tax_invoice_item.unit_price IS '单价（不含税），保留6位小数';
COMMENT ON COLUMN tax_invoice_item.tax_rate IS '税率，如 13.00 表示13%';
COMMENT ON COLUMN tax_invoice_item.preferential_flag IS '优惠政策标识：0=无，1=免税，2=减税';
```

### 3.5 tax_invoice_erp_link — 税票-ERP关联表

```sql
CREATE TABLE IF NOT EXISTS tax_invoice_erp_link (
    id                    BIGSERIAL PRIMARY KEY,
    invoice_id            BIGINT NOT NULL REFERENCES tax_invoice(id),
    erp_vouch_type        VARCHAR(20) NOT NULL DEFAULT '',  -- 类型: F=发货单, D=订单, T=红冲
    erp_code              VARCHAR(50) NOT NULL DEFAULT '',  -- ERP编码（实际完整编码）
    erp_main_id           INT NOT NULL DEFAULT 0,           -- ERP主表ID
    erp_amount            DECIMAL(18,2),                    -- ERP金额
    erp_date              DATE,                             -- ERP日期
    erp_customer_name     VARCHAR(200) NOT NULL DEFAULT '', -- ERP客户名称
    erp_customer_short_name VARCHAR(100) NOT NULL DEFAULT '',-- ERP客户简称
    erp_customer_contact  VARCHAR(100) NOT NULL DEFAULT '', -- ERP联系人
    matched_text          VARCHAR(200) NOT NULL DEFAULT '', -- 原始匹配文本（从备注提取）
    match_method          VARCHAR(20) NOT NULL DEFAULT 'suffix', -- exact/suffix/manual
    is_ambiguous          BOOLEAN NOT NULL DEFAULT FALSE,    -- 歧义候选标记
    is_verified           BOOLEAN NOT NULL DEFAULT FALSE,    -- 已核销标记
    parsed_at             TIMESTAMPTZ                        -- 解析时间戳
);

CREATE INDEX idx_tax_erp_link_invoice_id ON tax_invoice_erp_link(invoice_id);
CREATE INDEX idx_tax_erp_link_erp_code ON tax_invoice_erp_link(erp_code);
CREATE INDEX idx_tax_erp_link_ambiguous ON tax_invoice_erp_link(invoice_id, is_ambiguous) WHERE is_ambiguous = TRUE;

COMMENT ON TABLE tax_invoice_erp_link IS '税票-ERP关联表 — 支持歧义候选管理';
COMMENT ON COLUMN tax_invoice_erp_link.erp_vouch_type IS 'F=发货单, D=销售订单(已废弃), T=红冲发票';
COMMENT ON COLUMN tax_invoice_erp_link.erp_code IS '实际匹配到的完整ERP编码，如 DP20260600001';
COMMENT ON COLUMN tax_invoice_erp_link.matched_text IS '从发票备注中提取的原始文本，如 F20260600001';
COMMENT ON COLUMN tax_invoice_erp_link.match_method IS 'exact=精确匹配, suffix=尾号匹配, manual=人工指定';
COMMENT ON COLUMN tax_invoice_erp_link.is_ambiguous IS 'TRUE=该记录是歧义候选之一，需用户确认后才核销';
COMMENT ON COLUMN tax_invoice_erp_link.is_verified IS 'TRUE=已核销到对应的ERP单据';
```

### 3.6 tax_verification — 核销主表

```sql
CREATE TABLE IF NOT EXISTS tax_verification (
    id                    BIGSERIAL PRIMARY KEY,
    source_invoice_id     BIGINT NOT NULL REFERENCES tax_invoice(id),
    source_invoice_no     VARCHAR(20) NOT NULL DEFAULT '',
    source_remark_code    VARCHAR(50) NOT NULL DEFAULT '',
    source_amount         DECIMAL(18,2),
    target_id             BIGINT,
    target_code           VARCHAR(50) NOT NULL DEFAULT '',
    target_amount         DECIMAL(18,2),
    target_vouch_type     VARCHAR(20) NOT NULL DEFAULT '', -- F/T
    verified_amount       DECIMAL(18,2),
    is_auto               BOOLEAN NOT NULL DEFAULT FALSE,
    remark                TEXT NOT NULL DEFAULT '',
    verified_by           BIGINT,
    verified_at           TIMESTAMPTZ
);

CREATE INDEX idx_tax_verification_source ON tax_verification(source_invoice_id);
CREATE INDEX idx_tax_verification_target ON tax_verification(target_code);

COMMENT ON TABLE tax_verification IS '核销主表 — 核销操作头信息';
COMMENT ON COLUMN tax_verification.target_vouch_type IS '目标单据类型: F=ERP发货单, T=冲红发票';
COMMENT ON COLUMN tax_verification.is_auto IS 'TRUE=系统自动匹配, FALSE=人工操作';
```

### 3.7 tax_verification_item — 核证明细表

```sql
CREATE TABLE IF NOT EXISTS tax_verification_item (
    id                    BIGSERIAL PRIMARY KEY,
    verification_id       BIGINT NOT NULL REFERENCES tax_verification(id),
    source_item_id        BIGINT,
    target_item_id        BIGINT,
    target_main_id        BIGINT,
    source_main_id        BIGINT,
    verified_quantity     DECIMAL(18,4),
    verified_date         DATE NOT NULL
);

CREATE INDEX idx_tax_verification_item_vid ON tax_verification_item(verification_id);

COMMENT ON TABLE tax_verification_item IS '核证明细表 — 核销行级明细';
COMMENT ON COLUMN tax_verification_item.source_item_id IS '来源明细ID，关联 tax_invoice_item.id';
COMMENT ON COLUMN tax_verification_item.target_item_id IS '目标明细ID，关联 ERP DispatchLists.IDLsID';
```

### 3.8 tax_verification_log — 核销日志表

```sql
CREATE TABLE IF NOT EXISTS tax_verification_log (
    id                BIGSERIAL PRIMARY KEY,
    invoice_id        BIGINT NOT NULL REFERENCES tax_invoice(id),
    operation_type    VARCHAR(20) NOT NULL,
    operation_desc    TEXT NOT NULL DEFAULT '',
    matched_text      VARCHAR(200) NOT NULL DEFAULT '',
    candidate_count   INT NOT NULL DEFAULT 0,
    candidates        TEXT NOT NULL DEFAULT '[]',       -- JSON 候选快照
    selected_code     VARCHAR(50) NOT NULL DEFAULT '',  -- 用户选择的编码
    verification_id   BIGINT,
    invoice_amount    DECIMAL(18,2),
    erp_amount        DECIMAL(18,2),
    result            VARCHAR(20) NOT NULL DEFAULT 'pending',
    error_detail      TEXT NOT NULL DEFAULT '',
    request_data      TEXT NOT NULL DEFAULT '{}',       -- JSON 请求快照
    response_data     TEXT NOT NULL DEFAULT '{}',       -- JSON 响应快照
    is_auto           BOOLEAN NOT NULL DEFAULT FALSE,
    operated_by       BIGINT,
    operated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_tax_verification_log_invoice ON tax_verification_log(invoice_id);
CREATE INDEX idx_tax_verification_log_op ON tax_verification_log(operation_type, operated_at);
CREATE INDEX idx_tax_verification_log_result ON tax_verification_log(result) WHERE result <> 'success';

COMMENT ON TABLE tax_verification_log IS '核销操作日志 — 记录每一次核销操作的完整上下文，用于审计追踪和问题排查';
COMMENT ON COLUMN tax_verification_log.operation_type IS 'auto_verify=自动核销, manual_verify=手工核销, manual_select=人工选择候选, undo_verify=撤销核销, match_failed=匹配失败';
COMMENT ON COLUMN tax_verification_log.candidate_count IS 'ERP匹配候选数：0=无匹配, 1=唯一匹配, >1=歧义匹配';
COMMENT ON COLUMN tax_verification_log.candidates IS '候选列表快照(JSON)，格式: [{"code":"DP20260600001","amount":10000,"type":"F"},...]';
COMMENT ON COLUMN tax_verification_log.selected_code IS '用户从歧义候选中选择的正确编码';
COMMENT ON COLUMN tax_verification_log.result IS 'success=核销成功, failed=金额不匹配, pending_review=歧义待选择, match_failed=无匹配';
COMMENT ON COLUMN tax_verification_log.request_data IS '请求上下文快照(JSON): 发票信息、解析结果等';
COMMENT ON COLUMN tax_verification_log.response_data IS '结果快照(JSON): 匹配到的ERP单据列表等';
```

### 3.9 tax_import_log — 导入日志表

```sql
CREATE TABLE IF NOT EXISTS tax_import_log (
    id              BIGSERIAL PRIMARY KEY,
    file_name       VARCHAR(200) NOT NULL DEFAULT '',
    file_size       BIGINT NOT NULL DEFAULT 0,
    invoice_count   INT NOT NULL DEFAULT 0,
    status          VARCHAR(20) NOT NULL DEFAULT 'pending', -- pending/success/partial/failed
    error_message   TEXT NOT NULL DEFAULT '',
    imported_by     BIGINT NOT NULL DEFAULT 0,
    imported_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE tax_import_log IS '导入日志表 — 记录 XLSX 导入历史';
COMMENT ON COLUMN tax_import_log.invoice_count IS '成功解析的发票数量';
COMMENT ON COLUMN tax_import_log.status IS 'pending=处理中, success=全部成功, partial=部分成功, failed=失败';
```

---

## 4. 命名规范速查表

### 4.1 中英文对照

| 中文 | C# Property | SQL Column |
|------|-------------|------------|
| 数电票号码 | `DigitalInvoiceNo` | `digital_invoice_no` |
| 发票代码 | `InvoiceCode` | `invoice_code` |
| 发票号码 | `InvoiceNo` | `invoice_no` |
| 发票种类 | `InvoiceType` | `invoice_type` |
| 开票日期 | `IssueDate` | `issue_date` |
| 购方名称 | `BuyerName` | `buyer_name` |
| 购方税号 | `BuyerTaxId` | `buyer_tax_id` |
| 销方名称 | `SellerName` | `seller_name` |
| 销方税号 | `SellerTaxId` | `seller_tax_id` |
| 合计金额 | `TotalAmount` | `total_amount` |
| 合计税额 | `TotalTax` | `total_tax` |
| 价税合计 | `TotalWithTax` | `total_with_tax` |
| 含税标志 | `IsTaxInclusive` | `is_tax_inclusive` |
| 正数发票 | `IsPositive` | `is_positive` |
| 作废标志 | `IsVoid` | `is_void` |
| 发票状态 | `InvoiceStatus` | `invoice_status` |
| 发票来源 | `Source` | `source` |
| 备注 | `Remark` | `remark` |
| 开票人 | `Issuer` | `issuer` |
| 复核人 | `Reviewer` | `reviewer` |
| 收款人 | `Payee` | `payee` |
| 商品名称 | `ProductName` | `product_name` |
| 规格型号 | `Specification` | `specification` |
| 计量单位 | `Unit` | `unit` |
| 数量 | `Quantity` | `quantity` |
| 单价 | `UnitPrice` | `unit_price` |
| 金额 | `Amount` | `amount` |
| 税率 | `TaxRate` | `tax_rate` |
| 税额 | `TaxAmount` | `tax_amount` |
| 商品编码 | `ProductCode` | `product_code` |
| 核销 | `IsVerified` | `is_verified` |
| 歧义候选 | `IsAmbiguous` | `is_ambiguous` |
| 原始匹配文本 | `MatchedText` | `matched_text` |
| 匹配方式 | `MatchMethod` | `match_method` |
| ERP单据类型 | `ErpVouchType` | `erp_vouch_type` |
| ERP单据编码 | `ErpCode` | `erp_code` |

### 4.2 C# 实体

| 命名空间 | 类名 | 对应表 |
|----------|------|--------|
| `EAMS2026.Domain.Entities.Tax` | `TaxInvoice` | `tax_invoice` |
| | `TaxInvoiceItem` | `tax_invoice_item` |
| | `TaxInvoiceErpLink` | `tax_invoice_erp_link` |
| | `TaxVerification` | `tax_verification` |
| | `TaxVerificationItem` | `tax_verification_item` |
| | `TaxVerificationLog` | `tax_verification_log` |
| | `TaxImportLog` | `tax_import_log` |

**继承规则**：
- 继承 `BaseEntity`：`TaxInvoice`、`TaxImportLog`
- 不继承（子表）：`TaxInvoiceItem`、`TaxInvoiceErpLink`、`TaxVerification`、`TaxVerificationItem`、`TaxVerificationLog`

### 4.3 API 路由

| 控制器 | 路由 | 方法 | 说明 |
|--------|------|------|------|
| `TaxInvoiceController` | `GET /api/tax/invoices` | 列表 | 分页查询 |
| | `GET /api/tax/invoices/{id}` | 详情 | 含明细+关联 |
| | `POST /api/tax/invoices/import` | 导入 | 上传XLSX |
| `TaxInvoiceErpLinkController` | `GET /api/tax/invoices/{id}/erp-links` | ERP关联列表 | |
| | `PUT /api/tax/erp-links/{id}/select` | 选择候选 | 歧义候选确认 |
| `TaxVerificationController` | `GET /api/tax/verifications` | 列表 | |
| | `GET /api/tax/verifications/pending` | 待处理列表 | 歧义+异常 |
| | `POST /api/tax/verifications/auto` | 自动核销 | |
| | `POST /api/tax/verifications/manual` | 手工核销 | |
| | `POST /api/tax/verifications/{id}/undo` | 撤销核销 | |
| `TaxDispatchController` | `GET /api/tax/dispatch/uninvoiced` | 未开票发货单 | |
| | `GET /api/tax/dispatch/{code}` | 发货单详情 | |
| `TaxImportLogController` | `GET /api/tax/import-logs` | 导入日志列表 | |
| `TaxVerificationLogController` | `GET /api/tax/verification-logs` | 核销日志查询 | |

### 4.4 前端路由

| 路径 | 名称 | 组件 | 标题 |
|------|------|------|------|
| `tax/invoices` | `TaxInvoiceList` | `@/views/tax/InvoiceList.vue` | 税票查询 |
| `tax/invoices/:id` | `TaxInvoiceDetail` | `@/views/tax/InvoiceDetail.vue` | 税票详情 |
| `tax/invoices/import` | `TaxInvoiceImport` | `@/views/tax/InvoiceImport.vue` | 导入税票 |
| `tax/verification` | `TaxVerification` | `@/views/tax/Verification.vue` | 税票发货核销 |
| `tax/verification/pending` | `TaxVerificationPending` | `@/views/tax/VerificationPending.vue` | 待处理核销 |
| `tax/verification/:id` | `TaxVerificationDetail` | `@/views/tax/VerificationDetail.vue` | 核销详情 |
| `tax/generate` | `TaxGenerate` | `@/views/tax/Generate.vue` | 税票生成 |

### 4.5 菜单结构

```html
<el-sub-menu index="/finance">
  <template #title>
    <el-icon><Money /></el-icon>
    <span>财务管理</span>
  </template>
  <el-sub-menu index="/finance/tax"
    v-if="hasAnyPermission(['tax:import','tax:verification','tax:query'])">
    <template #title>
      <el-icon><Coin /></el-icon>
      <span>金税平台</span>
    </template>
    <el-menu-item index="/tax/invoices/import"
      v-if="hasPermission('tax:import')">
      <el-icon><Upload /></el-icon><span>导入税票</span>
    </el-menu-item>
    <el-menu-item index="/tax/verification"
      v-if="hasPermission('tax:verification')">
      <el-icon><Link /></el-icon><span>税票发货核销</span>
    </el-menu-item>
    <el-menu-item index="/tax/invoices"
      v-if="hasPermission('tax:query')">
      <el-icon><Search /></el-icon><span>税票查询</span>
    </el-menu-item>
    <el-menu-item index="/tax/generate"
      v-if="hasPermission('tax:generate')">
      <el-icon><DocumentAdd /></el-icon><span>税票生成</span>
    </el-menu-item>
  </el-sub-menu>
</el-sub-menu>
```

### 4.6 权限编码

| 编码 | 名称 | 说明 |
|------|------|------|
| `tax:import` | 导入税票 | 上传 XLSX 解析 |
| `tax:verification` | 税票核销 | 自动/手工核销 + 歧义选择 |
| `tax:query` | 税票查询 | 查看税票列表和详情 |
| `tax:generate` | 税票生成 | 批量开票数据生成 (下一版) |
| `tax:dispatch` | 未开票查询 | 查看 ERP 未开票发货单 |

---

## 5. 迁移文件编号

> 编号规则：取 `src/EAMS2026.Infrastructure/Migrations/` 目录下当前最大编号 +1 起顺延，**不要硬编码**。
> 例如当前最大为 `050` 则从 `051` 开始；若实施时有其他迁移已占用，按实际顺序编号。

| 文件命名 | 内容 |
|----------|------|
| `{N}_TaxTables.sql` | 创建 7 张表 + 索引 + COMMENT |
| `{N+1}_TaxPermissions.sql` | 插入权限记录 + 默认角色授权 |
| `{N+2}_TaxViews.sql` | 创建视图 `v_tax_invoice` |

---

## 6. 架构集成

### 6.1 层级依赖

```
EAMS2026.Api/Controllers/Tax/
    ↓
EAMS2026.Application/Services/Tax/     (移植 BLL 逻辑)
    ↓
EAMS2026.Domain/Entities/Tax/           (7 个实体)
EAMS2026.Domain/Interfaces/             (仓储接口)
    ↓
EAMS2026.Infrastructure/Repositories/Tax/ (Dapper 实现)
EAMS2026.Infrastructure/Data/            (复用 ErpConnectionFactory)
```

### 6.2 ERP 集成

- 复用 `ErpConnectionFactory` + `SafeErpQueryAsync` 安全查询模式
- ERP 查询表：`DispatchList`（发货单主表）、`DispatchLists`（发货单子表）
- ERP 写回：核销后更新 `DispatchList.CDefine12`（税票号），走审计日志模式
- 跨库关联：PostgreSQL（税票）+ SQL Server（ERP）在应用层完成

### 6.3 Excel 导入

- 原系统 NPOI → 新系统使用 EAMS2026 已依赖的 EPPlus
- XLSX 解析业务规则保留，重写为 EPPlus 实现

### 6.4 前端

- 表格使用 VTable（已集成）
- 文件上传使用 Element Plus `el-upload`
- 条件筛选复用现有模式

---

## 7. 原系统文件对照

| 原文件 | 迁移后 | 说明 |
|--------|--------|------|
| `Storage/DbModels/taxModels/TaxBillMain.cs` | `Domain/Entities/Tax/TaxInvoice.cs` | 重命名+规范字段 |
| `Storage/DbModels/taxModels/TaxBillDetails.cs` | `Domain/Entities/Tax/TaxInvoiceItem.cs` | |
| `Storage/DbModels/taxModels/TaxRefErp.cs` | `Domain/Entities/Tax/TaxInvoiceErpLink.cs` | 增加歧义标记 |
| `Storage/DbModels/taxModels/TaxVerificationMain.cs` | `Domain/Entities/Tax/TaxVerification.cs` | |
| `Storage/DbModels/taxModels/TaxVerificationDetail.cs` | `Domain/Entities/Tax/TaxVerificationItem.cs` | |
| `Storage/DAL/APP/dalTaxInvoiceMain.cs` | `Infrastructure/Repositories/Tax/TaxInvoiceRepository.cs` | SqlSugar→Dapper |
| `Storage/DAL/APP/dalTaxRefErp.cs` | `Infrastructure/Repositories/Tax/TaxInvoiceErpLinkRepository.cs` | |
| `BLL/BLLtaxInvoice.cs` | `Application/Services/Tax/TaxInvoiceService.cs` | 移植业务逻辑 |
| `BLL/BLLXLS2Model.cs` | `Application/Services/Tax/TaxInvoiceImportService.cs` | NPOI→EPPlus |
| `BLL/BllErp.cs` | `Application/Services/Tax/TaxErpService.cs` | 复用ErpConnectionFactory |
| (无) | `Application/Services/Tax/TaxVerificationService.cs` | 核销+日志逻辑 |