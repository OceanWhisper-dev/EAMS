# 日志说明

> 属于：03-operator | 类型：evergreen | 最后更新：2026-07-02

---

## 日志位置

| 日志 | 路径 | 格式 |
|------|------|------|
| 应用日志 | `logs/eams2026-{yyyyMMdd}.log` | 文本文件，每日滚动 |
| 系统日志 | `journalctl -u eams-api`（Linux systemd） | journal 格式 |

## 日志级别

| 级别 | 说明 |
|------|------|
| Information | 正常操作信息 |
| Warning | 潜在问题 |
| Error | 业务或系统错误 |
| Fatal | 致命错误，需立即处理 |

## 日志配置（appsettings.json）

```json
"Serilog": {
  "MinimumLevel": {
    "Default": "Information",
    "Override": { "Microsoft.AspNetCore": "Warning" }
  },
  "WriteTo": [
    { "Name": "Console" },
    {
      "Name": "File",
      "Args": {
        "path": "logs/eams2026-.log",
        "rollingInterval": "Day",
        "retainedFileCountLimit": 30
      }
    }
  ]
}
```

默认保留 30 天日志，可根据磁盘空间调整 `retainedFileCountLimit`。

## 操作日志（数据库）

路径：`/system/operation-log`

记录所有用户操作（登录/增删改查），包含：
- 操作人、IP 地址
- 操作模块、操作类型
- 操作详情
- 操作时间
