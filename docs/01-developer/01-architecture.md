# EAMS2026 系统架构

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 整体架构

四层架构 + 前端 SPA，依赖方向严格单向：

```
┌───────────────────────────────────────────────────────────────┐
│                   前端 (Vue 3 SPA)                             │
│  Router → Pinia → Element Plus / VTable → Axios → API        │
└──────────────────────┬────────────────────────────────────────┘
                       │ HTTP/JSON (REST API)
┌──────────────────────┼────────────────────────────────────────┐
│              后端 (.NET 8 :5106)                               │
│  ┌────────────────────────────────────────────────────────┐   │
│  │ API 层 (EAMS2026.Api)                                  │   │
│  │ Controllers / Middleware / Hubs / JSON Config           │   │
│  └────────────┬───────────────────────────────────────────┘   │
│  ┌────────────▼───────────────────────────────────────────┐   │
│  │ 应用层 (EAMS2026.Application)                          │   │
│  │ 服务接口 + 实现 / DTO / DI 注册                         │   │
│  └────────────┬───────────────────────────────────────────┘   │
│  ┌────────────▼───────────────────────────────────────────┐   │
│  │ 基础设施层 (EAMS2026.Infrastructure)                   │   │
│  │ 存储/外部服务/授权/工具服务                              │   │
│  └────────────┬───────────────────────────────────────────┘   │
│  ┌────────────▼───────────────────────────────────────────┐   │
│  │ 领域层 (EAMS2026.Domain)                               │   │
│  │ 实体 / 枚举 / 仓储接口 / DTO                           │   │
│  └────────────────────────────────────────────────────────┘   │
└──────────────────────┬────────────────────────────────────────┘
                       │ TCP 5432          │ TCP 1433
          PostgreSQL    │                   │ SQL Server (HWATT/U8)
```

## 2. 依赖方向

```
EAMS2026.Api → EAMS2026.Application → EAMS2026.Domain
             → EAMS2026.Infrastructure → EAMS2026.Application → EAMS2026.Domain
EAMS2026.Web  ←→ API (HTTP/JSON via Vite Proxy → :5106)
```

## 3. 中间件管道

```
ExceptionMiddleware (全局异常捕获)
  → Swagger (仅开发)
  → ResponseCompression (Gzip)
  → Cors (LanAccess)
  → Authentication (JwtBearer)
  → Authorization (PermissionHandler)
  → OperationLogMiddleware (操作日志记录)
  → Controllers
  → ImportHub (SignalR)
```

## 4. 关键设计决策

| 决策 | 说明 |
|------|------|
| DDD 分层 | 领域层无框架依赖，仅纯 C# 实体和接口 |
| Dapper ORM | 轻量级，手写 SQL，完全控制查询性能 |
| 参数化 SQL | 所有 SQL 查询使用参数化，防 SQL 注入 |
| JWT 无状态认证 | Token 存 localStorage，服务端无 Session |
| RBAC + 数据权限 | 角色权限 + 数据范围双重控制 |
| SignalR 实时推送 | 考勤导入进度实时推送前端 |
| VTable 表格 | 替代 el-table 和 jQuery pivottable，统一表格组件 |
