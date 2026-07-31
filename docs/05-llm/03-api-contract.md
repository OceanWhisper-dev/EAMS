# API 契约

> 属于：05-llm | 类型：version-locked | 文档版本：v0.5.2026.0730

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
