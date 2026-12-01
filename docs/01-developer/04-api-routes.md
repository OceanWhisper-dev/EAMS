# API 路由表

> 属于：01-developer | 类型：version-locked | 文档版本：v0.9.26325.002

---

## 认证模块

基础路径：`/api/auth`

| 方法 | 路径 | 说明 | 授权 |
|------|------|------|------|
| POST | /api/auth/login | 登录 | 无 |
| GET | /api/auth/profile | 获取个人信息 | JWT |
| PUT | /api/auth/profile | 更新个人信息 | JWT |
| PUT | /api/auth/password | 修改密码 | JWT |

## 系统管理模块

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/department | 部门列表（树形） | department |
| POST | /api/department | 新增部门 | department |
| PUT | /api/department/{id} | 编辑部门 | department |
| DELETE | /api/department/{id} | 删除部门 | department |
| GET | /api/employee | 员工列表 | employee |
| POST | /api/employee | 新增员工 | employee |
| PUT | /api/employee/{id} | 编辑员工 | employee |
| DELETE | /api/employee/{id} | 删除员工 | employee |
| GET | /api/employee/deleted | 已删除员工列表 | employee |
| DELETE | /api/employee/{id}/hard | 硬删除员工 | employee |
| GET | /api/user | 用户列表 | user |
| POST | /api/user | 新增用户 | user |
| PUT | /api/user/{id} | 编辑用户 | user |
| DELETE | /api/user/{id} | 删除用户 | user |
| PUT | /api/user/{id}/reset-password | 重置密码 | user |
| GET | /api/user/{id}/roles | 用户角色列表 | user |
| PUT | /api/user/{id}/roles | 分配用户角色 | user |
| GET | /api/role | 角色列表 | role |
| POST | /api/role | 新增角色 | role |
| PUT | /api/role/{id} | 编辑角色 | role |
| DELETE | /api/role/{id} | 删除角色 | role |
| GET | /api/role/{id}/permissions | 角色权限列表 | role |
| PUT | /api/role/{id}/permissions | 分配角色权限 | role |
| GET | /api/role/{id}/users | 角色用户列表 | role |
| PUT | /api/role/{id}/users | 分配角色用户 | role |
| GET | /api/permission | 权限树 | permission |
| POST | /api/permission | 新增权限 | permission |
| PUT | /api/permission/{id} | 编辑权限 | permission |
| DELETE | /api/permission/{id} | 删除权限 | permission |
| GET | /api/dict/type | 字典类型列表 | dict |
| POST | /api/dict/type | 新增字典类型 | dict |
| GET | /api/dict/item | 字典项列表 | dict |
| POST | /api/dict/item | 新增字典项 | dict |
| PUT | /api/dict/item/{id} | 编辑字典项 | dict |
| DELETE | /api/dict/item/{id} | 删除字典项 | dict |
| GET | /api/message/inbox | 收件箱 | message |
| GET | /api/message/sent | 已发送 | message |
| POST | /api/message | 发送消息 | message |
| PUT | /api/message/{id}/read | 标记已读 | message |
| DELETE | /api/message/{id} | 删除消息 | message |
| GET | /api/dashboard | 仪表盘数据 | - |
| GET | /api/dashboard/config | 仪表盘配置 | dashboard-config |
| PUT | /api/dashboard/config | 保存仪表盘配置 | dashboard-config |
| GET | /api/data-permission | 数据权限列表 | data-permission |
| POST | /api/data-permission | 新增数据权限 | data-permission |
| PUT | /api/data-permission/{id} | 编辑数据权限 | data-permission |
| DELETE | /api/data-permission/{id} | 删除数据权限 | data-permission |
| GET | /api/operation-log | 操作日志查询 | operation-log |
| DELETE | /api/operation-log/clean | 清理操作日志 | operation-log |

## 考勤管理模块

基础路径：`/api/attendance`

| 方法 | 路径 | 说明 | 授权 |
|------|------|------|------|
| GET | /api/attendance/report | 考勤报表 | JWT |
| GET | /api/attendance/records | 打卡记录 | JWT |
| POST | /api/attendance/import | 导入HWATT打卡数据 | JWT |
| GET | /api/attendance/day-types | 日类型列表 | JWT |
| POST | /api/attendance/day-types | 新增日类型 | JWT |
| GET | /api/attendance/scheme-classes | 排班类别列表 | JWT |
| POST | /api/attendance/scheme-classes | 新增排班类别 | JWT |
| GET | /api/attendance/plan-times | 计划标准时间 | JWT |
| GET | /api/attendance/holidays | 节假日列表 | JWT |
| POST | /api/attendance/holidays | 新增节假日 | JWT |
| GET | /api/attendance/fee-calculator | 费用计算规则 | JWT |
| POST | /api/attendance/fee-calculator | 保存费用规则 | JWT |
| GET | /api/attendance/employees | 考勤员工 | JWT |
| POST | /api/attendance/employees/ref-class | 员工关联班次 | JWT |

