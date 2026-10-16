# 发货签回 · 报表2《当日送货明细》实现方案

> 定位：在 **报表管理**（ERP 报表模块，`src/views/erp/report`）中实现，与《当日送货汇总》（报表1）同属“发货签回”报表组。
> 参照文件（ERP 截图 + 数据源）：
> - `tests/signback/当日送货明细/数据源.sql`
> - `tests/signback/当日送货明细/表头.png`
> - `tests/signback/当日送货明细/过滤条件.png`
> - `tests/signback/当日送货明细/报表.png`

---

## 1. 目标

在报表管理内创建 SQL 查询型报表 **《当日送货明细》**，数据来自 U8 自定义视图
`dflview_customReport_sendDetails`，按 日期/存货/地区 等条件过滤后，以明细行展示当日每一笔
送货的发货信息与存货明细。**纯明细、无分组、无小计**（与 `报表.png` 一致；数量可为负数，表示退货/冲红）。

---

## 2. 现有报表引擎机理（本方案依赖的事实）

报表是 **纯配置驱动** 的，无需新增后端/前端代码。核心链路：

1. 报表定义存于 `erp_rpt_*` 系列表（`erp_rpt_report` / `erp_rpt_field` / `erp_rpt_filter` / `erp_rpt_sort` …），
   由 报表管理 → 报表设计器（`ReportDesigner.vue`）维护，查看器（`ReportViewer.vue` / `useReportViewer.ts`）读取执行。
2. 执行时后端 `ReportService.ExecuteQueryInternal` 调用
   `BuildFilterConditions(sql, report.Filters, params)`（ReportService.cs:1290），把过滤条件
   **自动拼接** 到 SQL 已有 `where 1=1` 之后：
   - 触发器：`erp_rpt_filter.field_name` 与前端传入 `params[fieldName]` 匹配（大小写不敏感）；
   - 生成 `AND (field = @_bfN / >= / BETWEEN ... / IN ...)`，参数安全命名 `_bf0.._bfN`，Dapper 参数化，防注入）；
   - 送审前需通过 `ReportSqlEngine.ValidateSql`（仅允许 SELECT，写库关键词黑名单）。
3. 列标题/宽度/对齐/排序/汇总 由 `erp_rpt_field`（`field_title`、`width`、`align`、`summary_type` …）驱动；
   `iquantity` 设 `summary_type='sum'` 即可在查看器显示数量合计（含分页汇总 `totalSummary`）。
4. 过滤控件类型（`erp_rpt_filter.control_type`）取值：`input` / `select` / `date` / `daterange` / `number` /
   `salesperson`；`daterange` 值自动转 `between`（`BuildFilterConditions` 数组值兜底转 between）。
5. 数据源 `erp_rpt_datasource`：报表 `query_datasource` 指向其一 `name`；未命中回退主库（PostgreSQL）。
   访问 U8 查询必须配置一个 `db_type='sqlserver'` 数据源指向 U8 库（本项目 U8 库名形如 `ufdata_008`），
   `ErpConnectionFactory` 已负责 Linux FreeTDS/ODBC 兼容。

**结论：报表2 全部功能都在“报表管理”内，通过报表设计器配置即可完成，无代码改动。**

---
---

## 3. 前置条件（实施前必须确认）

| # | 前置项 | 说明 |
|---|--------|------|
| 1 | U8 视图存在 | `dflview_customReport_sendDetails` 需在 U8 SQL Server 库内存在（U8/DBA 维护，报表只读），列名须与 `数据源.sql` 一致；**重点核验“地区”列真实列名**（见 §4.3 注意事项）。 |
| 2 | U8 数据源 | 报表管理中已配置可连 U8 的 SQL Server 数据源（名称建议 `u8_erp` 或沿用现有 ERP 数据源名）。若不存在：报表管理 → 数据源管理 → 新增，`DbType=SQLServer`，填 U8 连接串并测试连接。 |
| 3 | 业务员数据权限 | 略（本报表为纯明细+自由过滤，不强依赖 salesperson 数据权限，见 §4.4）。 |

---

## 4. 报表配置设计

### 4.1 基本属性

| 属性 | 值 |
|------|----|
| 名称(name)/标题(title) | `当日送货明细` |
| 分类(category) | 与《当日送货汇总》同分类（报表管理下建议统一一个“发货签回”分类） |
| 查询类型(queryType) | `SQL` |
| 数据源(queryDatasource) | U8 SQL Server 数据源名（见 §3.2） |
| 状态(status) | 先 `draft` 预览，确认后 `published` |
| 数据权限范围(data scope) | `ALL`（本版本按自由过滤；如需按业务员行级控制再排期） |

### 4.2 SQL 语句（queryText）

```sql
SELECT stats, sender, cinvcode, senddate, cCusAbbName,
       cinvname, cinvstd, iquantity, cPersonName, cshipaddress,
       cmemo, ddate, cdcname
  FROM dflview_customReport_sendDetails
 WHERE 1 = 1
```

