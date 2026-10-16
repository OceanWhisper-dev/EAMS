# 数据迁移（小白版）

> 属于：03-operator | 类型：evergreen | 最后更新：2026-08-17
> 本文件面向不熟悉数据库的新手，请按顺序逐步操作，每步都有「看到什么算成功」。

---

## 一、先搞懂：数据库脚本分三类（项目约定）

| 类型 | 放哪 | 有什么用 | 什么时候执行 |
|------|------|---------|-------------|
| `schema/` | `Migrations/schema/` | 建表、建索引、建视图（空壳结构） | **全新安装**数据库时执行 |
| `basedata/` | `Migrations/basedata/` | 灌入权限、角色、菜单、字典、配置（基础数据） | **全新安装**数据库时执行 |
| `currentdata/` | `Migrations/currentdata/` | 当前系统里的实际业务数据（员工、单据、签呈等） | 把**老库的数据搬到新库**时导入 |

> 记住一句话：**新装系统跑 schema + basedata；搬数据才用 currentdata**。

### 全新安装怎么执行（按顺序）

```bash
# 第 1 步：建结构（5 个文件，每个都要执行）
psql -h localhost -U postgres -d eams2026 -f schema/system_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/attendance_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/erp_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/oa_schema.sql
psql -h localhost -U postgres -d eams2026 -f schema/tax_schema.sql

# 第 2 步：灌基础数据（5 个文件）
psql -h localhost -U postgres -d eams2026 -f basedata/system_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/attendance_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/erp_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/oa_data.sql
psql -h localhost -U postgres -d eams2026 -f basedata/tax_data.sql
```

**看到什么算成功**：每个文件执行后没有红色报错（出现 `INSERT 0 N` / `UPDATE N` 都算正常），全部跑完即可登录系统。

> 小提示：这些脚本可以重复执行（幂等），跑错重跑不会坏数据。

---

## 二、把老库数据搬到新库（currentdata 方式）

适合场景：换服务器、重建数据库、测试环境同步数据。

### 第 1 步：在老库导出业务数据

```bash
pg_dump -h localhost -U eams_user -d eams2026 --data-only --column-inserts \
  --exclude-table="sys_permissions" --exclude-table="sys_roles" --exclude-table="sys_role_permissions" \
  --exclude-table="sys_user_roles" --exclude-table="sys_config" --exclude-table="sys_dict_types" \
  --exclude-table="sys_dict_items" --exclude-table="sys_data_permission_rules" --exclude-table="sys_departments" \
  --exclude-table="oa_sign_form_template" --exclude-table="erp_tax_field_dict" --exclude-table="erp_settings_datasource" \
  --exclude-table="erp_settings_salesperson_map" --exclude-table="sys_operation_logs" \
  > currentdata/currentdata.sql
```

> 为什么要排除这些表？它们属于「基础数据」（basedata），新库装的时候已经灌好了，不用再搬；`sys_operation_logs`（操作日志）是运行记录，也不需要搬。
> **看到什么算成功**：命令执行完没有报错，`currentdata/currentdata.sql` 文件变大（几十 MB 属正常）。

### 第 2 步：在新库导入

```bash
psql -h localhost -U postgres -d eams2026 -f currentdata/currentdata.sql
```

> 如果提示「外键约束」相关错误（例如 `erp_rpt_category` 循环外键），先执行下面一行再导入：
> ```bash
> psql -h localhost -U postgres -d eams2026 -c "SET session_replication_role = replica;" -f currentdata/currentdata.sql
> ```
> **看到什么算成功**：没有红色 ERROR 输出，末尾出现 `INSERT 0 1` 等正常计数。

---

## 三、整库备份/恢复（pg_dump 方式，最简单可靠）

适合场景：整体搬库（含结构 + 所有数据 + 权限），或者做完整备份。

```bash
# 备份（导出成一个文件）
pg_dump -h localhost -U postgres -d eams2026 -F c -f eams2026_dump.backup

# 恢复（把备份文件导回新库；新库需先建好空库）
createdb -h localhost -U postgres eams2026_new
pg_restore -h localhost -U postgres -d eams2026_new -v eams2026_dump.backup
```

> **看到什么算成功**：备份时没有报错且文件生成；恢复时末尾显示 `completed`，无 ERROR。

---

## 四、迁移前必查清单（每次迁移都对照）

- [ ] 生产库**已备份**（用上面的 pg_dump 命令）
- [ ] 新旧 PostgreSQL 版本兼容（建议同版本）
- [ ] `appsettings.json` 里的连接字符串已改成新库地址
- [ ] 迁移后能正常登录、能打开各模块页面

---

## 迁移历史（仅记录，不用操作）

| 版本 | 数据库变更 | 说明 |
|------|-----------|------|
| v0.6.2026.1016 | 重跑 schema×3（attendance/system/tax，含 M12/M13/④b 幂等修复）+ basedata×3（attendance/oa/tax 权限点）；新增 发货签回 schema+data、船运汇总/明细报表种子 ×2；条件执行 041 序列推进 | M12/M13/④b 修复并入整合脚本（含数据去重兜底）；发货签回菜单权限与送货人字典表；当日送货汇总（50001）/明细（50002）报表种子 |
| v0.6.2026.0820 | 迁移 022~026 | 清冗余索引/无效权限/无效菜单，SQL 脚本整合为三类 |
| v0.5.2026.0730 | 无变更 | 仅前端依赖和代码调整 |
| v0.4.2026.0624 | 无表结构变更 | 代码规范修复 |
| v0.3.260613 | 新增 ERP 报表表 | 22 个报表相关表 |
| v0.2.260605 | 新增考勤表 | 考勤模块全表 |