## ERP 单据修改模块

基础路径：`/api/erp/vouch-modify`

五个 PUT 修改端点（order/customer、dispatch/customer、dispatch/date 及两个批量端点）修改成功后同步写 U8 单据 `cmodifier` = 当前登录姓名-EAMS（如 `邓松涛-EAMS`；姓名取 JWT `employee_name` claim，空时回落 `EAMS`）。

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/vouch-modify/orders | 查询销售订单 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/dispatches | 查询发货单 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/unverified-dispatches | 未审核发货单 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/dispatch/{dlcode} | 发货单详情 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/orders/{soid}/has-verified-dispatches | 检查已审核发货单 | erp-vouchmodify |
| PUT | /api/erp/vouch-modify/order/customer | 修改订单客户 | erp-vouchmodify |
| PUT | /api/erp/vouch-modify/dispatch/customer | 修改发货单客户 | erp-vouchmodify |
| PUT | /api/erp/vouch-modify/dispatch/date | 修改发货单日期 | erp-vouchmodify |
| PUT | /api/erp/vouch-modify/dispatch/date/batch | 批量修改日期 | erp-vouchmodify |
| PUT | /api/erp/vouch-modify/dispatch/customer/batch | 批量修改客户 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/customer-ref/{code} | 客户参照验证 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/logs | 操作日志查询 | erp-vouchmodify |
| GET | /api/erp/vouch-modify/salespersons | 业务员列表 | erp-vouchmodify |

## ERP 报表管理模块

基础路径：`/api/erp/reports`

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/reports/categories | 报表分类列表 | erp-report |
| POST | /api/erp/reports/categories | 新增分类 | erp-report |
| PUT | /api/erp/reports/categories/{id} | 编辑分类 | erp-report |
| DELETE | /api/erp/reports/categories/{id} | 删除分类 | erp-report |
| GET | /api/erp/reports | 报表列表 | erp-report |
| GET | /api/erp/reports/{id} | 报表详情 | erp-report |
| POST | /api/erp/reports | 新增报表 | erp-report |
| PUT | /api/erp/reports/{id} | 编辑报表 | erp-report |
| DELETE | /api/erp/reports/{id} | 删除报表 | erp-report |
| POST | /api/erp/reports/{id}/execute | 执行报表 | erp-report |
| POST | /api/erp/reports/preview | 预览报表 | erp-report |
| POST | /api/erp/reports/{id}/export | 导出报表 | erp-report |
| GET | /api/erp/reports/bookmarks | 书签列表 | erp-report |
| POST | /api/erp/reports/bookmarks/{reportId} | 添加书签 | erp-report |
| GET | /api/erp/reports/datasources | 数据源列表 | erp-report |
| POST | /api/erp/reports/datasources | 新增数据源 | erp-report |
| POST | /api/erp/reports/datasources/test | 测试数据源 | erp-report |
| GET | /api/erp/reports/permissions | 报表权限列表 | erp-report |
| POST | /api/erp/reports/permissions | 设置报表权限 | erp-report |
| GET | /api/erp/reports/pivot-views | 透视表视图列表 | erp-report |
| POST | /api/erp/reports/pivot-views | 保存透视表视图 | erp-report |
| GET | /api/erp/reports/table-views | 表格视图列表 | erp-report |
| POST | /api/erp/reports/table-views | 保存表格视图 | erp-report |

以下四个转移端点仅超级管理员（role_id=1）：转移 = 改视图 `user_id`；目标用户同报表旧 `is_last` 清零；`created_by_name` 保留原创建人溯源；原所有者自动写入共享表（保留共享访问）。

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/reports/{id}/all-views | 查询报表下全部保存视图（表格+透视，转移管理用） | 超级管理员 |
| PUT | /api/erp/reports/table-views/{viewId}/transfer | 转移单个表格视图所有权 | 超级管理员 |
| PUT | /api/erp/reports/pivots/{pivotViewId}/transfer | 转移单个透视表视图所有权 | 超级管理员 |
| PUT | /api/erp/reports/{id}/table-views-transfer | 按报表批量转移表格视图（body: fromUserId/targetUserId） | 超级管理员 |
| PUT | /api/erp/reports/{id}/pivot-views-transfer | 按报表批量转移透视表视图（body: fromUserId/targetUserId） | 超级管理员 |