要点：
- `WHERE 1=1` 是 **有意保留** 的：过滤条件由引擎自动追加为 `AND (...)`，无需手写 `@param`
  （`AppendWhereClause` 把条件接在最后一个顶层 `WHERE` 之后）。
- 必须纯 `SELECT`、无 `--`/`/* */`/多余分号语句，通过 `ValidateSql` 校验。
- **`queryText` 不得写 `ORDER BY`**（与报表1同理）：引擎在对 SQL Server 分页时会把本 SQL 作为子查询执行 `SELECT COUNT(*) FROM (…本 SQL…) AS _count`，
  SQL Server 不允许在子查询/派生表中带 `ORDER BY`（除非加 `TOP`/`FOR XML`），否则报错
  *"除非另外还指定了 TOP 或 FOR XML，否则，ORDER BY 子句在视图、内联函数、派生表、子查询和公用表表达式中无效"*。
  排序统一交由 §4.6 的 `erp_rpt_sort`，由引擎 `BuildOrderByClause` 在外层正确追加（日志见 `[ExecuteRawSql] 应用排序: [stats] ASC, [cPersonName] ASC, [sender] ASC`）。
- **字段顺序以 `erp_rpt_field` 的 field_no 决定显示列序（见 §4.5），SQL 列序无需与显示一致。**

---
### 4.3 过滤条件（erp_rpt_filter）

> 依据 `过滤条件.png` 实测三项：**存货**、**地区**、**日期**，默认值为 日期=当月区间。

| fieldName | label | operator | controlType | 默认值 | 说明 |
|-----------|-------|----------|-------------|--------|------|
| `senddate` | 日期 | `between` | `daterange` | `[当月1日, 今天]`（或近7天，Viewer 快捷键） | 核心“当日”过滤，匹配送货日期 |
| `cinvcode` | 存货 | `contains` | `input` | 空 | 按存货编码模糊过滤（图例为空值） |
| `cdcname` | 地区 | `contains` | `input` | 空 | 按地区过滤（图例=济南市）；“地区”下拉需 `dataUrl` 提供可选值时再改 `select` |

> ⚠️ 地区列名：`数据源.sql` 用的是 **`cdcname`**（权威，视图 SELECT 即此列）。`表头.png` OCR 曾猜 `cdename`。
> 标准 U8 里 `cdcname` 常为“存货分类”语义，与“地区=济南市”含义冲突，因此 **上线前务必对视图
> `dflview_customReport_sendDetails` 做 `SELECT TOP 0 * FROM ...` 或查系统视图，核验该列真实名称与值域**
> （若该列实为区域/部门且真实名不叫 `cdcname`，改一处在 SQL 与该 filter 的 field_name 即可，引擎无感）。

### 4.4 业务员数据权限注意事项

- 本报表为明细报表，`cPersonName`（客户经理）仅作展示列，**不强依赖 salesperson 数据权限**。
- 若未来要按“客户经理”行级管理：`salesperson` 控件注入值是 **销售员编码（code）**，
  而本视图 `cPersonName` 存的是 **姓名**，直接映射会对不上；需后端把注入值映射到姓名（属后续项，默认不做）。
- 结论：本版做自由过滤 + 已发布即可访问，不启用 salesperson 行级数据权限。

---
### 4.5 报表字段/列（erp_rpt_field）

> 依据 `表头.png` + `报表.png` 实测 **13 列**，列序与中文标题定稿如下（field_no 从 1 递增）：

| field_no | fieldName | field_title | fieldType | width | align | isSortable | summaryType | 备注 |
|----------|-----------|-------------|-----------|-------|-------|-----------|-------------|------|
| 1 | `stats` | 状态 | string | 80 | center | true | (空) | 首列 |
| 2 | `sender` | 送货人 | string | 90 | left | true | (空) | |
| 3 | `cinvcode` | 存货编码 | string | 110 | left | true | (空) | |
| 4 | `senddate` | 送货日期 | date | 120 | center | true | (空) | |
| 5 | `cCusAbbName` | 客户简称 | string | 160 | left | true | (空) | |
| 6 | `cinvname` | 存货 | string | 200 | left | true | (空) | 存货名称 |
| 7 | `cinvstd` | 型号 | string | 150 | left | true | (空) | 规格型号 |
| 8 | `iquantity` | 数量 | number | 90 | right | true | (空，可选 `sum`) | 图例无合计，故默认空 |
| 9 | `cPersonName` | 客户经理 | string | 90 | left | true | (空) | |
| 10 | `cshipaddress` | 地址 | string | 220 | left | true | (空) | 发货地址 |
| 11 | `cmemo` | 备注 | string | 200 | left | true | (空) | |
| 12 | `ddate` | 发货日期 | date | 120 | center | true | (空) | 与 senddate 并存 |
| 13 | `cdcname` | 地区 | string | 120 | left | true | (空) | 见 §4.3 核验说明 |

> 汇总：`报表.png` 无合计/小计，故 `summaryType` 全空以对齐原样；若业务后续要数量合计，
> 仅把 `iquantity` 的 `summaryType='sum'` 即可（分页自动出现“本页汇总/总汇总”），引擎无需改动。

