# 配置 Schema

> 属于：05-llm | 类型：version-locked | 文档版本：v0.8.26289.08010

---

## appsettings.json 完整结构

```json
{
  "EAMS": {
    "Version": "v0.8.26289.08010",
    "BuildDate": "2026-06-29"
  },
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
          "retainedFileCountLimit": 30,
          "outputTemplate": "{Timestamp:yyyy-MM-dd HH:mm:ss.fff zzz} [{Level:u3}] {SourceContext} {Message:lj}{NewLine}{Exception}"
        }
      }
    ]
  },
  "AllowedHosts": "*",
  "Urls": "http://0.0.0.0:5106",
  "ConnectionStrings": {
    "DefaultConnection": "Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=***",
    "HwattConnection": "Server=db;Database=HWATT;User ID=sa;Password=***;TrustServerCertificate=True"
  },
  "ErpSettings": {
    "AccountSet": "008",
    "DataSourceName": "erp_u871_currentYear"
  },
  "Jwt": {
    "SecretKey": "【必改】≥32字符的签名密钥",
    "Issuer": "EAMS2026",
    "Audience": "EAMS2026",
    "ExpireMinutes": 1440
  },
  "DingTalk": {
    "AppKey": "【钉钉应用 AppKey】",
    "AppSecret": "【钉钉应用 AppSecret】",
    "AttendanceGroupName": "考勤组",
    "DepartmentUserPageSize": 100,
    "AttendancePageSize": 50,
    "MaxRetries": 5,
    "RetryBaseDelayMs": 1000,
    "TokenExpireBufferSeconds": 7000,
    "AttendanceBatchDays": 7
  },
  "HwattImport": {
    "BrchId": 3,
    "DefaultSyncStartDate": "2024-01-01",
    "BatchDays": 7
  },
  "Dashboard": {
    "RecentLogLimit": 10
  },
  "Cors": {
    "AllowedOrigins": ["http://localhost:5173", "http://192.168.101.32:8266"]
  }
}
```

## 各 section 用途

| Section | 读取方式 | 绑定类 | 用途 |
|---------|---------|--------|------|
| EAMS | `config["EAMS:Version"]` | - | 版本信息 |
| Serilog | `ReadFrom.Configuration()` | - | 日志配置 |
| ConnectionStrings | `config.GetConnectionString("Default")` | - | 数据库连接 |
| ErpSettings | `config.GetSection("ErpSettings")` | - | ERP 账套配置 |
| Jwt | `config.GetSection("Jwt")` | - | JWT 认证配置 |
| DingTalk | `config.GetSection("DingTalk")` | DingTalkOptions | 钉钉集成配置 |
| HwattImport | `config.GetSection("HwattImport")` | HwattImportOptions | HWATT 导入配置 |
| Dashboard | `config.GetSection("Dashboard")` | DashboardOptions | 仪表盘配置 |
| Cors | `config.GetSection("Cors:AllowedOrigins")` | string[] | CORS 白名单 |