## ERP 设置模块

基础路径：`/api/erp/settings`

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/settings/datasources | 数据源列表 | erp-settings |
| POST | /api/erp/settings/datasources | 新增数据源 | erp-settings |
| PUT | /api/erp/settings/datasources/{id} | 编辑数据源 | erp-settings |
| GET | /api/erp/settings/salespersons | 业务员映射列表 | erp-settings |
| POST | /api/erp/settings/salespersons | 新增业务员映射 | erp-settings |
| DELETE | /api/erp/settings/salespersons/{id} | 删除业务员映射 | erp-settings |

## ERP 税票管理模块

基础路径：`/api/erp/tax-invoice`

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| POST | /api/erp/tax-invoice/import | 导入数电票 | erp_tax |
| GET | /api/erp/tax-invoice/invoices | 税票列表（分页+过滤） | erp_tax |
| GET | /api/erp/tax-invoice/verifications | 核销记录列表 | erp_tax |
| GET | /api/erp/tax-invoice/{id} | 税票详情 | erp_tax |
| GET | /api/erp/tax-invoice/dispatch-for-tax | 待开票发货单 | erp_tax |
| GET | /api/erp/tax-invoice/dispatch-search | 发货单搜索 | erp_tax |
| GET | /api/erp/tax-invoice/{id}/ref-erps | 税票关联单据 | erp_tax |
| GET | /api/erp/tax-invoice/verify-group/{taxId} | 核销分组信息 | erp_tax |
| POST | /api/erp/tax-invoice/verify/batch | 批量核销 | erp_tax |
| PUT | /api/erp/tax-invoice/{id}/ref-erps/verification | 更新核销状态 | erp_tax |
| DELETE | /api/erp/tax-invoice/{id}/ref-erps/{erpMainId} | 删除核销关联 | erp_tax |

### 批量开票

基础路径：`/api/erp/tax-invoice/batch`

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/tax-invoice/batch/dispatch | 可开票发货单 | erp_tax:batch-invoice |
| GET | /api/erp/tax-invoice/batch/generated-idsls | 已生成 IDSL 列表 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/create | 创建批次 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/{id}/generate | 生成开票文件 | erp_tax:batch-invoice |
| GET | /api/erp/tax-invoice/batch/{id} | 批次详情 | erp_tax:batch-invoice |
| GET | /api/erp/tax-invoice/batch/list | 批次列表 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/{id}/export | 导出批次 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/template/upload | 上传开票模板 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/template/{templateId}/mapping | 配置模板列映射 | erp_tax:batch-invoice |
| GET | /api/erp/tax-invoice/batch/template/list | 模板列表 | erp_tax:batch-invoice |
| POST | /api/erp/tax-invoice/batch/template/{templateId}/activate | 启用模板 | erp_tax:batch-invoice |

## ERP 发货单删除保护模块

基础路径：`/api/erp/del-dispatch`

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/del-dispatch/status | 删除开关状态 | erp-deldispatch:view |
| POST | /api/erp/del-dispatch/preview-toggle | 预览开关（不落库） | erp-deldispatch:view |
| POST | /api/erp/del-dispatch/toggle | 切换删除开关 | erp-deldispatch:toggle |
| POST | /api/erp/del-dispatch/create-trigger | 创建触发器 | erp-deldispatch:toggle |

## ERP 发货签回模块 🆕 v0.6.2026.1016

基础路径：`/api/erp/dispatch-signback`（Web 化迁移自 WinFormsErpDispatchSignback，方案 A）

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/dispatch-signback/main | 签回主列表（isSignback=true 已签回/false 未签回；发货单号/客户/地址模糊 + 日期范围 + delivered） | erp_dispatch |
| GET | /api/erp/dispatch-signback/details | 签回明细（按发货单 dlid） | erp_dispatch |
| GET | /api/erp/dispatch-signback/tracking | 发货跟踪（按发货单号） | erp_dispatch:over |
| POST | /api/erp/dispatch-signback/assign | 派工/取消派工 | erp_dispatch:assign |
| POST | /api/erp/dispatch-signback/signback | 签回登记（单条明细） | erp_dispatch:signback |
| POST | /api/erp/dispatch-signback/signback-all | 整单签回（全部明细按发货数量签回） | erp_dispatch:signback |
| POST | /api/erp/dispatch-signback/signback-all-batch | 批量整单签回（自动跳过已签回/已结束单据） | erp_dispatch:signback |
| POST | /api/erp/dispatch-signback/signback-cancel | 取消签回（整单清零；已发货结束单据拒绝） | erp_dispatch:signback |
| POST | /api/erp/dispatch-signback/over | 发货结束/取消结束 | erp_dispatch:over |
| GET | /api/erp/dispatch-signback/operators | 送货人字典（派工下拉用） | erp_dispatch |
| GET | /api/erp/dispatch-signback/operators/all | 全部送货人（含非送货人/已删除，维护页用） | erp_dispatch:operator |
| POST | /api/erp/dispatch-signback/operators | 新增送货人 | erp_dispatch:operator |
| PUT | /api/erp/dispatch-signback/operators | 更新送货人 | erp_dispatch:operator |
| DELETE | /api/erp/dispatch-signback/operators/{id} | 软删除送货人 | erp_dispatch:operator |

