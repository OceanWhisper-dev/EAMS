# 数据迁移注意事项

> 属于：03-operator | 类型：evergreen | 最后更新：2026-07-02

---

## 迁移历史

| 版本 | 数据库变更 | 说明 |
|------|-----------|------|
| v0.5.2026.0730 | 无变更 | 仅前端依赖和代码调整 |
| v0.4.2026.0624 | 无表结构变更 | 代码规范修复 |
| v0.3.260613 | 新增 ERP 报表表 | 22 个报表相关表 |
| v0.2.260605 | 新增考勤表 | 考勤模块全表 |

## 使用 pg_dump/pg_restore 迁移

```bash
# 导出旧库
pg_dump -h old-server -U postgres -d eams2026 -F c -f eams2026_dump.backup

# 导入新库
pg_restore -h new-server -U postgres -d eams2026 -v eams2026_dump.backup
```

## 注意事项

- 迁移前**必须备份生产库**
- 确认新旧 PostgreSQL 版本兼容
- 确认 `appsettings.json` 连接字符串更新
- 迁移后验证核心功能
