# 数据库实体定义

> 属于：01-developer | 类型：version-locked | 文档版本：v0.9.26325.002

---

## 1. 系统管理表

### departments（部门）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| name | VARCHAR(100) NOT NULL | 部门名称 |
| code | VARCHAR(50) | 部门编码 |
| parent_id | BIGINT → departments.id | 上级部门 |
| sort_order | INT DEFAULT 0 | 排序号 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |
| created_at | TIMESTAMP | 创建时间 |
| updated_at | TIMESTAMP | 更新时间 |

### employees（员工档案）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| employee_no | VARCHAR(50) | 工号 |
| name | VARCHAR(100) NOT NULL | 姓名 |
| gender | VARCHAR(10) | 性别 |
| phone | VARCHAR(20) | 电话 |
| email | VARCHAR(100) | 邮箱 |
| department_id | BIGINT → departments.id | 所属部门 |
| position | VARCHAR(100) | 职位 |
| hire_date | DATE | 入职日期 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |

### users（系统用户）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| username | VARCHAR(100) NOT NULL UNIQUE | 用户名 |
| password_hash | VARCHAR(200) NOT NULL | BCrypt 密码哈希 |
| employee_id | BIGINT → employees.id | 关联员工 |
| status | VARCHAR(20) DEFAULT 'active' | 状态 |
| force_change_password | BOOLEAN DEFAULT FALSE | 强制修改密码 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |

### roles（角色）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| name | VARCHAR(100) NOT NULL | 角色名称 |
| code | VARCHAR(50) NOT NULL UNIQUE | 角色编码 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |

### permissions（权限）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| name | VARCHAR(100) NOT NULL | 权限名称 |
| code | VARCHAR(100) NOT NULL | 权限编码 |
| type | VARCHAR(20) | 类型（menu/button/api） |
| parent_id | BIGINT → permissions.id | 父权限 |
| path | VARCHAR(200) | 前端路由路径 |
| icon | VARCHAR(100) | 图标 |
| sort_order | INT | 排序号 |

### role_permissions（角色-权限关联）

| 字段 | 类型 | 说明 |
|------|------|------|
| role_id | BIGINT → roles.id | 角色 ID |
| permission_id | BIGINT → permissions.id | 权限 ID |

### user_roles（用户-角色关联）

| 字段 | 类型 | 说明 |
|------|------|------|
| user_id | BIGINT → users.id | 用户 ID |
| role_id | BIGINT → roles.id | 角色 ID |

### dict_types（字典类型）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| name | VARCHAR(100) | 类型名称 |
| code | VARCHAR(50) UNIQUE | 类型编码 |
| status | VARCHAR(20) | 状态 |

### dict_items（字典项）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| dict_type_id | BIGINT → dict_types.id | 字典类型 |
| label | VARCHAR(100) | 显示标签 |
| value | VARCHAR(100) | 值 |
| sort_order | INT | 排序号 |
| status | VARCHAR(20) | 状态 |

### messages（站内消息）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| sender_id | BIGINT → users.id | 发送者 |
| receiver_id | BIGINT → employees.id | 接收者 |
| subject | VARCHAR(200) | 主题 |
| body | TEXT | 内容 |
| is_read | BOOLEAN DEFAULT FALSE | 是否已读 |
| parent_id | BIGINT → messages.id | 回复父消息 |

### operation_logs（操作日志）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| user_id | BIGINT | 操作人 ID |
| username | VARCHAR(100) | 操作人用户名 |
| ip_address | VARCHAR(50) | IP 地址 |
| module | VARCHAR(100) | 操作模块 |
| action | VARCHAR(100) | 操作类型 |
| detail | TEXT | 操作详情 |
| created_at | TIMESTAMP | 操作时间 |

### data_permission_rules（数据权限规则）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| role_id | BIGINT → roles.id | 角色 |
| data_scope | VARCHAR(50) | 数据范围（all/department/self） |
| department_ids | BIGINT[] | 可见部门列表 |

## 2. 考勤管理表

