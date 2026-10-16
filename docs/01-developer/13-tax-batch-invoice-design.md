# 批量开票功能实施方案（tax-batch-invoice）

> 状态：设计方案（待评审）
> 关联决策：29 项设计树共识（Q1-Q29），详见会话记录
> 目标：把 `tests/tax/发货单_批量开票模板.xlsm` 的 VBA 手工流程（未开票发货单 → 勾选 → 调用 U8 SP 生成开票数据 → 导出金税导入模板）迁移为 EAMS2026 系统内功能。

---

## 1. 总体架构

```
┌─────────────────────────────────────────────────────────────┐
│ EAMS2026.Web（Vue3）                                          │
│  TaxDispatch.vue（合并：勾选+生成+导出+颜色警示）                │
│  TaxTemplate.vue（模板上传/映射/版本）                          │
│  TaxBaseData.vue（客户开票信息/商品税收编码 维护+Excel导入）       │
└───────────────┬─────────────────────────────────────────────┘
                │ REST
┌───────────────▼─────────────────────────────────────────────┐
│ EAMS2026.Api / Application / Infrastructure                  │
│  TaxBatchInvoiceController/Service/Repository（新增）          │
│  TaxInvoiceController.QueryDispatchForTax（增强日期范围）        │
│  权限：erp_tax:batch-invoice（新增）                           │
└───────┬──────────────────────────────┬──────────────────────┘
        │ ① 实时查询未开票发货单          │ ③ 写勾选明细中间表 + 调用 SP
        ▼                              ▼
┌───────────────┐            ┌──────────────────────────────┐
│ PostgreSQL     │            │ U8 SQL Server (u8srv)         │
│ eams2026 主库   │            │  ufdata_008_2026：            │
│  erp_tax_batch │◄─同步/维护─ │   dflview_taxBeforeCheck_     │
│  erp_tax_batch_detail│      │     Dispatch（未开票视图，      │
│  erp_tax_batch_result     │  │     日期范围参数化改造）       │
│  erp_tax_template(+map)   │  │   tax_CheckingLog（中间表，    │
│  tax_goods_tax_code       │  │     重建到本库，按 checkTime   │
│  tax_customer_info        │  │     区分批次，保留 N 天）      │
└───────────────┘            │   dflproc_taxGenerateTaxInvoiceData│
                             │     （改造：加 @checkTime 参数）   │
                             └──────────────────────────────┘
```

核心边界（Q10/Q14/Q25）：
- **本功能不向 U8 回写任何数据**（不写 cDefine12、不写核销字段）；
- `cDefine12`（已开票标记）仍由本模块现有**核销处理**（`UpdateDispatchTaxNoAsync`）回写，两流程职责分离；
- 与核销模块**不联动**（25B 联动仅保留为讨论项，暂不实施）。

---

## 2. 数据库设计

### 2.1 EAMS PostgreSQL（eams2026）新增表

