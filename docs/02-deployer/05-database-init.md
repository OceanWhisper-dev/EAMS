# 数据库初始化

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 创建数据库

```sql
CREATE DATABASE eams2026;
```

## 2. 按顺序执行迁移脚本

迁移脚本位于 `src/EAMS2026.Infrastructure/Migrations/`，按编号顺序执行：

```bash
# 核心表（合并文件）
psql -h localhost -U postgres -d eams2026 -f 001_CoreSchema.sql
psql -h localhost -U postgres -d eams2026 -f 002_AttendanceSchema.sql
psql -h localhost -U postgres -d eams2026 -f 003_AttendancePermissions.sql
psql -h localhost -U postgres -d eams2026 -f 004_AttendanceDataFix.sql
psql -h localhost -U postgres -d eams2026 -f 005_ReportSchema.sql
psql -h localhost -U postgres -d eams2026 -f 006_ReportPermissions.sql
psql -h localhost -U postgres -d eams2026 -f 007_ErpVouchModify.sql

# 签呈模块（合并脚本 044_SignFormSchema_Consolidated.sql = 原 044~057）
psql -h localhost -U postgres -d eams2026 -f 044_SignFormSchema_Consolidated.sql

# 独立脚本
psql -h localhost -U postgres -d eams2026 -f Seed_TestPermissions.sql
```

> **注意：** 对于全新部署，推荐使用 `044_SignFormSchema_Consolidated.sql` 一次完成签呈全部建表。已有数据库只需按需执行增量脚本（044~057）。

## 3. 还原数据库备份（推荐）

```bash
pg_restore -h localhost -U postgres -d eams2026 eams2026_database.dump
```

## 4. 验证

```sql
SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';
```