| 表名 | 说明 |
|------|------|
| attendance_day_type | 考勤日类型 |
| attendance_employee | 考勤员工配置 |
| attendance_employee_ref_scheme_class | 员工-排班关联 |
| attendance_event_declared | 考勤事件声明 |
| attendance_fee_calculator | 费用计算规则 |
| attendance_holiday | 节假日 |
| attendance_plan_ref_class | 排班计划关联 |
| attendance_plan_time | 计划标准时间 |
| attendance_record | 打卡记录 |
| attendance_report | 考勤报表 |
| attendance_scheme_class | 排班类别 |

## 3. ERP 辅助表

### erp_vouch_modify_logs（单据修改日志）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| vouch_type | VARCHAR(50) | 单据类型（order/dispatch） |
| vouch_id | INT | 单据 ID |
| vouch_code | VARCHAR(100) | 单据编号 |
| field_name | VARCHAR(100) | 修改字段 |
| old_value | TEXT | 原值 |
| new_value | TEXT | 新值 |
| operator_id | BIGINT | 操作人 |
| operator_name | VARCHAR(100) | 操作人名称 |
| operate_at | TIMESTAMP | 操作时间 |
| status | VARCHAR(20) | 状态 |
| error_msg | TEXT | 错误信息 |

### ERP 报表相关表（`erp_rpt_*` 前缀）

| 表名 | 说明 |
|------|------|
| erp_rpt_category | 报表分类 |
| erp_rpt_report | 报表定义 |
| erp_rpt_field | 报表字段 |
| erp_rpt_filter | 报表筛选条件 |
| erp_rpt_sort | 报表排序 |
| erp_rpt_chart | 报表图表配置 |
| erp_rpt_permission | 报表权限 |
| erp_rpt_field_permission | 字段级权限 |
| erp_rpt_bookmark | 报表书签 |
| erp_rpt_execution_log | 报表执行日志 |
| erp_rpt_datasource | 数据源配置 |
| erp_rpt_salesperson_map | 业务员映射 |
| erp_rpt_pivot_view | 透视表视图 |
| erp_rpt_pivot_view_share | 透视表分享 |
| erp_rpt_table_view | 表格视图 |
| erp_rpt_table_view_share | 表格视图分享 |
| erp_settings_datasource | ERP 数据源设置 |
| erp_settings_salesperson | ERP 业务员映射设置 |

### erp_dispatch_operator（发货签回送货人字典）🆕 v0.6.2026.1016

| 字段 | 类型 | 说明 |
|------|------|------|
| id | SERIAL | 主键 |
| operator_code | VARCHAR(50) | 操作员编码（唯一） |
| operator_name | VARCHAR(100) | 操作员姓名（送货人） |
| operator_phone | VARCHAR(50) | 联系电话 |
| is_sender | BOOLEAN | 是否送货人（TRUE 出现在派工下拉） |
| is_warehouse_manager | BOOLEAN | 是否仓库管理员 |
| is_payee | BOOLEAN | 是否收款人 |
| order_index | SMALLINT | 显示排序 |
| is_deleted | BOOLEAN | 软删除 |

> 迁移自原 WinForms appdata.LogisticsOperator（appdata 不纳入版本管理，本地维护）。DDL 见 `Migrations/schema/dispatch_signback_schema.sql`；菜单/权限种子见 `Migrations/basedata/dispatch_signback_data.sql`（erp_dispatch 叶子菜单 + 5 个页面内 Tab 权限码 + 送货人字典并列菜单）。
> 同版本新增报表种子（写入 `erp_rpt_report` 等表，非新表）：当日送货汇总表 id=50001、当日送货明细 id=50002——数据源为 U8 视图 `dflview_customReport_baseShipReport` / `dflview_customReport_sendDetails`，见 `Migrations/basedata/ship_summary_report_data.sql` / `ship_detail_report_data.sql`。

### EAI 数据交换表（`eai_*` 前缀）🆕 v0.9.26325.002

| 表名 | 说明 |
|------|------|
| eai_filter | EAI 查询条件（隔离键 acc_id+vouch_name；filter_where_script 为 SQL 脚本模式，与逐条条件互斥） |
| eai_replace | EAI 值替换规则（来源节点/正则/整值（源值=\*）/文本 四种，按 repl_index 排序执行；替换节点/源值/目标值必填，来源节点模式除外） |
| eai_log | EAI 交换日志（请求/响应 XML 全文留痕，支持回放重导） |

