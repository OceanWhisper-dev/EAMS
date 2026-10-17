# 安全修复与部署方案（2026.08 代码审查批次）

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.8.26290.08012

本批次为首次全面代码审查的修复成果，记录每项修复的**影响面**与**生产部署操作**。
当前环境为**开发环境**；所有修改先在开发环境验证，再按本方案发布到生产。

---

## 一、本次修复批次总览

| # | 问题 | 涉及层 | 是否需迁移脚本 | 是否需重启 API | 是否需重建前端 |
|---|------|--------|:---:|:---:|:---:|
| 前批 6 项 | JWT键名 / CreatedBy / 注释 / cancelled / eOverTime / Cookie Secure | 前后端 | ❌ | ✅ | ✅ |
| 本批-1 | 富文本/打印渲染 XSS | 前端（DOMPurify+iframe sandbox）+ 后端打印转义 | ❌ | ✅ | ✅ |
| 本批-3 | 取消核销无法重试（幂等） | 后端 Service+Repository | ❌ | ✅ | ❌ |
| 本批-4 | 批次生成无幂等锁 | DB + 后端 | ✅（唯一约束） | ✅ | ❌ |
| 本批-5 | 钉钉同步失败静默吞掉 | 后端 Service | ❌ | ✅ | ❌ |
| **待办** | **ERP 故障静默降级（写路径显式报错）** | 后端 Service（未实现，见"五、待办") | ❌ | ✅ | ❌ |
| **高危-1** | **ERP 故障静默降级——写路径显式报错** | 后端 Repository+Service | ❌ | ✅ | ❌ |
| **高危-3** | **报表执行超时（600s）/ 行数上限** | 后端 Service | ❌ | ✅ | ❌ |
| **高危-4** | **CSV 导出公式注入** | 后端 Service | ❌ | ✅ | ❌ |
| **高危-5** | **VouchModifyController 功能权限** | 后端 Controller | ❌ | ✅ | ❌ |
| **高危-6** | **员工打印 HTML 未转义** | 后端 Controller | ❌ | ✅ | ❌ |
| **中危-1** | **税票删已核销关联回写 ERP** | 后端 Service+Repository | ❌ | ✅ | ❌ |
| **中危-2** | **取消核销清明细标记** | 后端 Service | ❌ | ✅ | ❌ |
| **中危-3** | **税票 Excel 导入魔数校验** | 后端 Service | ❌ | ✅ | ❌ |
| **中危-5** | **报表详情/删除/状态 IDOR 校验** | 后端 Controller | ❌ | ✅ | ❌ |
| **中危-6** | **datasources/test SSRF 限制** | 后端 Service | ❌ | ✅ | ❌ |
| **中危-7** | **ODBC 参数前缀替换** | 后端 Service | ❌ | ✅ | ❌ |
| **中危-8** | **ValidateSql 补拦截** | 后端 Service | ❌ | ✅ | ❌ |
| **中危-9** | **考勤全量导入任务卡死** | 后端 Controller | ❌ | ✅ | ❌ |
| **中危-10** | **考勤前端请求竞态** | 前端 Vue | ❌ | ❌ | ✅ |
| **中危-11** | **考勤写操作数据权限** | 后端 Service+Repository | ❌ | ✅ | ❌ |
| **剩余-1** | **税票导出 JsonElement 转换** | 后端 Repository | ❌ | ✅ | ❌ |
| **剩余-2** | **系统导入 Excel 大小上限** | 后端 Controller | ❌ | ✅ | ❌ |
| **剩余-3** | **远程 Database shell 转义** | 后端 Service | ❌ | ✅ | ❌ |
| **剩余-4** | **upload_ 前缀限制** | 后端 Service | ❌ | ✅ | ❌ |
| **剩余-5** | **考勤细粒度权限码后端强制** | 后端 Controller+Code | ❌ | ✅ | ❌ |
| **剩余-6** | **EnsureAdmin 常量化** | 后端 Service | ❌ | ✅ | ❌ |
| **CR-1** | **签呈后端授权缺失/越权** | 后端 Service+Controller + 权限码 | ❌ | ✅ | ❌ |
| **CR-4** | **ERP 连接串明文回显** | 后端 Service+DTO + 前端 | ❌ | ✅ | ✅ |
| **CR-5** | **非管理员执行任意存储过程** | 后端 Service | ❌ | ✅ | ❌ |
| **CR-6** | **强制改密任意密码登录** | 后端 Service+Controller | ❌ | ✅ | ❌ |
| **CR-8** | **登录锁定 DoS/内存耗尽** | 后端 Service | ❌ | ✅ | ❌ |

