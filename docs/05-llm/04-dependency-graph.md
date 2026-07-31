# 依赖关系图

> 属于：05-llm | 类型：evergreen | 最后更新：2026-07-02

---

## 项目依赖

```
EAMS2026.sln
├── EAMS2026.Api
│   ├── EAMS2026.Application
│   │   └── EAMS2026.Domain
│   ├── EAMS2026.Infrastructure
│   │   ├── EAMS2026.Application
│   │   │   └── EAMS2026.Domain
│   │   └── EAMS2026.Domain
│   └── EAMS2026.Domain
│
└── EAMS2026.Web (独立 SPA)
    └── API via HTTP/JSON → EAMS2026.Api
```

## NuGet 包

| 包 | 项目 | 用途 |
|----|------|------|
| Npgsql 10.0.2 | Infrastructure | PostgreSQL 驱动 |
| Dapper 2.1.79 | Infrastructure | ORM |
| BCrypt.Net-Next 4.2.0 | Infrastructure | 密码哈希 |
| Serilog.AspNetCore 10.0.0 | Api/Infrastructure | 日志 |
| EPPlus 8.5.4 | Infrastructure | Excel |
| Swashbuckle.AspNetCore 6.6.2 | Api | Swagger |
| PuppeteerSharp 25.0.4 | Infrastructure | PDF 打印 |
| Microsoft.Data.SqlClient 5.2.2 | Infrastructure | SQL Server 驱动 |
| System.Data.SqlClient 4.9.1 | Infrastructure | SQL Server 2005 兼容 |
| System.Data.Odbc 8.0.0 | Infrastructure | ODBC 兼容 |

## npm 包

| 包 | 用途 |
|----|------|
| vue 3.5.13 | 前端框架 |
| vue-router 4.5.0 | 路由 |
| pinia 3.0.0 | 状态管理 |
| element-plus 2.9.0 | UI 组件库 |
| @visactor/vue-vtable | 表格+透视表 |
| echarts 6.1.0 | 图表 |
| axios 1.7.0 | HTTP |
| @microsoft/signalr | 实时通信 |
| xlsx 0.18.5 | Excel 处理 |

## 外部服务依赖

```
EAMS2026
├── PostgreSQL (eams2026) — 主库
├── SQL Server (HWATT)     — 考勤打卡数据（只读）
├── SQL Server (U8 ERP)    — ERP 数据（只读）
└── DingTalk API           — 钉钉考勤同步
```