## ERP EAI 数据交换模块 🆕 v0.9.26325.002

基础路径：`/api/erp/eai`（Web 化迁移自 EAIExchange_0.3；UFMeta 元数据驱动，单据目录/字段映射免维护）

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/erp/eai/sender-accounts | EAI 外部账套列表（当前 ERP 年度库 EAI_SenderAccount） | erp_eai |
| GET | /api/erp/eai/vouchs | 单据目录（UFMeta_{账套}.EAI_Operation(DIR)） | erp_eai |
| GET | /api/erp/eai/nodes | 节点字段映射（EAI_RsXml('{vouch}XmlRS')） | erp_eai |
| GET | /api/erp/eai/filters | 逐条查询条件 | erp_eai:config |
| POST | /api/erp/eai/filters | 查询条件整表保存（更新带 id/新增 id=0/删除未提交行） | erp_eai:config |
| GET | /api/erp/eai/where-script | SQL 脚本条件（单条） | erp_eai:config |
| POST | /api/erp/eai/where-script | 脚本条件保存（空=清除；与逐条条件互斥生效） | erp_eai:config |
| GET | /api/erp/eai/replaces | 值替换规则 | erp_eai:config |
| POST | /api/erp/eai/replaces | 替换规则整表保存 | erp_eai:config |
| POST | /api/erp/eai/query-test | 查询测试（返回请求/响应 XML 全文，已应用替换规则） | erp_eai:query |
| POST | /api/erp/eai/import-test | 导入测试（Add/Edit/Delete 直接写 U8 单据，前端二次确认） | erp_eai:import |
| GET | /api/erp/eai/logs | 交换日志分页（日期/单据/操作/关键字） | erp_eai |
| GET | /api/erp/eai/logs/{id} | 日志详情（请求/响应全文，回放重导用） | erp_eai |

## OA审批/签呈模块

基础路径：`/api/oa/sign-forms`

### 模板管理

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/oa/sign-templates | 模板列表 | oa-signform:template |
| GET | /api/oa/sign-templates/{code} | 模板详情 | oa-signform:template |
| POST | /api/oa/sign-templates | 创建模板 | oa-signform:template |
| PUT | /api/oa/sign-templates/{code} | 更新模板 | oa-signform:template |
| DELETE | /api/oa/sign-templates/{code} | 删除模板 | oa-signform:template |

### 签呈 CRUD

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/oa/sign-forms | 签呈列表（分页+过滤） | oa-signform:view |
| GET | /api/oa/sign-forms/{id} | 签呈详情 | oa-signform:view |
| POST | /api/oa/sign-forms | 创建签呈 | oa-signform:create |
| PUT | /api/oa/sign-forms/{id} | 编辑签呈（仅草稿） | oa-signform:create |
| DELETE | /api/oa/sign-forms/{id} | 删除签呈（仅草稿） | oa-signform:delete |

### 审批流程

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| POST | /api/oa/sign-forms/{id}/submit | 提交审批 | oa-signform:create |
| POST | /api/oa/sign-forms/{id}/approve | 审批通过 | oa-signform:approve |
| POST | /api/oa/sign-forms/{id}/reject | 驳回 | oa-signform:approve |
| POST | /api/oa/sign-forms/{id}/withdraw | 撤回 | oa-signform:create |
| POST | /api/oa/sign-forms/{id}/paper-result | 录入纸质审批结果 | oa-signform:approve |

### ERP 参照

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | /api/oa/sign-forms/erp/products | 商品(存货)参照 |
| GET | /api/oa/sign-forms/erp/customers | 客户参照 |
| GET | /api/oa/sign-forms/erp/orders/{code} | 订单查询 |
| GET | /api/oa/sign-forms/erp/orders/{code}/quota | 订单配额查询 |
| GET | /api/oa/sign-forms/erp/price-policy | 价格策略查询 |