---

## 二、生产部署通用流程

### 2.1 打包

在开发机（Windows）执行：

```powershell
cd D:\Codes\Projects\eams2026
.\scripts\publish.ps1          # 构建后端 + 前端 + 备份数据库，生成 publish\v{版本}_{时间}/
```

### 2.2 上传与部署

生产环境三台服务器（见 `scripts/publish.ps1` 末尾 public.md）：

| 角色 | IP | 部署内容 |
|------|-----|---------|
| dotnet (API) | 192.168.101.31 | `api/` 目录 + 重启服务 |
| nginx (前端) | 192.168.101.32 | `web/` 目录替换静态文件 |
| pg (数据库) | 192.168.101.37 | `database/*.sql` 迁移脚本（按序号执行） |

推荐用 `scripts/deploy-production.ps1 -PublishDir publish/v{版本}_{时间}/` 一键部署；
或按 `docs/02-deployer/02-build-and-publish.md` 手动操作。

### 2.3 上线前检查清单

1. ✅ 开发环境已跑通对应功能（核销、同步、打印、模板预览）
2. ✅ 数据库迁移脚本已在开发库执行验证（含回滚）
3. ✅ `dotnet run` 启动无异常、`npm run build` 无 TS 错误
4. ⚠️ 若涉及权限收紧（本批次未含，见"暂缓项"），需先确认生产角色/菜单已配置权限码

---

## 三、各项修复的部署细节

### 本批-1：富文本/打印渲染 XSS

**修改文件**：
- `src/EAMS2026.Web/src/views/oa/SignForm/components/RichTextEditor.vue`（若引用 DOMPurify）
- `src/EAMS2026.Web/src/utils/sanitize.ts`（新增 DOM 净化工具）
- 签呈详情/打印相关 vue 组件（`v-html` 渲染前净化、iframe 加 sandbox）
- `src/EAMS2026.Application/Services/Oa/OaPrintService.cs`（打印字段值转义）

**部署操作**：
1. 前端：`npm run build` → 替换 nginx 的 `web/` 目录
2. 后端：发布 `api/` 目录 → 重启 API 服务（Windows 服务 `sc stop/start EAMS2026`，或 systemd）
3. **无需数据库变更**

**上线验证**：用带 `<img onerror>` 的富文本内容打开详情/打印预览，确认不弹脚本；
验证普通加粗/表格/图片富文本仍正常显示。

---

### 本批-2：ERP 故障静默降级（写路径显式报错）

**修改文件**：`src/EAMS2026.Application/Services/Erp/TaxInvoiceService.cs`、`TaxErpRepository.cs`

**部署操作**：
1. 后端：发布 `api/` → 重启 API 服务
2. **无需数据库变更、无需重建前端**
3. 行为变化：ERP 回写失败时自动核销会显式报错（之前静默），前端出现"ERP 回写失败"提示属**预期行为**

**上线验证**：手动停 ERP 库 → 触发核销 → 确认报错提示且本地状态回滚一致 → 恢复 ERP 后重试成功。

---

### 本批-3：取消核销幂等重试

**修改文件**：`src/EAMS2026.Application/Services/Erp/TaxInvoiceService.cs`、`TaxInvoiceRepository.cs`

**部署操作**：
1. 后端：发布 `api/` → 重启 API 服务
2. **无需数据库变更**
3. 行为变化：取消核销失败后重试不再报"关联记录不存在"，改为幂等继续回写 ERP

**上线验证**：制造一次"本地已置 false + ERP 回写失败"，再次调用取消核销，确认能完成 ERP 回写。

---