### 4.6 排序（erp_rpt_sort）

与 ERP `order by` 一致：`stats`(ASC)、`cPersonName`(ASC)、`sender`(ASC)。

---

## 4.7 实施交付物（种子数据脚本，已完成）

报表2 已按本方案**以种子脚本落库**（与报表1《当日送货汇总》同模式）：
`src/EAMS2026.Infrastructure/Migrations/basedata/ship_detail_report_data.sql`

要点：
- **报表 id=50002**（发货域，紧邻 50001 汇总）；**分类 id=8『销售-汇总表』**（与汇总同分类）；`query_datasource=erp_u871_currentYear`（复用既有 U8 SQL Server 数据源，无需新建）；`status=published`。
- SQL 列序 = `erp_rpt_field` 展示列序（§4.5）；`query_text` **不含** `ORDER BY`（原因见 §4.2），排序由 `erp_rpt_sort`(`stats, cPersonName, sender` ASC) 提供。
- `erp_rpt_field` 13 列、`erp_rpt_sort` 3 键、`erp_rpt_filter` 3 项（senddate 日期 + cinvcode 存货 + cdcname 地区）均幂等（先清后插/不存在才插）。
- 权限：`erp_rpt_permission` role 3 `view`（对齐「销售发货单 列表」report_id=2）。
- **执行**：`psql -h localhost -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/ship_detail_report_data.sql`，可重复执行；部署 docs 命令清单未强制登记本脚本（与报表1 seed 同样的处理约定）。

> **上线前唯一待人工核验项**：地区列真实列名（§4.3）。若 U8 视图 `dflview_customReport_sendDetails` 的该列不是 `cdcname`，仅改本脚本内 SQL 与 `erp_rpt_filter`.`field_name` 两处即可，引擎无感。

---

## 5. 实现步骤（在报表管理内完成）

1. **数据源**：确认/新增 U8 SQL Server 数据源，测试连接成功。
2. **新建报表**：报表管理 → 报表列表 → 新建，填 §4.1 基本属性与 §4.2 SQL，用“SQL 预览”执行验证取数成功且列结构正确。
3. **配置字段**：按 §4.5 填 13 个字段（field_title / width / align / summary_type 等），field_no 决定显示列序。
4. **配置过滤条件**：按 §4.3 新增 `senddate`(daterange) 为主过滤，`cinvcode`、`cdcname` 按需。
5. **配置排序**：§4.6。
6. **预览与核对**：对照 `表头.png`、`过滤条件.png`、`报表.png` 核对外观（列标题、列顺序、过滤项、汇总行为）。
7. **核验地区列**：对 `dflview_customReport_sendDetails` 确认“地区”列真实名称（§4.3），若与 `cdcname` 不符则调整 SQL 与 filter。
8. **发布与授权**：`published`，并通过报表权限给相关人员 `view` / `export` 授权；不建议全局公开。
9. **回归**：校验导出 Excel/CSV、排序、分页（`iquantity` 若开汇总则同时显示“本页汇总”与“总汇总”）。

---

## 6. 验证清单

- [ ] `SQL 预览` 返回 13 列、数据量同 U8 直查一致；
- [ ] 筛选 `senddate`（当日区间）结果正确，`BETWEEN` 生效；
- [ ] 存货/地区过滤生效且不破坏分页；
- [ ] （可选）`iquantity` 汇总行数值正确（本页 + 总汇总）；
- [ ] 导出 xlsx/csv 列顺序与 `表头.png` 一致（状态→送货人→存货编码→送货日期→客户简称→存货→型号→数量→客户经理→地址→备注→发货日期→地区）；
- [ ] 地区列真实名称已核验（§4.3），展示“济南市”等区域值正确；
- [ ] 非管理员只能看已发布报表、无未授权访问。

---

## 7. 已确认项 / 边界说明

以下依据截图 OCR 已定稿，若与实际 ERP 有出入仅需在报表设计器内调整，无需改动引擎：

1. **表头 13 列**：`状态 stats / 送货人 sender / 存货编码 cinvcode / 送货日期 senddate / 客户简称 cCusAbbName /
   存货 cinvname / 型号 cinvstd / 数量 iquantity / 客户经理 cPersonName / 地址 cshipaddress / 备注 cmemo /
   发货日期 ddate / 地区 cdcname`（列序见 §4.5）。
2. **过滤 3 项**：存货(cinvcode)、地区(cdcname)、日期(senddate，默认当月)。均自由过滤，可空。
3. **样式**：纯明细、无分组/无合计；数量可为负（退货/冲红）。
4. **地区列名**：`数据源.sql` 为 `cdcname`，为其权威来源；`表头.png` OCR 猜 `cdename`，两者不同——上线前核验视图真实列名（§4.3）。

> 该视图为 U8 只读自定义视图，配置文件层面的任何调整（改 SQL 列、字段、filter、排序）在报表设计器内即可完成。