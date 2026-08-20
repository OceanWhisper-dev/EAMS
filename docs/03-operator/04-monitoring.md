# 监控指南（小白版）

> 属于：03-operator | 类型：evergreen | 最后更新：2026-08-17
> 本文件面向不熟悉 Linux/数据库的新手运维，按「看什么、怎么看、什么算正常」来写。

---

## 一、怎么知道系统是不是正常的（健康检查）

### 1. API 服务是否活着

```bash
curl http://localhost:5106/api/dashboard
```

- **正常**：返回一段 JSON 数据（不是空白、不是报错）
- **异常**：连接拒绝 / 超时 → 服务没起来

### 2. 数据库能否连上

```bash
psql -h localhost -U postgres -d eams2026 -c "SELECT 1"
```

- **正常**：返回一个数字 `1`
- **异常**：提示连接失败 → 数据库服务没启动

---

## 二、每天/每周该盯的指标（对照表）

| 看什么 | 命令 | 什么时候要警惕 |
|--------|------|----------------|
| API 服务状态 | `systemctl status eams-api` | 显示 `failed` / `inactive` |
| 端口是否在监听 | `ss -tlnp \| grep 5106` | 没有输出（端口没开） |
| 磁盘空间 | `df -h /var/www/eams` | 使用率 **> 85%**（快满了） |
| 数据库连接数 | `SELECT count(*) FROM pg_stat_activity` | 超过 **80**（太多连接） |
| 日志报错 | `grep -c "Error\|Fatal" logs/eams2026-*.log` | 每小时新增 **> 10** 条 |

> 不熟悉命令也没关系：只要定期跑一下这几条，看到「异常」那列的情况就叫维护人员。

---

## 三、服务日常操作（启动/停止/查看日志）

```bash
# 看服务当前状态（是不是在运行）
systemctl status eams-api

# 重启服务（改了配置、升级后用）
systemctl restart eams-api

# 实时看日志（报错时观察）
journalctl -u eams-api -f
```

> 按 `Ctrl+C` 退出实时日志查看。
> **重启后记得验证**：回到第一节跑一次健康检查，确认恢复正常。

---

## 四、数据库慢查询监控（进阶，生产建议启用）

> 依赖 `pg_stat_statements` 扩展，启用步骤见 `docs/02-deployer/05-database-init.md` 第 5 节。
> 启用后，运行下面 SQL 看最慢的 10 条查询：

```sql
SELECT round(total_exec_time/1000) AS total_ms, calls, round(mean_exec_time::numeric,1) AS mean_ms,
       left(query, 90) AS q
FROM pg_stat_statements
ORDER BY total_exec_time DESC LIMIT 10;
```

- 正常：没有单条 `total_ms` 异常巨大（如几万毫秒）的查询
- 异常：某条查询持续很慢 → 记下 SQL 文本反馈给开发人员