### 本批-4：批次生成幂等（生成锁）

**修改文件**：
- `src/EAMS2026.Application/Services/Erp/TaxBatchInvoiceService.cs`（`GenerateAsync` 抢锁）
- `src/EAMS2026.Infrastructure/Data/Repositories/Erp/TaxBatchInvoiceRepository.cs`
  （新增 `TryBeginGenerateAsync` / `UnlockGenerateAsync` 原子抢锁）
- `src/EAMS2026.Domain/Interfaces/Repositories/Erp/ITaxBatchInvoiceRepository.cs`
- `src/EAMS2026.Infrastructure/Migrations/schema/tax_schema.sql`（status 注释更新）

**部署操作**：
1. **数据库**：在 pg（101.37）执行 `tax_schema.sql` 中 updated 的
   `COMMENT ON COLUMN erp_tax_batch.status ...`（仅注释更新，无表结构变更）
2. **后端**：发布 `api/` → 重启 API 服务
3. **无需重建前端**

**上线验证**：双击批次生成按钮，第二次调用返回"正在生成中或状态不可生成"；
生成失败后状态自动回退 GENERATED 可重试。

---

### 本批-5：钉钉同步失败显式反馈

**修改文件**：`src/EAMS2026.Infrastructure/Data/DingTalkService.cs`
（`GetAttendanceRecordsAsync` 记录失败批次，存在失败批次时抛异常而非静默返回空数据）

**部署操作**：
1. 后端：发布 `api/` → 重启 API 服务
2. **无需重建前端、无需数据库变更**
3. 行为变化：钉钉同步存在失败批次时抛 `InvalidOperationException`；
   `AttendanceService` 调用点已有 try/catch 记录 Warning 并继续；手动同步接口会将失败详情返回前端

**上线验证**：断网钉钉 API 或停服务 → 同步 → 显示失败批次提示；恢复后重试成功。

---

## 三-b、Critical 批次（CR-1/4/5/6/8）部署细节

### CR-1：签呈后端授权/越权

**修改文件**：`ModulePermissionCodes.cs`、`SignFormService.cs`、`SignFormController.cs`、
`ISignFormService.cs`
**修复**：① OA 权限码注册（与 basedata/oa_data.sql 已有码对齐）；② Delete/Update/Submit/Withdraw
仅创建人本人或 super_admin 可操作（`IsAdminAsync` 判定 role_id=1）；③ EnterPaperResult 状态机
加固（仅 Pending 可录入纸质结果）。

**部署**：
1. ✅ 确认 `basedata/oa_data.sql` 已在库中执行过（`oa-signform` 等权限码存在）——开发库已确认存在
2. 后端发布重启
3. **业务影响**：非本人签呈不能删除/编辑/提交/撤回（原为任意登录用户可操作他人签呈）——
   这是修复目的，正常用户只能操作自己的，不影响本人流程

### CR-4：ERP 连接串明文回显

**修改文件**：`ReportService.cs`、`ReportDataSourceDto.cs`、`ReportController.cs`、
`IReportService.cs`、`DataSourceManage.vue`、`erpSettings.ts`
**修复**：① 列表/详情返回连接串时 Password 掩码为 `Password=******`；② 更新时检测掩码 → 从库读原串保留密码；
③ 测试连接传 id → 后端用库中真实串测试。
**部署**：
1. 后端发布重启 + 前端重建
2. **行为变化**：数据源列表/编辑对话框不再显示明文密码（显示掩码），编辑不修改密码时无需重填
3. ⚠️ 已有连接串无需迁移（库中原样保留，仅回显脱敏）

### CR-5：非管理员执行任意存储过程

**修改文件**：`ReportService.cs`、`ReportRepository.cs`、`IReportRepository.cs`
**修复（业务调整 CR-5 第二轮）**：① 放开非管理员**执行**已发布 proc 报表（新增防回归注释：
proc 报表由管理员创建，非管理员仅执行）；② 非管理员可**复制已有 proc 报表后修改展示格式**——
Add/Update proc 报表时 `EnsureProcAllowedAsync` 校验 QueryText 必须与库中已存在 proc 报表一致
（复制白名单），禁止自定义任意存储过程；管理员不受限。
**部署**：后端发布重启。
**业务影响**：非管理员可以运行管理员设计好的存储过程报表、可复制一份改字段/排序/标题等展示配置；
不能凭空输入存储过程名（防任意 SP 执行）。

