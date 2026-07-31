# 监控指南

> 属于：03-operator | 类型：evergreen | 最后更新：2026-07-02

---

## 健康检查

API 启动后可通过 Swagger（开发模式）或直接调用 API 验证服务正常：

```bash
# 检查 API 是否响应
curl http://localhost:5106/api/dashboard

# 检查 PostgreSQL 连接
psql -h localhost -U postgres -d eams2026 -c "SELECT 1"
```

## 关键监控指标

| 指标 | 检查方式 | 告警阈值 |
|------|---------|---------|
| API 服务状态 | `systemctl status eams-api` | 非 running |
| 端口监听 | `ss -tlnp \| grep 5106` | 未监听 |
| 磁盘使用率 | `df -h /var/www/eams` | > 85% |
| 数据库连接数 | `SELECT count(*) FROM pg_stat_activity` | > 80 |
| 日志错误率 | `grep "Error\|Fatal" logs/eams2026-*.log \| wc -l` | 每小时>10 |

## systemd 服务管理

```bash
# 查看状态
systemctl status eams-api

# 查看实时日志
journalctl -u eams-api -f

# 重启
systemctl restart eams-api
```