> 迁移自 WinForms 工具 EAIExchange_0.3 的 SQL 库 EAIExchange（Filter/Replace/Log 三表；原 Vouch 表不迁移——单据目录每次从 U8 元数据库 UFMeta_{账套} 动态读取）。DDL 见 `Migrations/schema/eai_schema.sql`；菜单/权限种子见 `Migrations/basedata/eai_data.sql`（erp_eai 叶子菜单 + query/import/config 按钮码）。

> **表名前缀说明（v0.6 整理）**：系统管理表实际表名带 `sys_` 前缀且为复数（`sys_departments`、`sys_employees`、`sys_users`、`sys_roles`、`sys_permissions`、`sys_role_permissions`、`sys_user_roles`、`sys_dict_types`、`sys_dict_items`、`sys_messages`、`sys_operation_logs`、`sys_data_permission_rules`）；考勤表为复数（`attendance_day_types` 等）。上文为阅读方便省略前缀，以 `src/EAMS2026.Infrastructure/Migrations/schema/*.sql` 中的实际 DDL 为准。

## 4. OA 签呈表

### oa_sign_form（签呈主表）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| form_no | VARCHAR(50) | 签呈编号（按规则自动生成） |
| title | VARCHAR(200) NOT NULL | 签呈标题 |
| content | TEXT | 签呈内容 |
| template_id | BIGINT → oa_sign_form_template.id | 关联模板 |
| applicant_id | BIGINT → sys_users.id | 申请人 |
| status | VARCHAR(20) | 状态（draft/pending/approved/rejected/cancelled） |
| amount | NUMERIC(18,2) | 涉及金额 |
| submit_at | TIMESTAMP | 提交时间 |
| approved_at | TIMESTAMP | 审批完成时间 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |

### oa_sign_form_template（签呈模板）

| 字段 | 类型 | 说明 |
|------|------|------|
| id | BIGSERIAL | 主键 |
| template_code | VARCHAR(50) UNIQUE | 模板编码 |
| template_name | VARCHAR(100) | 模板名称 |
| form_schema | TEXT | 动态表单 JSON 结构 |
| inline_html | TEXT | 内联 HTML（可视化模板） |
| is_active | BOOLEAN DEFAULT TRUE | 是否启用 |
| is_deleted | BOOLEAN DEFAULT FALSE | 软删除标记 |

### 其它 OA 表

| 表名 | 说明 |
|------|------|
| oa_sign_form_flow | 签呈审批流节点 |
| oa_sign_form_attachment | 签呈附件 |
| oa_sign_form_erp_link | 签呈-ERP 关联 |
| oa_sign_form_contact_mapping | 签呈联系人映射 |
| oa_sign_form_no_counter | 签呈编号计数器 |
| oa_sign_company_code_counter | 公司编码计数器 |
| oa_print_template | 打印模板 |
| oa_print_log | 打印日志 |

## 5. 税票管理表

| 表名 | 说明 |
|------|------|
| erp_tax_bill_main | 税票主表（数电票头） |
| erp_tax_bill_detail | 税票明细表 |
| erp_tax_batch | 批量开票批次 |
| erp_tax_batch_detail | 批量开票明细 |
| erp_tax_batch_result | 批量开票结果 |
| erp_tax_ref_erp | 税票-ERP 单据核销关联 |
| erp_tax_verification_main | 核销主表 |
| erp_tax_verification_detail | 核销明细表 |
| erp_tax_field_dict | 税票字段字典 |
| erp_tax_template | 税票模板 |
| erp_tax_template_column_map | 模板列映射 |
| tax_customer_info | 客户信息（税票） |
| tax_goods_tax_code | 商品税收分类编码 |

## 6. 考勤补充表（钉钉/HWATT 同步）

| 表名 | 说明 |
|------|------|
| attendance_dingtalk_employees | 钉钉员工映射 |
| attendance_dingtalk_card_records | 钉钉打卡记录 |
| attendance_hwatt_employees | HWATT 员工映射 |
| attendance_hwatt_card_records | HWATT 打卡记录 |