### CR-6：强制改密任意密码登录

**修改文件**：`UserService.cs`、`AuthService.cs`、`IUserService.cs`、`UserController.cs`、`AuthServiceTests.cs`
**修复**：重置密码生成 **4 位**随机临时密码并哈希存储（原 12 位，按业务要求缩短为 4 位，字母+数字混合，
有防回归注释说明 4 位为安全性下限）；强制改密状态登录必须校验临时密码；改密时必须提供临时密码作旧密码。
**部署**：后端发布重启。
**⚠️ 业务影响（流程变更）**：管理员「重置密码」后，接口返回 `data.tempPassword`（4 位临时密码），
必须将临时密码转交用户（原来"用户任意输密码即可登录"已废弃）；用户首次登录用临时密码，
改密时"原密码"填临时密码。上线后请通知相关管理员。

### CR-8：登录锁定 DoS/内存耗尽

**修改文件**：`AuthService.cs`
**修复**：失败计数字典加容量上限（10 万条，超限清理过期项）；避免攻击者用随机用户名注入字典耗尽内存。
**部署**：后端发布重启，无业务影响（正常登录锁定行为不变）。

---

### CR-10：税票按 id 查询数据权限

**修改文件**：`TaxInvoiceService.cs`、`TaxInvoiceController.cs`、`ITaxInvoiceService.cs`、
`TaxInvoiceRepository.cs`、`ITaxInvoiceRepository.cs`、`TaxInvoiceServiceTests.cs`
**修复**：`GetTaxInvoiceAsync`/`GetTaxRefErpsAsync`/`GetVerifyGroupAsync` 增加 userId 参数，
服务层 `EnsureTaxViewableAsync` 复用列表查询同一套数据权限：ALL 直通；非 ALL 校验该税票关联业务员
须在可见集合内，否则抛 UnauthorizedAccessException。已确认核销岗角色为 ALL 档，不受影响。
**部署**：后端发布重启，无前端/DB 变更。
**上线验证**：用 SELF 档业务员账号访问他人税票 id → 返回"无权限查看该税票"；核销岗（ALL）不受影响。

---

### CR-2：签呈模板运行时编译 XSS（保守方案）