```sql
-- ============ 008 批量开票批次主表 ============
CREATE TABLE IF NOT EXISTS erp_tax_batch (
    id            BIGSERIAL       PRIMARY KEY,
    check_time    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),  -- 批次标识（点击"生成"时取当前时间，语义同原 checkTime）
    batch_no      VARCHAR(32)     NOT NULL,               -- 可读批次号 yyyyMMddHHmmss
    date_from     DATE,                                   -- 查询范围快照
    date_to       DATE,
    total_count   INT             NOT NULL DEFAULT 0,     -- 勾选明细行数
    result_count  INT             NOT NULL DEFAULT 0,     -- SP 生成结果行数
    zk_warn_count INT             NOT NULL DEFAULT 0,     -- 折扣质疑行数（存货分类=0002 且金额>0）
    status        VARCHAR(20)     NOT NULL DEFAULT 'GENERATED',  -- GENERATED/EXPORTED
    created_by    BIGINT          NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

-- ============ 009 批次勾选明细（勾选时快照） ============
CREATE TABLE IF NOT EXISTS erp_tax_batch_detail (
    id          BIGSERIAL   PRIMARY KEY,
    batch_id    BIGINT      NOT NULL REFERENCES erp_tax_batch(id) ON DELETE CASCADE,
    idlsid      BIGINT      NOT NULL,                     -- U8 DispatchLists.AutoID（勾选最小粒度）
    cdlcode     VARCHAR(50) NOT NULL DEFAULT '',          -- 发货单号
    ddate       DATE,
    ccuscode    VARCHAR(50) NOT NULL DEFAULT '',
    ccusname    VARCHAR(200) NOT NULL DEFAULT '',
    cinvcode    VARCHAR(50) NOT NULL DEFAULT '',
    cinvname    VARCHAR(200) NOT NULL DEFAULT '',
    cinvstd     VARCHAR(100) NOT NULL DEFAULT '',
    quantity    NUMERIC(18,4),
    unit_price  NUMERIC(18,6),
    sum         NUMERIC(18,2),
    tax_rate    NUMERIC(10,4),
    cinvccode   VARCHAR(24) NOT NULL DEFAULT '',          -- 存货分类编码（0002=折扣）
    is_zk       BOOLEAN     NOT NULL DEFAULT FALSE,       -- 折扣质疑标记（cinvccode='0002' AND sum>0）
    memo        VARCHAR(500) NOT NULL DEFAULT '',
    UNIQUE (batch_id, idlsid)
);

-- ============ 010 批次生成结果（SP 多结果集落库，模板取数源） ============
CREATE TABLE IF NOT EXISTS erp_tax_batch_result (
    id          BIGSERIAL   PRIMARY KEY,
    batch_id    BIGINT      NOT NULL REFERENCES erp_tax_batch(id) ON DELETE CASCADE,
    result_set  INT         NOT NULL,                     -- 1=发票明细 2=发票基本信息 3=销售方信息（按 SP 实际结果集）
    row_no      INT         NOT NULL,                     -- 结果集内行号
    payload     JSONB       NOT NULL,                     -- 整行列名->值（列名即 SP 输出列，供模板映射取数）
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============ 011 金税导入模板版本 ============
CREATE TABLE IF NOT EXISTS erp_tax_template (
    id          BIGSERIAL   PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    version_no  VARCHAR(20)  NOT NULL,                    -- 模板版本号（同模板重新上传递增）
    file_name   VARCHAR(200) NOT NULL,                    -- 原文件名
    sheet_count INT          NOT NULL DEFAULT 1,
    active      BOOLEAN      NOT NULL DEFAULT TRUE,       -- 当前生效版本
    created_by  BIGINT       NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

-- ============ 012 模板列映射（模板列 -> SP 结果集字段） ============
CREATE TABLE IF NOT EXISTS erp_tax_template_column_map (
    id               BIGSERIAL   PRIMARY KEY,
    template_id      BIGINT      NOT NULL REFERENCES erp_tax_template(id) ON DELETE CASCADE,
    sheet_index      INT         NOT NULL DEFAULT 1,      -- 模板 sheet 序号
    template_col     VARCHAR(100) NOT NULL,               -- 模板表头文本
    template_col_idx INT         NOT NULL,                -- 模板列位置
    result_set       INT,                                 -- 对应 SP 结果集（NULL=未映射）
    source_field     VARCHAR(100),                        -- 对应 SP 输出列名（NULL=未映射）
    map_status       VARCHAR(10) NOT NULL DEFAULT 'AUTO', -- AUTO/MANUAL
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (template_id, sheet_index, template_col_idx)
);

-- ============ 013 字段字典（SP 输出列 -> 语义，供自动映射） ============
CREATE TABLE IF NOT EXISTS erp_tax_field_dict (
    id          BIGSERIAL   PRIMARY KEY,
    result_set  INT         NOT NULL,
    field_name  VARCHAR(100) NOT NULL,
    label       VARCHAR(100) NOT NULL DEFAULT '',
    UNIQUE (result_set, field_name)
);

-- ============ 014 迁移的辅助表（原 ufdata_008） ============
-- 商品税收编码（原 tax_GoodsTaxCode）
CREATE TABLE IF NOT EXISTS tax_goods_tax_code (
    cinvccode      VARCHAR(24) PRIMARY KEY,
    cinvcname      VARCHAR(200) NOT NULL DEFAULT '',
    goods_tax_code VARCHAR(40)  NOT NULL DEFAULT ''
);
-- 客户开票信息（原 tax_CustomerInfo）
CREATE TABLE IF NOT EXISTS tax_customer_info (
    autoid                SERIAL PRIMARY KEY,
    customer_name         VARCHAR(510) NOT NULL DEFAULT '',
    taxpayer_id           VARCHAR(510) NOT NULL DEFAULT '',
    short_code            INT,
    address               VARCHAR(510) NOT NULL DEFAULT '',
    phone                 VARCHAR(510) NOT NULL DEFAULT '',
    bank_name             VARCHAR(510) NOT NULL DEFAULT '',
    bank_account_number   VARCHAR(510) NOT NULL DEFAULT '',
    email                 VARCHAR(510) NOT NULL DEFAULT '',
    is_default_address    VARCHAR(510) NOT NULL DEFAULT '',
    customer_category_name VARCHAR(510) NOT NULL DEFAULT ''
);
-- 索引
CREATE INDEX IF NOT EXISTS idx_tax_batch_detail_batch ON erp_tax_batch_detail(batch_id);
CREATE INDEX IF NOT EXISTS idx_tax_batch_result_batch  ON erp_tax_batch_result(batch_id, result_set);
```

