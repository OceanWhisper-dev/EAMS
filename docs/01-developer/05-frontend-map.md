# 前后端映射

> 属于：01-developer | 类型：evergreen | 最后更新：2026-10-17

---

## 路由架构（半数据驱动，v0.8.26290.08012 起）

- **菜单结构**（层级/名称/排序/图标/可见性）：`sys_permissions` 数据驱动，改库即生效；
- **path → 组件**：`src/router/componentMap.ts` 组件注册表（代码维护的接合点）；
- **动态安装**：登录后守卫按 `/my-menu` 菜单树叶子节点安装 Layout 子路由（`router/dynamicRoutes.ts`），带参隐藏页（报表设计器/查看器、签呈详情/编辑/新建、模板设计器）不在菜单树，随动态安装始终注册；登出卸载全部动态路由；
- **权限码**：代码契约（`permissions.ts` PERM 常量 + 路由守卫 `meta.permission` 校验），不随 DB 变更；
- **新增页面流程**：views 建组件 → componentMap 加映射 → DB 插菜单行（path 与映射 key 一致），无需改路由文件。

## 路由 → 页面 → API → Store 映射

| 前端路由 | 页面文件 | API 文件 | Store | 权限标识 |
|----------|---------|---------|-------|---------|
| /login | Login.vue | system.ts | auth | - |
| /dashboard | Dashboard.vue | dashboard.ts | - | - |
| /profile | Profile.vue | system.ts | auth | - |
| /system/department | system/Department.vue | system.ts | - | department |
| /system/employee | system/Employee.vue | system.ts | - | employee |
| /system/user | system/User.vue | system.ts | - | user |
| /system/role | system/Role.vue | system.ts | - | role |
| /system/permission | system/Permission.vue | system.ts | - | permission |
| /system/dict | system/Dict.vue | system.ts | - | dict |
| /system/dashboard-config | system/DashboardConfig.vue | system.ts | - | dashboard-config |
| /system/db-backup | system/DbBackup.vue | dbBackup.ts | - | system-config |
| /system/data-permission | system/DataPermission.vue | attendance.ts | - | data-permission |
| /system/operation-log | system/OperationLog.vue | system.ts | - | operation-log |
| /message/inbox | message/Inbox.vue | system.ts | - | message |
| /message/sent | message/Sent.vue | system.ts | - | message |
| /message/compose | message/Compose.vue | system.ts | - | message |
| /attendance/report | attendance/AttendanceReport.vue | attendance.ts | - | attendance |
| /attendance/day-type | attendance/DayType.vue | attendance.ts | - | attendance |
| /attendance/scheme-class | attendance/SchemeClass.vue | attendance.ts | - | attendance |
| /attendance/plan-time | attendance/PlanTime.vue | attendance.ts | - | attendance |
| /attendance/holiday | attendance/Holiday.vue | attendance.ts | - | attendance |
| /attendance/fee-calculator | attendance/FeeCalculator.vue | attendance.ts | - | attendance |
| /attendance/import | attendance/Import.vue | attendance.ts | - | attendance |
| /attendance/employee-ref-class | attendance/EmployeeClassRef.vue | attendance.ts | - | attendance |
| /erp/vouch-date | erp/VouchModify/VouchModifyDate.vue | erp.ts | - | erp-vouchmodify:date |
| /erp/vouch-order | erp/VouchModify/VouchModifyOrder.vue | erp.ts | - | erp-vouchmodify:order |
| /erp/vouch-dispatch | erp/VouchModify/VouchModifyDispatch.vue | erp.ts | - | erp-vouchmodify:dispatch |
| /erp/vouch-log | erp/VouchModify/VouchModifyLog.vue | erp.ts | - | erp-vouchmodify:log |
| /erp/reports | erp/report/ReportList.vue | report.ts | - | erp-report |
| /erp/reports/designer/:id? | erp/report/ReportDesigner.vue | report.ts | - | erp-report:designer |
| /erp/reports/view/:id | erp/report/ReportViewer.vue | report.ts | - | erp-report |
| /erp/del-dispatch | erp/delDispatch/DelDispatchGuard.vue | erp.ts | - | erp-deldispatch |
| /erp/tax-import | erp/taxInvoice/TaxImport.vue | taxInvoice.ts | - | erp_tax:import |
| /erp/tax-query | erp/taxInvoice/TaxQuery.vue | taxInvoice.ts | - | erp_tax:query |
| /erp/tax-verify | erp/taxInvoice/TaxVerify.vue | taxInvoice.ts | - | erp_tax:verify |
| /erp/tax-dispatch | erp/taxInvoice/TaxDispatch.vue | taxInvoice.ts | - | erp_tax:dispatch |
| /erp/tax-template | erp/taxInvoice/TaxTemplate.vue | taxBatchInvoice.ts | - | erp_tax:batch-invoice:template |
| /erp/tax-base-data | erp/taxInvoice/TaxBaseData.vue | taxBatchInvoice.ts | - | erp_tax:batch-invoice:base-data |
| /erp/dispatch-signback | erp/dispatchSignback/DispatchSignback.vue | dispatchSignback.ts | - | erp_dispatch |
| /erp/dispatch-operator | erp/dispatchSignback/DispatchOperator.vue | dispatchSignback.ts | - | erp_dispatch:operator |
| /erp/settings/datasources | erp/report/DataSourceManage.vue | erpSettings.ts | - | erp-settings:datasource |
| /erp/settings/salespersons | erp/report/SalespersonMap.vue | erpSettings.ts | - | erp-settings:salesperson |
| /oa/sign-forms | oa/SignForm/SignFormList.vue | signForm.ts | - | oa-signform:view |
| /oa/sign-forms/create | oa/SignForm/SignFormEdit.vue | signForm.ts | - | oa-signform:create |
| /oa/sign-forms/:id/edit | oa/SignForm/SignFormEdit.vue | signForm.ts | - | oa-signform:create |
| /oa/sign-forms/:id | oa/SignForm/SignFormDetail.vue | signForm.ts | - | oa-signform:view |
| /oa/sign-templates | oa/SignForm/SignFormTemplateList.vue | signForm.ts | - | oa-signform:template |
| /oa/sign-templates/designer/:templateCode? | oa/SignForm/TemplateDesigner.vue | signForm.ts | - | oa-signform:template |
| /oa/print-templates | oa/SignForm/PrintTemplateManage.vue | signForm.ts | - | oa-signform:print-templates |
| /oa/sign-contacts | oa/SignForm/SignFormContactMappingManage.vue | signForm.ts | - | oa-signform:contact |
| /oa/sign-settings | oa/SignForm/SignFormSettings.vue | signForm.ts | - | oa-signform:settings |

## API 文件分布

| 文件 | 路径 | 职责 |
|------|------|------|
| system.ts | src/api/system.ts | 系统管理全部 API |
| dashboard.ts | src/api/dashboard.ts | 仪表盘 API |
| attendance.ts | src/api/attendance.ts | 考勤 + 数据权限 API |
| erp.ts | src/api/erp.ts | 单据修改全部 API |
| report.ts | src/api/report.ts | 报表管理全部 API |
| erpSettings.ts | src/api/erpSettings.ts | ERP 设置 API |
| dbBackup.ts | src/api/dbBackup.ts | 数据库备份 API |
| dispatchSignback.ts | src/api/dispatchSignback.ts | 发货签回 API |
| signForm.ts | src/api/signForm.ts | OA 签呈 API |
| taxInvoice.ts | src/api/taxInvoice.ts | 税票管理 API |
| taxBatchInvoice.ts | src/api/taxBatchInvoice.ts | 批量开票 API |

## Store 分布

| Store | 文件 | 职责 |
|-------|------|------|
| auth | stores/auth.ts | Token/用户信息/权限/角色/动态菜单（登出卸载动态路由） |
| tabs | stores/tabs.ts | 标签页导航状态 |