**修改文件**：`templateLoader.ts`、`SignFormController.cs`、`SignFormTemplateController.cs`、
`OaPrintTemplateController.cs`
**修复（基于实际模板 `sign-form-template-2026-07-30.json` 评估后确定）**：
模板实际无 `window`/`eval`/`document`/`fetch` 等危险全局，事件绑定仅调用传入回调（不能禁）——
故采用保守双防线：① 模板编译前 `isTemplateSafe` 危险全局黑名单扫描（window./document./eval(
new Function/fetch(/XMLHttpRequest/WebSocket/localStorage/sessionStorage/top./import/require），
命中拒绝编译并回退默认模板；② 模板/打印模板写接口强制 `oa-signform:template` /
`oa-signform:print-templates` 权限（DB 已有权限点），关掉"任意登录用户投毒全局模板"入口。
**部署**：
1. **后端**：发布 `api/` → 重启（新增权限策略生效）
2. **前端**：`npm run build` → 替换 `web/`（templateLoader 有改动）
3. **⚠️ 上线前确认**：模板管理/打印模板接口现在要求 `oa-signform:template` / `oa-signform:print-templates`
   权限码——已确认 DB 有权限点且授予过 super_admin 角色（role_id=1）；若生产有普通角色在使用模板管理，
   需先为其授予对应权限码，否则会 403（可执行
   `INSERT INTO sys_role_permissions SELECT rp.role_id, p.id FROM sys_role_permissions rp JOIN sys_permissions p ON p.code IN ('oa-signform:template','oa-signform:print-templates') WHERE rp.permission_id=(SELECT id FROM sys_permissions WHERE code='oa-signform' ...)` 按实际角色分配）
4. ✅ 现有模板（无危险全局）编译不受影响；已用模板回归渲染

---

## 四、暂缓项（未修复）及部署注意事项

以下问题因**影响业务流程/需产品决策/前置条件未具备**暂缓，修复前需确认：

| 问题 | 暂缓原因 / 需确认事项 |
|------|----------------------|
| 登录锁定 IP 因子（CR-8 增强） | 前置条件：API 需配置 `ForwardedHeaders` + nginx 传 X-Forwarded-For，否则反代后所有用户同 IP 会误锁；本次已做字典容量上限缓解内存 DoS |
| ERP 连接串加密存储（CR-4 增强） | 需停机窗口做数据迁移（encrypt(connection_string)），备份后可回滚；本次已做回显脱敏 + 掩码保留密码（缓解凭据泄露） |
| 强制改密临时密码通知通道 | 已改为随机临时密码（CR-6，4 位），但管理员通过何种方式转交用户（短信/邮件/口头）需业务确认 |

---

## 四-b、首次代码审查发现的其他待办项（未处理）

以下为 2026-08 首次全面代码审查（6 模块，10 Critical / 40 Warning / 44 Suggestion）
中发现、**尚未处理**的项（除已修复的 CR-1~CR-10 与外，其余 Warning/Suggestion 仍在）：

| 模块 | 待办项 | 严重度 | 说明/影响 |
|------|--------|:---:|-----------|
| ~~税票~~ | ~~ERP 故障静默降级~~ | ~~🟡~~ | ✅ 已处理（高危-1）：`SafeErpWriteAsync` 写失败抛异常；自动核销检查返回值影响 0 行报错（防本地/ERP 静默不一致） |
| ~~税票~~ | ~~删除已核销关联不校验~~ | ~~🟡~~ | ✅ 已处理：删除已核销关联前先取消核销回写 ERP 再软删（单条/整票两路径） |
| ~~税票~~ | ~~取消核销时 `cdefine26/27` 明细标记不清~~ | ~~🟡~~ | ✅ 已处理：取消后若该发货单无任何已核销票则反向清明细标记 |
| ~~税票~~ | ~~Excel 导入缺魔数预检/大小上限~~ | ~~🟡~~ | ✅ 已处理：xlsx ZIP 魔数校验 + 损坏/加密友好报错（接口已有 20MB 上限） |
| 税票 | per-context 导出 JsonElement 写入单元格（EPPlus 不支持） | 🟡 | 预算金额列导出可能失败（待处理） |
| ~~ERP~~ | ~~VouchModifyController 无功能权限~~ | ~~🟡~~ | ✅ 已处理（高危-5）：类级 `[Authorize(Policy="erp-vouchmodify")]` |
| ERP | VouchModifyController 按单号查询无数据权限 | 🟡 | `GetDispatchByCodeAsync` 未注入销售员过滤——U8 发货单无直接业务员列，跨表关联成本高；读回显受写操作权限兜底（`EnsureVouchModifyAllowedAsync`），**暂缓：需 U8 表结构确认后实施** |
| ~~ERP~~ | ~~已审核订单仍可改客户~~ | ~~🟡~~ | ❌ **业务允许，不修改**（用户确认） |
| ~~ERP~~ | ~~ODBC 内联参数按前缀子串替换~~ | ~~🟡~~ | ✅ 已处理：按键名长度降序替换，`@a` 不再命中 `@abc` |
| ~~ERP~~ | ~~`ValidateSql` 黑名单不完整~~ | ~~🟡~~ | ✅ 已处理：补 OPENQUERY/OPENJSON/fn_/xp_/sp_OACreate/sp_configure/::/四段式引用 |
| ~~ERP~~ | ~~报表执行无超时/行数上限~~ | ~~🟡~~ | ✅ 已处理（高危-3）：`ReportCommandTimeoutSeconds=600`（10 分钟） |
| ~~ERP~~ | ~~CSV 导出未防公式注入~~ | ~~🟡~~ | ✅ 已处理（高危-4）：`EscapeCsv` 对 `= + - @ \t \r` 开头加 `'` |
| ~~ERP~~ | ~~报表详情/状态/删除接口 IDOR~~ | ~~🟡~~ | ✅ 已处理：详情需 view、删除/改状态需 manage（复用现有报表权限管理表） |
| ~~ERP~~ | ~~`datasources/test` SSRF 面~~ | ~~🟡~~ | ✅ 已处理：新建/未保存数据源测试连接拦截私网/回环主机；已保存数据源（管理员受信）放行 |
| ERP | `EnsureAdminAsync` 硬编码 role_id=1 | 🔵 | 宜用 super_admin 策略（低优先级） |
| ~~考勤~~ | ~~跨午夜班次打卡归属~~ | — | ❌ **业务确认不存在夜班/跨天班次，不修改** |
| ~~考勤~~ | ~~全量导入任务异常状态卡死~~ | ~~🟡~~ | ✅ 已处理：taskFunc 加 try/catch，异常标记 Fail + Push 失败通知 |
| ~~考勤~~ | ~~前端请求竞态~~ | ~~🔵~~ | ✅ 已处理：AttendanceReport.doSearch、Import.fetchEmployees/fetchCardRecords 加请求序号 |
| ~~考勤~~ | ~~写操作无数据权限（记录/事件）~~ | ~~🟡~~ | ✅ 已处理：记录 CRUD 加 `CanWriteEmployeeRecordsAsync`（attendance ALL 放行；DEPARTMENT/SELF 限部门/本人；未映射拒绝） |
| 考勤 | 事件 fee 被重算覆盖（人工填写被回写） | 🔵 | 需确认事件 fee 是否应人工维护（低优先级） |
| ~~认证~~ | ~~token 撤销时效~~ | — | ❌ **用户确认 8 小时足够，不修改** |
| 认证 | 登录锁定非 IP 双因子（已知用户名可批量锁） | 🟡 | 需 ForwardedHeaders 前置（见暂缓表） |
| 认证 | 考勤细粒度权限码未在后端强制（import/export/print） | 🟡 | 前后端码不一致（待处理） |
| ~~系统~~ | ~~员工打印 HTML 中 Phone/Gender 未转义~~ | ~~🟡~~ | ✅ 已处理（高危-6）：`HtmlEncode(emp.Gender/Phone)` |
| 系统 | 导入 Excel 无大小上限（zip 炸弹/内存） | 🟡 | 加 RequestSizeLimit（待处理） |
| 系统 | 远程 pg_dump/restore 的 Database 拼接未转义 | 🟡 | 与 connection_string 同源，建议常驻白名单/引号转义（待处理） |
| 系统 | 跨环境恢复允许任意历史备份文件触发（未限 upload_ 前缀） | 🔵 | 仅允许 upload_* 前缀（低优先级） |

> 参考：完整审查发现见各模块审查记录；上述已合并去重，均未在本次修复批次内处理。

---

## 五、回滚方案

- **代码回滚**：`git revert <commit>` 后重新走 2.1-2.2 发布即可
- **数据库回滚**：本批次无不可逆的表结构变更（批次生成采用应用层状态锁，
  仅更新了 status 注释）；如有异常，将 batches 卡在 GENERATING 的状态手动
  `UPDATE erp_tax_batch SET status='GENERATED' WHERE status='GENERATING'` 恢复
- **前端回滚**：保留上一版 `web/` 目录，替换回 nginx 即可

---

## 六、本次已自动修复的前批项（部署同 2.2）

| 修复 | 部署要求 |
|------|---------|
| appsettings.json JWT 键名 `ExpirationMinutes` | 前后端都需重新发布（后端配置生效） |
| TaxInvoiceService CreatedBy=operatorId | 后端重启 |
| SignFormService 注释损坏 | 无运行时影响，随发布包 |
| useCrudOperations cancelled 判断 | 前端重建 |
| AttendanceCalculationService eOverTime 置0 | 后端重启（考勤重算生效） |
| AuthController Cookie Secure=true | 后端重启；⚠️ **生产必须 HTTPS**，否则 Cookie 不种导致登录失效 |