### 2.2 U8 侧改造（u8srv）——分两阶段

**① 勾选明细写入（Q11 最终确认，两阶段）**：
- **开发阶段**：EAMS 生成时把本批勾选明细写入**现网 `ufdata_008.dbo.tax_CheckingLog`**（`checkTime`=本批批次时间，与原 xlsm 手工流程共用一张表、按 checkTime 区分批次互不干扰）；SP 表引用保持 `ufdata_008.dbo.tax_CheckingLog` 不变。
- **生产阶段**：在 u8srv 本库（ufdata_008_2026）生成**临时表 `tax_CheckingLog`**（结构对齐原 ufdata_008 版本）；SP 表引用由 `ufdata_008.dbo.tax_CheckingLog` 改为**本库 `dbo.tax_CheckingLog`**；EAMS 生成时写入本库临时表。
- 清理策略：EAMS 按自己写入的 checkTime 批次定期清理（保留最近 N 天，建议 30 天），不动原手工批次。

**② 视图改造（Q16 日期范围）**：`dflview_taxBeforeCheck_Dispatch` 现硬编码当月。方案：新建**内联表值函数** `dflfn_taxBeforeCheck_Dispatch(@dateFrom DATE = NULL, @dateTo DATE = NULL)` 承载参数化逻辑（NULL=当月第一天/下月第一天，与原视图行为一致），视图本体改为 `SELECT * FROM dflfn_taxBeforeCheck_Dispatch(NULL, NULL)`——列不变、未传参时结果与现状完全一致；EAMS 查询时直接调函数并传入日期范围。

**③ 存储过程改造（Q11 最终确认）**：`dflproc_taxGenerateTaxInvoiceData` **仅新增 `@checkTime DATETIME = NULL` 参数**：NULL 时回退取 `tax_CheckingLog` 最大 checkTime（现状行为），非 NULL 时使用传入的本批批次时间；金额汇总/折扣分摊/折扣>25% 标记/普票专票判断/`memo_fhd` 逻辑零改动。表引用按阶段（见①）：开发=`ufdata_008.dbo.tax_CheckingLog`，生产=本库 `dbo.tax_CheckingLog`。

> **生产库 dfl* 对象年结约定**：`dflview_taxBeforeCheck_Dispatch` / `dflfn_taxBeforeCheck_Dispatch` / `dflproc_taxGenerateTaxInvoiceData` / `tax_CheckingLog` 均为**自研对象（非 U8 原版）**，每年 U8 年结转后须在新年度库手动重建（阶段 1 脚本）。
> 基础数据定时修复 SP（`dflproc_taxRepairBaseData` 等，见 `scripts/tax-repair-u8-sqlserver2005.sql`）**不建在生产库**，全部放在**辅助库 `ufdata_008`**（跨年度存活）：生产库名经辅助库 `tax_RepairConfig` 配置，年结只需 `UPDATE tax_RepairConfig` 指向新年度库 + 新库授权，计划任务与 SP 本身不动——生产库由此保持零自研修复对象。

