# 数据库初始化

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 创建数据库

```sql
CREATE DATABASE eams2026;
```

## 2. 按三类脚本执行（schema → basedata → currentdata）

### 分类规则（本项目约定，勿改动）

| 目录 | 内容 | 部署时机 |
|------|------|---------|
| `schema/` | 各模块 DDL（建表/索引/视图，system/attendance/erp/oa/tax 5 个文件，已并入 m12 考勤唯一约束、m13 税票索引/唯一约束） | **初始部署必执行**（m12/m13 修复内容已在对应模块 schema 内，无需独立执行） |
| `basedata/` | 各模块基础数据（权限/角色/菜单/字典/配置种子，system/attendance/erp/oa/tax 5 个文件 + tax_clear 一次性脚本） | **初始部署必执行**；tax_clear 仅生产库执行一次 |
| `currentdata/` | 当前数据库的业务数据（`pg_dump --data-only` 导出，排除 basedata 基础表与运行日志） | 初始部署后按需导入（迁移/恢复当前数据时） |

> 脚本位于 `src/EAMS2026.Infrastructure/Migrations/` 下的 `schema/`、`basedata/`、`currentdata/` 三个子目录。
> 原编号迁移文件（`001_*.sql`…`026_*.sql`）与 `consolidated/` 保留作增量迁移/审计用途，新环境初始部署请按下方顺序执行三类脚本。
> 所有脚本幂等（IF NOT EXISTS / WHERE NOT EXISTS / ON CONFLICT DO NOTHING），重复执行安全。

### 初始部署执行顺序（schema → basedata）

```bash
# 1. 先建结构（各模块 DDL）
psql -h localhost -U postgres -d eams2026 -f schema/system_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/attendance_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/erp_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/oa_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/tax_schema.sql

# 1.1 增量修复说明（2026-08-23 方案C 整合）
#    m12（考勤打卡唯一约束）/ m13（税票索引+客户唯一约束）内容已并入
#    attendance_schema.sql / tax_schema.sql，以「去重 + DO $$ 判重补约束」幂等兜底，
#    新库/已部署库/生产库执行 schema 均安全，无需独立脚本。

# 2. 再灌基础数据（权限/角色/菜单/字典/配置种子）
psql -h localhost -U postgres -d eams2026 -f basedata/system_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/attendance_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/erp_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/oa_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/tax_data.sql
# 注：basedata/tax_clear_base_data_permission.sql 为一次性清理脚本（仅生产库按需执行）；
#     根目录 041_AdvanceDataPermissionSeq.sql 为一次性序列修复（已部署库按需执行）。

# 3. 按需导入当前业务数据（可选：迁移/恢复当前库数据时）
#    注意：currentdata.sql 含业务表 INSERT，循环外键表（如 erp_rpt_category）导入时
#    需先 SET session_replication_role = replica 或使用 pg_restore --disable-triggers 方式
psql -h localhost -U postgres -d eams2026 -f currentdata/currentdata.sql
```

> **currentdata 更新方式**（当前库数据变化后重新导出）：
> ```bash
> pg_dump -h localhost -U eams_user -d eams2026 --data-only --column-inserts \
>   --exclude-table="sys_permissions" --exclude-table="sys_roles" --exclude-table="sys_role_permissions" \
>   --exclude-table="sys_user_roles" --exclude-table="sys_config" --exclude-table="sys_dict_types" \
>   --exclude-table="sys_dict_items" --exclude-table="sys_data_permission_rules" --exclude-table="sys_departments" \
>   --exclude-table="oa_sign_form_template" --exclude-table="erp_tax_field_dict" --exclude-table="erp_settings_datasource" \
>   --exclude-table="erp_settings_salesperson_map" --exclude-table="sys_operation_logs" \
>   > src/EAMS2026.Infrastructure/Migrations/currentdata/currentdata.sql
> ```

## 3. 还原数据库备份（推荐）

```bash
pg_restore -h localhost -U postgres -d eams2026 eams2026_database.dump
```

## 4. 验证

```sql
SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';
```

## 5. 启用 pg_stat_statements（Q5：慢查询监控）

> ⚠️ **生产环境建议启用 pg_stat_statements**，否则无法监控慢查询（当前开发库未启用）。
> 依赖 `pg_stat_statements` 扩展，需在 **postgresql.conf** 中配置 `shared_preload_libraries` 并重启 PostgreSQL。

```bash
# 1. 在 postgresql.conf 中追加（或修改）：
#    shared_preload_libraries = 'pg_stat_statements'
#    pg_stat_statements.track = all
# 2. 重启 PostgreSQL：
sudo systemctl restart postgresql

# 3. 创建扩展：
sudo -u postgres psql -d eams2026 -c "CREATE EXTENSION IF NOT EXISTS pg_stat_statements;"
```

验证启用：

```sql
-- 慢查询 Top N（按总耗时）
SELECT round(total_exec_time/1000) AS total_ms, calls, round(mean_exec_time::numeric,1) AS mean_ms,
       left(query, 90) AS q
FROM pg_stat_statements
ORDER BY total_exec_time DESC LIMIT 10;
```

> 提示：`shared_preload_libraries` 修改必须重启 PostgreSQL 才生效；`CREATE EXTENSION` 本身不需要重启。
