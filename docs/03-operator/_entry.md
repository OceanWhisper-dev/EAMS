# 运维管理者文档入口

> 目标读者：负责日常维护、备份、故障处理的人 | 最后更新：2026-07-02

---

## 日常操作

| 序号 | 文件名 | 说明 |
|------|--------|------|
| 01 | `01-backup-restore.md` | 数据库备份与恢复方案 |
| 02 | `02-data-migration.md` | 版本间数据迁移注意事项 |
| 03 | `03-log-guide.md` | 日志位置、级别、分析方法 |
| 04 | `04-monitoring.md` | 健康检查、关键监控指标 |
| 05 | `05-troubleshooting.md` | 常见故障诊断与解决 |
| 06 | `06-security-audit.md` | 安全自查清单 |

## 快速索引

| 场景 | 操作 |
|------|------|
| 数据库需要备份 | → `01-backup-restore.md` |
| 升级后系统无法启动 | → `05-troubleshooting.md` |
| 想查某个操作谁做的 | → `03-log-guide.md` |
| 需要做安全检查 | → `06-security-audit.md` |
| 版本升级 | → `../VERSIONS.md` |

## 跨目录参考

| 如果你想... | 去看 |
|-------------|------|
| 部署新服务器 | `02-deployer/_entry.md` |
| 查 API 接口 | `01-developer/04-api-routes.md` |