---

## 3. 后端 API 设计（新增 TaxBatchInvoiceController）

路由前缀：`api/erp/tax-invoice/batch`（挂税票模块下），权限 `[Authorize]` + 特性 `[RequirePermission("erp_tax:batch-invoice:*")]`（Q23）。

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `dispatch-for-tax`（现有，增强） | 未开票发货单查询；`TaxDispatchQueryParam` 增加日期默认当月、返回 36 列视图字段 |
| GET | `batch/generated-idsls?dateFrom=&dateTo=` | 已生成批次的 idlsid 集合（供前端颜色警示，Q21B/Q26A） |
| POST | `batch/create` | 创建批次：入参 `{ dateFrom, dateTo, items:[{idlsid,cdlcode,...}] }` → 写 `erp_tax_batch` + `erp_tax_batch_detail`，返回 batchId |
| POST | `batch/{id}/generate` | 执行生成（核心）：① EAMS 事务内把本批明细写入 U8 中间表 `tax_CheckingLog`（checkTime=批次时间）；② 调用 SP `dflproc_taxGenerateTaxInvoiceData @checkTime`；③ 遍历结果集写入 `erp_tax_batch_result`；④ 更新批次 result_count/zk_warn_count；任一步失败整体回滚（Q29） |
| GET | `batch/{id}` | 批次详情：主表 + 勾选明细 + 生成结果（按 result_set 分组） |
| GET | `batch/list?page=&pageSize=` | 批次历史列表（分页） |
| POST | `batch/{id}/export` | 按所选模板版本导出 xlsx（入参 templateId），列按模板映射取 `erp_tax_batch_result.payload` |
| POST | `template/upload` | 上传模板 xlsx（multipart）+ 自动映射：读表头 → 匹配 `erp_tax_field_dict` → 生成映射草案（AUTO），返回供人工核对 |
| POST | `template/{id}/mapping/save` | 保存人工核对后的列映射（MANUAL 覆盖） |
| GET | `template/list` | 模板版本列表（含生效版本） |
| POST | `template/{id}/activate` | 切换生效模板版本 |
| GET/POST | `base-data/customer`、`base-data/goods-tax-code` | 开票基础数据维护（Q15）：列表/增删改 + `POST base-data/import`（Excel 批量导入，含模板下载） |

### 3.1 关键接口入参/出参（新增 DTO）

```csharp
public class TaxBatchCreateRequest
{
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public List<TaxBatchItemDto> Items { get; set; } = new();
}
public class TaxBatchItemDto
{
    public long Idlsid { get; set; }
    public string Cdlcode { get; set; } = "";
    public string Cinvccode { get; set; } = "";   // 用于折扣质疑判断
    public decimal? Sum { get; set; }
    // ...其余快照字段
}
public class TaxBatchGenerateResult
{
    public long BatchId { get; set; }
    public int ResultCount { get; set; }
    public int ZkWarnCount { get; set; }
}
```

### 3.2 Excel 导出实现要点

- 用现有 Excel 依赖（NPOI/EPPlus，按项目现状选型）生成 xlsx；
- 输出按模板映射：`template_col`（表头）→ `erp_tax_batch_result.payload[source_field]`，未映射列留空或告警；
- 文件名：`开票模板_{batch_no}.xlsx`（Q17）。

---

## 4. 前端页面改动清单

### 4.1 TaxDispatch.vue（合并批量开票，Q20B）

