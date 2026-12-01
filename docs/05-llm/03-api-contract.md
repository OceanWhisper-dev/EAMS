# API 契约

> 属于：05-llm | 类型：version-locked | 文档版本：v0.9.26325.002

---

## 通用约定

| 规则 | 说明 |
|------|------|
| 基础路径 | 见具体路由 |
| 认证 | JWT Bearer Token，Header: `Authorization: Bearer {token}` |
| 响应格式 | `{ success: bool, data?: T, message?: string }` |
| 成功状态码 | 200（含 data） |
| 失败状态码 | 400（`success: false` + `message`） |
| 时间格式 | ISO 8601: `yyyy-MM-ddTHH:mm:ss`（UTC） |
| 分页参数 | `?page=1&pageSize=20`（默认 pageSize=20） |
| 分页响应 | `{ items: T[], total: number, page: number, pageSize: number }` |

## 认证 API（`/api/auth`）

### POST /api/auth/login

```json
// Request
{ "username": "string", "password": "string" }
// Response
{ "success": true, "data": { "token": "string", "username": "string", "employeeName": "string?", "userId": 0, "roles": ["string"], "permissions": ["string"], "forceChangePassword": false } }
```

### GET /api/auth/profile

JWT Required

## 系统管理 API（`/api/{module}`）

CRUD 模式示例 — Department：

```json
// GET /api/department → 树形列表
// POST /api/department → 新增
{ "name": "string", "code": "string", "parentId": 0, "sortOrder": 0 }
// PUT /api/department/{id} → 编辑
{ "name": "string", "code": "string", "parentId": 0, "sortOrder": 0 }
// DELETE /api/department/{id} → 删除
```

## ERP VouchModify API（`/api/erp/vouch-modify`）

### GET /api/erp/vouch-modify/orders

Query: `cusCode, cusName, vouchCode, vouchDateFrom, vouchDateTo, page, pageSize`

### PUT /api/erp/vouch-modify/dispatch/customer/batch

```json
// Request (🆕 v0.5.2026.0730)
{ "dlids": [1,2,3], "newCusCode": "string", "newCusName": "string", "oldCusCode": "string?", "oldCusName": "string?" }
// Response
{ "success": true, "data": { "totalCount": 3, "successCount": 2, "failCount": 1, "failures": [{ "dlid": 2, "dlCode": "string", "errorMessage": "string" }] } }
```

## ERP Report API（`/api/erp/reports`）

### POST /api/erp/reports/{id}/execute

```json
// Request
{ "params": { "key": "value" } }
// Response
{ "success": true, "data": { "columns": [{ "key": "string", "title": "string" }], "rows": [{}], "total": 0 } }
```

### POST /api/erp/reports/{id}/export

Query: `format=excel`
Response: Excel 文件（`Content-Disposition: attachment`）

---

## ERP 税票 API（`/api/erp/tax-invoice`）

### POST /api/erp/tax-invoice/import
导入数电票（文件上传），返回导入结果（成功/失败明细）。权限：`erp_tax`。

### GET /api/erp/tax-invoice/invoices
税票列表（分页+过滤：发票号码/日期等）。权限：`erp_tax`。

### POST /api/erp/tax-invoice/verify/batch
批量核销：请求 `{ items: [{ taxId, erpMainId, vouchType, verification }] }`，逐条处理返回 `{ total, success, fail, errors[] }`（部分成功语义）。权限：`erp_tax`。

### PUT /api/erp/tax-invoice/{id}/ref-erps/verification
更新单条核销状态。权限：`erp_tax`。

### 批量开票（`/api/erp/tax-invoice/batch`，权限 `erp_tax:batch-invoice`）
- `GET /batch/dispatch` 可开票发货单
- `POST /batch/create` 创建批次
- `POST /batch/{id}/generate` 生成开票文件
- `POST /batch/{id}/export` 导出批次
- `POST /batch/template/upload` 上传开票模板、`POST /batch/template/{id}/mapping` 列映射、`POST /batch/template/{id}/activate` 启用模板

## ERP 发货签回 API（`/api/erp/dispatch-signback`）🆕 v0.6.2026.1016

页面级权限 `erp_dispatch`，按钮级权限见各行。设计：侧边栏仅 `erp_dispatch`（叶子菜单 `/erp/dispatch-signback`，页面内 5 Tab）与 `erp_dispatch:operator`（并列菜单 `/erp/dispatch-operator`）两个入口；assign/signback/query/over/report 为页面内 Tab 权限码（button，无 path）。

- `GET /main?isSignback=&cdlcode=&cusName=&cShipAddress=&dateFrom=&dateTo=&delivered=` 签回主列表（isSignback=true 已签回 / false 未签回）
- `GET /details?dlid=` 签回明细
- `GET /tracking?dlcode=` 发货跟踪（权限 `erp_dispatch:over`）
- `POST /assign` 派工/取消派工（body `DispatchAssignRequest`；权限 `erp_dispatch:assign`，返回受影响行数）
- `POST /signback` 单条明细签回登记（body `DispatchSignbackRequest`；权限 `erp_dispatch:signback`）
- `POST /signback-all?dlid=` 整单签回（全部明细按发货数量签回；权限 `erp_dispatch:signback`）
- `POST /signback-all-batch` 批量整单签回（body `DispatchSignbackBatchRequest` → `{succeeded, skipped}`，已签回/已结束自动跳过）
- `POST /signback-cancel?dlid=` 取消签回（整单明细清零、状态恢复；已发货结束单据拒绝）
- `POST /over` 发货结束/取消结束（body `DispatchOverRequest{dlcode,isOver,...}`；权限 `erp_dispatch:over`）
- `GET /operators` 送货人字典（派工下拉）；`GET /operators/all`、`POST /operators`、`PUT /operators`、`DELETE /operators/{id}` 送货人维护（权限 `erp_dispatch:operator`）