### 联系人映射

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | /api/oa/sign-contact-mappings | 映射列表 |
| GET | /api/oa/sign-contact-mappings/available-employees | 可选员工列表 |
| POST | /api/oa/sign-contact-mappings | 添加映射 |
| DELETE | /api/oa/sign-contact-mappings/{id} | 删除映射 |

### 打印模板

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | /api/oa/print-templates | 打印模板列表 |
| GET | /api/oa/print-templates/default | 默认打印模板 |
| POST | /api/oa/print-templates | 创建打印模板 |
| PUT | /api/oa/print-templates/{id} | 更新打印模板 |
| DELETE | /api/oa/print-templates/{id} | 删除打印模板 |
| GET | /api/oa/print-templates/{id}/preview/{signFormId} | 打印预览渲染 |
| POST | /api/oa/print-templates/{id}/print/{signFormId} | 记录打印日志 |
| GET | /api/oa/print-logs/{signFormId} | 打印记录列表 |

### 系统配置

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | /api/system/config | 所有系统配置 |
| PUT | /api/system/config/{key} | 更新配置项 |
| POST | /api/oa/sign-forms/reset-default-templates | 一键恢复默认模板 |

## 通知路由配置管理模块 🆕（通知框架 P5）

【通知模块独立分割标志】控制器 `Controllers/Notify/`，仓储 `INotifyRouteAdminRepository`，前端 `views/notify/`——仅服务 notify_route_* 配置表，将来随通知模块整体独立部署。

| 方法 | 路径 | 说明 | 权限 |
|------|------|------|------|
| GET | /api/notify/admin/routes/extension | 分机路由列表（phone.ring：分机→机器/工号） | notify:route:view |
| POST | /api/notify/admin/routes/extension | 新增/更新分机路由（upsert） | notify:route:manage |
| POST | /api/notify/admin/routes/extension/toggle | 启用/停用分机路由 | notify:route:manage |
| DELETE | /api/notify/admin/routes/extension/{extension} | 删除分机路由 | notify:route:manage |
| GET | /api/notify/admin/routes/event | 事件路由列表（事件类型→接收工号+渠道） | notify:route:view |
| POST | /api/notify/admin/routes/event | 新增/更新事件路由 | notify:route:manage |
| POST | /api/notify/admin/routes/event/toggle | 启用/停用事件路由 | notify:route:manage |
| DELETE | /api/notify/admin/routes/event/{id} | 删除事件路由 | notify:route:manage |

页面：`/notify/routes`（菜单"通知路由配置"，种子见 basedata/notify_data.sql）。
权限码注册：`ModulePermissionCodes.Notify`；Policy 注册同其他模块（Program.cs 统一循环）。

## 来电聚合页模块 🆕（通知框架 P2 扩展，2026-10-31）

客户端来电弹窗点击直达 `/phone/call?phone=xxx`（PbxTcpAdapter 的 ClickUrl）。登录即可访问，无单独权限点（来电页面向所有接听人员）。

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | /api/notify/phone-call | 按来电号码查询（号码簿优先 → 客户档案电话尾 8 位，兼容单字段多号码混合格式；返回客户/关联客户/订单与发货单(行级，客户组，本月全量、不足 10 张按日期降序补足至 10 张)/**最近来电 LastCall(时间/号码/接听人/结果/关联备注)**/备注/号码簿条目） |
| GET | /api/notify/phone-call/history | 该号码以往来电信息（新→旧，默认 30 条上限 100；ring 呼入 + outbound 呼出，含方向/接听人(分机+工号)/结果/时长/录音；外线号=数字串包含尾 8 位、内部号=分机精确） |
| GET | /api/notify/phone-call/customers | 客户搜索（号码簿绑定用：编码/名称/简称） |
| POST | /api/notify/phone-call/directory | 号码簿：绑定来电号码↔客户（幂等） |
| DELETE | /api/notify/phone-call/directory/{id} | 号码簿：解绑 |
| POST | /api/notify/phone-call/notes | 来电备注：新增（客户自动带出，30 分钟窗口内来电事件自动关联） |

PG 表：`phone_directory` / `phone_call_note`（Migrations/schema/phone_call_schema.sql；设计见 16-notify-impl-notes.md §9）。

## SignalR Hub

| 路径 | 说明 |
|------|------|
| /hubs/import | 考勤导入进度推送（自动连接） |