1. 查询区：保留发货日期/客户名称/联系人；**开票状态固定"未开票"**（本页即未开票勾选页）；日期默认当月可拉历史（Q16B）；
2. 列表新增列：`勾选`（多选 checkbox，粒度=明细行 idlsid）；
3. 行着色（Q21B/Q26A）：
   - **已生成过**的行（idlsid ∈ `batch/generated-idsls`）→ 黄底 + 列尾"已生成"标记（警示不阻断，仍可勾选）；
   - **折扣质疑**行（cinvccode='0002' 且 sum>0）→ 黄底 + "折扣质疑"提示（Q19A）；
4. 顶部按钮：`生成开票模板` → 弹确认框（列出勾选行数、折扣质疑数）→ `batch/create` + `batch/generate`；
5. 生成成功 → 跳转/打开批次结果视图（含"导出 Excel"按钮，选模板版本）。

### 4.2 TaxTemplate.vue（新页面，Q7/Q12/Q24/Q28）

- 上传模板 xlsx → 展示表头 + 自动映射结果（模板列 ↔ 字段字典列）；
- 人工下拉调整映射 → 保存（MANUAL）；
- 模板版本列表（版本号、生效切换、历史查看）。

### 4.3 TaxBaseData.vue（新页面，Q15）

- 两个 tab：客户开票信息（tax_customer_info）/ 商品税收编码（tax_goods_tax_code）；
- 手工增删改 + Excel 批量导入（下载模板 → 上传校验 → 导入结果反馈）。

### 4.4 菜单/权限（Q23）

- 菜单：税票管理 → 增加"批量开票"（合并进未开票发货单页，菜单可复用 `/erp/tax-dispatch`）；
- 权限点新增：`erp_tax:batch-invoice`（含 `:generate` / `:export` / `:template` / `:base-data` 子权限），迁移脚本写入 `sys_permissions` + 角色授权。

---

## 5. 数据迁移方案（ufdata_008 → eams2026）

1. **一次性迁移脚本**（`scripts/tax-data-sync.ps1 -Mode base`）：从 `ufdata_008.dbo.tax_GoodsTaxCode`、`tax_CustomerInfo` 全量导出 → 导入 `tax_goods_tax_code`、`tax_customer_info`；
2. **后续维护**（Q5A）：由 TaxBaseData.vue 页面手工维护或 Excel 导入（**不做 U8 定时同步**——按用户决策 5A"手动维护或从 excel 导入"）；
3. 勾选记录（tax_CheckingLog）：EAMS 侧用 `erp_tax_batch` 体系自建（Q4B），不再依赖原 ufdata_008 表；U8 侧仅保留中间表供 SP 读取（Q11A），按批次保留最近 N 天（建议 30 天）由清理任务删除（Q29A）。

---

## 6. 实施顺序与风险

| 阶段 | 内容 | 依赖 |
|---|---|---|
| 1 | U8 侧：视图去硬编码日期、中间表建表、SP 加 @checkTime（含回归验证 SP 输出不变） | 需 U8 维护窗口 |
| 2 | eams2026：新增 8 张表 + 字段字典初始化（从 SP 结果集列抽取）+ 权限点 | 阶段 1 |
| 3 | 后端：DTO/仓储/服务/控制器（查询、批次、生成、导出、模板、基础数据） | 阶段 2 |
| 4 | 前端：TaxDispatch 增强 + TaxTemplate + TaxBaseData + 路由菜单权限 | 阶段 3 |
| 5 | 基础数据一次性迁移 + 联调（真实 xlsx 勾选→生成→导出→金税导入验证） | 全部 |

**风险与对策**：
- SP 改动风险：加参/换表后输出列变化 → 阶段 1 用现网同批数据做结果集 diff；
- 视图日期改造影响既有查询 → 保持视图列不变，仅放宽日期条件；
- 中间表与 EAMS 批次一致性 → `generate` 全流程单事务 + 失败回滚（Q29A）；
- 模板改版列增删（Q7）→ 模板版本化 + 映射存库，改版重传即可，不碰代码；
- 与核销回写 U8 的关系（本方案不回写）→ 无冲突（Q14）。

---

## 7. 遗留讨论项（暂不实施）

- Q25B：批量开票与发票导入/核销的联动（生成后标"待开票"、导入自动关联）——方向已认可，细节待本方案落地后再展开。
