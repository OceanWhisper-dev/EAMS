# 实体 Schema

> 属于：05-llm | 类型：version-locked | 文档版本：v0.9.26325.002

---

## PostgreSQL 主库（eams2026）

### System 模块表

| # | 表名 | 行数 | 用途 |
|---|------|------|------|
| 1 | departments | 中 | 部门树 |
| 2 | employees | 多 | 员工档案 |
| 3 | users | 少 | 系统用户 |
| 4 | roles | 少 | 角色 |
| 5 | permissions | 中 | 权限树 |
| 6 | role_permissions | 中 | 角色-权限关联 |
| 7 | user_roles | 中 | 用户-角色关联 |
| 8 | dict_types | 少 | 字典类型 |
| 9 | dict_items | 少 | 字典项 |
| 10 | messages | 中 | 站内消息 |
| 11 | operation_logs | 多 | 操作日志 |
| 12 | data_permission_rules | 少 | 数据权限规则 |
| 13 | dashboard_widgets | 少 | 仪表盘组件 |

### Attendance 模块表

| # | 表名 | 用途 |
|---|------|------|
| 1 | attendance_day_type | 考勤日类型 |
| 2 | attendance_employee | 考勤员工 |
| 3 | attendance_employee_ref_scheme_class | 员工-排班关联 |
| 4 | attendance_event_declared | 考勤事件声明 |
| 5 | attendance_fee_calculator | 费用计算规则 |
| 6 | attendance_holiday | 节假日 |
| 7 | attendance_plan_ref_class | 排班计划关联 |
| 8 | attendance_plan_time | 计划标准时间 |
| 9 | attendance_record | 打卡记录 |
| 10 | attendance_report | 考勤报表 |
| 11 | attendance_scheme_class | 排班类别 |

### ERP 模块表

| # | 表名 | 用途 |
|---|------|------|
| 1 | erp_vouch_modify_logs | 单据修改日志 |
| 2 | erp_rpt_category | 报表分类 |
| 3 | erp_rpt_report | 报表定义 |
| 4 | erp_rpt_field | 报表字段 |
| 5 | erp_rpt_filter | 报表筛选条件 |
| 6 | erp_rpt_sort | 报表排序 |
| 7 | erp_rpt_chart | 报表图表 |
| 8 | erp_rpt_permission | 报表权限 |
| 9 | erp_rpt_field_permission | 字段权限 |
| 10 | erp_rpt_bookmark | 报表书签 |
| 11 | erp_rpt_execution_log | 执行日志 |
| 12 | erp_rpt_datasource | 数据源配置 |
| 13 | erp_rpt_salesperson_map | 业务员映射 |
| 14 | erp_rpt_pivot_view | 透视表视图 |
| 15 | erp_rpt_pivot_view_share | 透视表分享 |
| 16 | erp_rpt_table_view | 表格视图 |
| 17 | erp_rpt_table_view_share | 表格视图分享 |
| 18 | erp_settings_datasource | ERP 设置-数据源 |
| 19 | erp_settings_salesperson | ERP 设置-业务员 |
| 20 | erp_dispatch_operator | 发货签回送货人字典（🆕 v0.6.2026.1016，DDL 见 Migrations/schema/dispatch_signback_schema.sql） |
| 21 | eai_filter | EAI 交换查询条件（🆕 v0.9.26325.002，DDL 见 Migrations/schema/eai_schema.sql） |
| 22 | eai_replace | EAI 交换值替换规则（🆕 v0.9.26325.002） |
| 23 | eai_log | EAI 交换日志（请求/响应 XML 全文） |

### 外部数据库（只读）

| 数据库 | 类型 | 说明 |
|--------|------|------|
| HWATT (SQL Server) | 外部只读 | 考勤打卡原始数据 |
| U8 ERP (SQL Server) | 外部读写（受安全约束） | 销售订单/发货单/客户/存货：报表只读；签回（signback/sender）、税票回写、开票信息修复为受控写，见 03-api-contract 安全约束节 |
