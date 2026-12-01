# EAMS2026 数据库脚本说明

## 目录结构（2026-10-16 更新：m12/m13 已并入模块 schema；新增发货签回/船运报表脚本）

脚本按三类组织，与项目 SQL 分类规则一致（见 `docs/02-deployer/05-database-init.md`）：

| 目录 | 内容 | 部署时机 |
|---|---|---|
| `schema/` | 各模块 DDL（建表/索引/视图/函数，system/attendance/erp/oa/tax/eai 6 文件） | **初始部署必执行** |
| `basedata/` | 各模块基础数据（权限/角色/菜单/字典/配置种子，system/attendance/erp/oa/tax/eai 6 文件 + tax_clear 一次性脚本 + dispatch_signback/ship 报表种子） | **初始部署必执行**（tax_clear 仅生产库执行一次） |
| `currentdata/` | 当前数据库业务数据（`pg_dump --data-only` 导出，排除 basedata 基础表与运行日志） | 部署后按需导入 |

### 增量迁移说明（已并入 schema，不再独立成文件）

| 原独立文件 | 现并入位置 | 内容 |
|---|---|---|
| `m12_card_records_unique.sql` | `attendance_schema.sql`（两张打卡表建表段后） | 考勤打卡唯一约束（修复 42P10）——以「去重 + DO $$ 判重补约束」幂等兜底，新库/已部署库/生产库均安全 |
| `m13_tax_indexes_unique.sql` | `tax_schema.sql`（salesperson_name 索引 + tax_customer_info 建表段后） | 税票索引统一定义（部分索引 WHERE is_deleted=FALSE）+ 客户唯一约束 |

> 方案C 整合（2026-08-23）：m12/m13 内容合并进对应模块 schema 文件后删除独立迁移；已部署库约束/索引已存在时重跑 schema 幂等跳过，无需额外一次性兜底脚本。

### 各文件说明

| 目录 | 文件 | 内容 |
|---|---|---|
| schema/ | `system_schema.sql` | 系统表（部门/员工/用户/角色/权限/字典/日志/消息/仪表盘/数据权限）+ 数据库备份表 `sys_db_backups`（原 039） |
| schema/ | `attendance_schema.sql` | 考勤表 + HWATT/钉钉同步表（含打卡唯一约束） |
| schema/ | `erp_schema.sql` | 报表表 + ERP 设置表 + 单据修改表 |
| schema/ | `oa_schema.sql` | 签呈模板/主表/审批流/附件 + 签呈编号计数器表与生成函数（原 027） |
| schema/ | `tax_schema.sql` | 税票 5 表 + 批量开票 6 表 + 基础数据 2 表 + 2 视图 |
| basedata/ | `system_data.sql` | 系统权限/角色/菜单/字典/配置种子 + 数据库备份菜单（原 040） |
| basedata/ | `attendance_data.sql` | 考勤权限/数据修复（含打卡唯一约束命名统一） |
| basedata/ | `erp_data.sql` | ERP 权限 |
| basedata/ | `oa_data.sql` | 签呈权限/模板种子 |
| basedata/ | `tax_data.sql` | 税票权限/字段字典/菜单修正 |
| basedata/ | `tax_clear_base_data_permission.sql` | 一次性：清空基础数据权限点注册 + 授权（生产库执行一次） |
| schema/ | `dispatch_signback_schema.sql` | 发货签回：送货人字典表 `erp_dispatch_operator`（WinForms appdata 迁移） |
| basedata/ | `dispatch_signback_data.sql` | 发货签回菜单/权限（erp_dispatch 叶子菜单 + 5 个 Tab 权限码 + 送货人字典并列菜单，含旧数据兼容修复） |
| basedata/ | `ship_summary_report_data.sql` | 报表种子：当日送货汇总表（id=50001，U8 视图 dflview_customReport_baseShipReport） |
| basedata/ | `ship_detail_report_data.sql` | 报表种子：当日送货明细（id=50002，U8 视图 dflview_customReport_sendDetails，事务包裹） |
| schema/ | `eai_schema.sql` | EAI 数据交换：eai_filter/eai_replace/eai_log 三表（WinForms EAIExchange_0.3 迁移，U8 侧零自研对象） |
| basedata/ | `eai_data.sql` | EAI 数据交换菜单/权限（erp_eai 叶子菜单 + query/import/config 按钮码） |
| currentdata/ | `currentdata.sql` | 当前库业务数据（pg_dump data-only，按需导入） |
| （根目录） | `041_AdvanceDataPermissionSeq.sql` | 一次性：推进 `sys_data_permission_rules` id 序列（P2-DP 修复配套，已部署库执行） |

## 归档说明

- **历史编号迁移 `001_*` ~ `040_*`**（含 `Seed_TestPermissions.sql`、`consolidated/`）已归档至 **`backups/sql-archive-20260818/`**，作为增量/审计历史保留（新环境初始部署无需执行，结构/数据已并入上述三类）。
- 更早历史：`backups/sql-archive-20260810/`、`backups/sql-archive-20260813/`。

## 初始部署执行顺序

```bash
# 1. 结构（schema 5 个模块文件，按任意顺序，均为幂等）
psql -h localhost -U postgres -d eams2026 -f schema/system_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/attendance_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/erp_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/oa_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/tax_schema.sql

# 2. 增量修复说明：m12（考勤唯一约束）/m13（税票索引+唯一约束）已并入
#    attendance_schema.sql / tax_schema.sql（方案C 整合 2026-08-23），
#    以「去重 + DO $$ 判重补约束」幂等兜底，执行上述 schema 即已生效，无需独立脚本。

# 3. 基础数据（basedata 5 个文件）
psql -h localhost -U postgres -d eams2026 -f basedata/system_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/attendance_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/erp_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/oa_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/tax_data.sql
psql -h localhost -U postgres -d eams2026 -f schema/dispatch_signback_schema.sql
psql -h localhost -U postgres -d eams2026 -f basedata/dispatch_signback_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/ship_summary_report_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/ship_detail_report_data.sql
psql -h localhost -U postgres -d eams2026 -f schema/eai_schema.sql
psql -h localhost -U postgres -d eams2026 -f basedata/eai_data.sql

# 4. 按需导入当前业务数据（currentdata）
psql -h localhost -U postgres -d eams2026 -f currentdata/currentdata.sql
```

> 全部文件幂等（IF NOT EXISTS / WHERE NOT EXISTS / ON CONFLICT DO NOTHING / CREATE OR REPLACE），重复执行安全。
> 一次性脚本（`tax_clear_base_data_permission.sql`、`041_AdvanceDataPermissionSeq.sql`）仅按需在生产库执行。
> 完整建库步骤见 `docs/02-deployer/05-database-init.md`。