> 写 U8 原表（DispatchList/DispatchLists 的 signback/sender、SignbackOver 等）受下方「U8 ERP 数据操作安全约束」约束。

## ERP EAI 数据交换 API（`/api/erp/eai`）🆕 v0.9.26325.002

页面级权限 `erp_eai`；按钮级：`erp_eai:config`（条件/脚本/替换配置）、`erp_eai:query`（查询测试）、`erp_eai:import`（导入测试）。设计文档：`01-developer/15-eai-exchange-design.md`。

- `GET /sender-accounts` EAI 外部账套（当前 ERP 年度库 EAI_SenderAccount）
- `GET /vouchs?accId=` 单据目录（UFMeta_{账套}.EAI_Operation(DIR)，元数据驱动）
- `GET /nodes?accId=&vouchName=` 节点字段映射（EAI_RsXml('{vouch}XmlRS')）
- `GET|POST /filters`、`GET|POST /where-script`、`GET|POST /replaces` 查询条件/SQL 脚本/值替换配置（config 权限；POST 整表保存：更新带 id、新增 id=0、删除未提交行；replaces 校验：替换节点/源值/目标值必填，来源节点模式除外，整值替换源值填 `*`）
- `POST /query-test` body `{accId, vouchName, mode: "conditions"|"script"}` → `{requestXml, resultXml, logId}`（构造 ufinterface XML → POST EAI → 应用替换规则）
- `POST /import-test` body `{accId, vouchName, proc: "Add"|"Edit"|"Delete", senderAccId, xml}` → `{resultXml, logId}`（**直接写 U8 单据**；前端强制二次确认）
- `GET /logs?dateFrom=&dateTo=&vouchName=&proc=&keyword=&page=&pageSize=` 日志分页；`GET /logs/{id}` 日志全文（回放重导数据源）

> 链路：全部经 `EaiClient`（Infrastructure/Services/Erp/EaiClient.cs）——ufinterface XML 构造（对齐旧 eaiHelper）、UFMeta_{账套} 元数据读取（`CreateMetaConnection` 平台路径：Windows=SqlClient / Linux=ODBC，**凭据零新增**）、HTTP 分发到 `EaiSettings:LocalSrv + UriPath`（仅本地通道；旧工具的远程账套/VPN 动态解析已停用不迁移）。`filterWhereScript` 仅透传 U8 EAI，不在本系统执行；每次交换（含失败）写 eai_log 请求/响应全文。

## OA 签呈 API（`/api/oa/sign-forms`）

### POST /api/oa/sign-forms
创建签呈（草稿）。权限：`oa-signform:create`。

### POST /api/oa/sign-forms/{id}/submit
提交审批（仅草稿→审批中）。权限：`oa-signform:create`。

### POST /api/oa/sign-forms/{id}/approve | /reject | /withdraw
审批通过 / 驳回（驳回需原因）/ 撤回（仅审批前）。权限：`oa-signform:approve` / `oa-signform:create`。

### GET /api/oa/sign-templates、/api/oa/print-templates、/api/oa/sign-contact-mappings
模板/打印模板/联系人映射管理。权限：`oa-signform:template` 等。

## ⚠️ U8 ERP 数据操作安全约束（LLM 代码生成必读）

以下约束适用于所有涉及 `VouchModify` 或其它直接修改 U8 ERP 数据的代码生成：

| # | 约束 | 说明 | 违反后果 |
|---|------|------|---------|
| 1 | `isettlenull = 0` | 所有 UPDATE 语句必须带 `WHERE isettlenull = 0`，禁止修改已审核单据 | ERP 对账不平 |
| 2 | 客户验证 | 修改客户前先查 `Customer` 表确认编码存在，不存在则拒绝操作 | 单据引用无效客户 |
| 3 | 操作日志 | 每次修改必须记录 `erp_vouch_modify_logs`（vouchType, vouchId, fieldName, oldValue, newValue, operatorId） | 无法审计追溯 |
| 4 | 事务保护 | 批量操作必须包裹在数据库事务中，任一失败整体回滚 | 数据部分更新，状态不一致 |
| 5 | 只读查询 | Report 模块仅执行 SELECT 查询，禁止生成 UPDATE/INSERT/DELETE SQL | 数据污染 |
| 6 | DTO 验证 | 修改请求 DTO 必须标注 `[Required]` / `[MinLength(1)]` 等数据注解 | 空参数提交导致 ERP 异常 |
| 7 | 连接工厂 | 禁止 `new SqlConnection()`，必须通过 `ErpConnectionFactory` / `HwattConnectionFactory` 获取连接 | TLS/ODBC 兼容性问题 |
| 8 | SQL Server 2005 | HWATT 连接串必须追加 `Encrypt=False;TrustServerCertificate=True;` 禁用 TLS | 连接被拒绝 |

**参考 SQL 模板：**

```sql
-- 客户修改（安全版本）
UPDATE SO_SOMain
SET cCusCode = @newCusCode
WHERE cCode = @orderCode AND isettlenull = 0  -- 必须！防审核单据

-- 客户验证
SELECT 1 FROM Customer WHERE cCustCode = @cusCode

-- 操作日志写入
INSERT INTO erp_vouch_modify_logs (vouch_type, vouch_id, vouch_code, field_name, old_value, new_value, operator_id, operator_name, operate_at, status)
VALUES (@vouchType, @vouchId, @vouchCode, @fieldName, @oldValue, @newValue, @operatorId, @operatorName, NOW(), @status)
```
