# 配置文件说明

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## appsettings.json 结构

```json
{
  "EAMS": {
    "Version": "v0.5.2026.0730",
    "BuildDate": "2026-06-29"
  },
  "Serilog": { /* 日志配置 */ },
  "ConnectionStrings": {
    "DefaultConnection": "Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=your_password",
    "HwattConnection": "Server=db;Database=HWATT;User ID=sa;Password=***;TrustServerCertificate=True"
  },
  "ErpSettings": {
    "AccountSet": "008",
    "DataSourceName": "erp_u871_currentYear"
  },
  "Jwt": {
    "SecretKey": "must_be_at_least_32_characters_long!",
    "Issuer": "EAMS2026",
    "Audience": "EAMS2026",
    "ExpireMinutes": 1440
  },
  "DingTalk": {
    "AppKey": "your_appkey",
    "AppSecret": "your_appsecret"
  },
  "HwattImport": {
    "BrchId": 3,
    "DefaultSyncStartDate": "2024-01-01",
    "BatchDays": 7
  },
  "Dashboard": {
    "RecentLogLimit": 10
  }
}
```

## 各字段说明

### ConnectionStrings

| 键 | 说明 | 必填 |
|----|------|------|
| DefaultConnection | PostgreSQL 主库连接串 | ✅ |
| HwattConnection | HWATT 考勤机 SQL Server 连接串 | HWATT 导入时需要 |

### Jwt

| 键 | 说明 | 默认值 | 必填 |
|----|------|--------|------|
| SecretKey | Token 签名密钥，≥32 字符 | - | ✅ |
| Issuer | 签发者 | EAMS2026 | - |
| Audience | 受众 | EAMS2026 | - |
| ExpireMinutes | Token 过期分钟数 | 1440 | - |

### ErpSettings

| 键 | 说明 | 默认值 |
|----|------|--------|
| AccountSet | U8 账套编码 | 008 |
| DataSourceName | 数据源名称（用于从 erp_rpt_datasource 表查找连接串） | erp_u871_currentYear |

### DingTalk

| 键 | 说明 |
|----|------|
| AppKey | 钉钉应用 AppKey |
| AppSecret | 钉钉应用 AppSecret |

### HwattImport

| 键 | 说明 | 默认值 |
|----|------|--------|
| BrchId | HWATT 分公司 ID | 3 |
| DefaultSyncStartDate | 首次同步起始日期 | 2024-01-01 |
| BatchDays | 每批同步天数 | 7 |

## 示例配置（appsettings.example.json）

项目提供脱敏后的示例配置 `appsettings.example.json`，复制后修改敏感字段即可使用。
