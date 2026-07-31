# 前后端映射

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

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
| /system/data-permission | attendance/DataPermission.vue | attendance.ts | - | data-permission |
| /system/operation-log | system/OperationLog.vue | system.ts | - | operation-log |
| /message/inbox | message/Inbox.vue | system.ts | - | message |
| /message/sent | message/Sent.vue | system.ts | - | message |
| /message/compose | message/Compose.vue | system.ts | - | message |
| /attendance/report | attendance/Report.vue | attendance.ts | - | attendance |
| /attendance/day-type | attendance/DayType.vue | attendance.ts | - | attendance |
| /attendance/scheme-class | attendance/SchemeClass.vue | attendance.ts | - | attendance |
| /attendance/plan-time | attendance/PlanTime.vue | attendance.ts | - | attendance |
| /attendance/holiday | attendance/Holiday.vue | attendance.ts | - | attendance |
| /attendance/fee-calculator | attendance/FeeCalculator.vue | attendance.ts | - | attendance |
| /attendance/import | attendance/Import.vue | attendance.ts | - | attendance |
| /attendance/employee-class-ref | attendance/EmployeeClassRef.vue | attendance.ts | - | attendance |
| /erp/vouch-order | erp/VouchModifyOrder.vue | erp.ts | - | erp-vouchmodify |
| /erp/vouch-dispatch | erp/VouchModifyDispatch.vue | erp.ts | - | erp-vouchmodify |
| /erp/vouch-date | erp/VouchModifyDate.vue | erp.ts | - | erp-vouchmodify |
| /erp/vouch-log | erp/VouchModifyLog.vue | erp.ts | - | erp-vouchmodify |
| /erp/reports | report/ReportList.vue | report.ts | - | erp-report |
| /erp/reports/designer/:id | report/ReportDesigner.vue | report.ts | - | erp-report |
| /erp/reports/view/:id | report/ReportViewer.vue | report.ts | - | erp-report |
| /erp/settings/datasources | report/DataSourceManage.vue | erpSettings.ts | - | erp-settings |
| /erp/settings/salespersons | report/SalespersonMap.vue | erpSettings.ts | - | erp-settings |

## API 文件分布

| 文件 | 路径 | 职责 |
|------|------|------|
| system.ts | src/api/system.ts | 系统管理全部 API |
| dashboard.ts | src/api/dashboard.ts | 仪表盘 API |
| attendance.ts | src/api/attendance.ts | 考勤 + 数据权限 API |
| erp.ts | src/api/erp.ts | 单据修改全部 API |
| report.ts | src/api/report.ts | 报表管理全部 API |
| erpSettings.ts | src/api/erpSettings.ts | ERP 设置 API |

## Store 分布

| Store | 文件 | 职责 |
|-------|------|------|
| auth | stores/auth.ts | Token/用户信息/权限/角色 |
| tabs | stores/tabs.ts | 标签页导航状态 |
