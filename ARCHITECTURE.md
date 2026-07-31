# EAMS2026 架构设计文档

> **文档版本**: v0.4.2026.0630 | **项目版本**: v0.4.2026.0630 | **更新日期**: 2026-06-30

---

## 1. 总体架构

### 1.1 架构图

```
┌──────────────────────────────────────────────────────────────────────────┐
│                          客户端 (Browser)                                 │
│               Vue 3 + Element Plus + ECharts + VTable                    │
├──────────────────────────────────────────────────────────────────────────┤
│         Nginx 反向代理（/api → :5106, /hubs → :5106 WebSocket）          │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌────────────────── EAMS2026.Api (ASP.NET Core 8) ───────────────────┐  │
│  │                                                                      │  │
│  │  Controllers (API 入口)   Middleware (异常/日志)   Hubs (SignalR)    │  │
│  │      ↓注入                      ↓                       ↓            │  │
│  │  ┌────────── EAMS2026.Application ──────────┐                       │  │
│  │  │  Services (业务逻辑)   Interfaces (服务接口) │                       │  │
│  │  └──────────────┬────────────────────────────┘                       │  │
│  │                 ↓依赖                                                  │  │
│  │  ┌────────── EAMS2026.Domain ────────────────┐                       │  │
│  │  │  Entities (实体)  Enums (枚举)  Repository │                       │  │
│  │  │  Interfaces (仓储接口)                      │                       │  │
│  │  └──────────────┬────────────────────────────┘                       │  │
│  │                 ↓实现                                                  │  │
│  │  ┌────── EAMS2026.Infrastructure ────────────┐                       │  │
│  │  │  Repositories  DB  ConnectionFactories     │                       │  │
│  │  │  External Services (钉钉/HWATT)            │                       │  │
│  │  └────────────────────────────────────────────┘                       │  │
│  └──────────────────────────────────────────────────────────────────────┘  │
│                                                                          │
├──────────────────────────────────────────────────────────────────────────┤
│                        数据库层                                           │
│    PostgreSQL (主库)     SQL Server (U8 ERP)     SQL Server (HWATT)      │
└──────────────────────────────────────────────────────────────────────────┘
```

### 1.2 各层职责

| 层级 | 项目 | 职责 | 关键约束 |
|------|------|------|----------|
| **API** | EAMS2026.Api | 路由映射、请求/响应处理、认证授权、中间件、SignalR | 不包含业务逻辑，仅做参数校验和响应格式化 |
| **Application** | EAMS2026.Application | 业务逻辑编排、DTO 转换、跨仓储调用 | 不直接依赖基础设施实现，仅依赖接口 |
| **Domain** | EAMS2026.Domain | 核心业务实体、枚举、仓储接口定义 | 不依赖其他层，纯 POCO 实体 |
| **Infrastructure** | EAMS2026.Infrastructure | 仓储实现、数据库连接、外部服务调用 | 实现 Domain 层定义的接口 |

---

## 2. 依赖注入体系

### 2.1 注册流程

```csharp
// Program.cs
builder.Services.AddApplication();      // 注册应用层服务
builder.Services.AddInfrastructure(config);  // 注册基础设施层
```

### 2.2 Service 注册（Application/DependencyInjection.cs）

| 生命周期 | 服务 | 实现 |
|----------|------|------|
| Singleton | `IImportTaskService` | `ImportTaskService` |
| Scoped | `IAuthService` | `AuthService` |
| Scoped | `IUserService` | `UserService` |
| Scoped | `IDepartmentService` | `DepartmentService` |
| Scoped | `IEmployeeService` | `EmployeeService` |
| Scoped | `IRoleService` | `RoleService` |
| Scoped | `IPermissionService` | `PermissionService` |
| Scoped | `IDictService` | `DictService` |
| Scoped | `IMessageService` | `MessageService` |
| Scoped | `IDashboardService` | `DashboardService` |
| Scoped | `IDashboardConfigService` | `DashboardConfigService` |
| Scoped | `IAttendanceService` | `AttendanceService` |
| Scoped | `IAttendanceCalculationService` | `AttendanceCalculationService` |
| Scoped | `IDataPermissionService` | `DataPermissionService` |
| Scoped | `IVouchModifyService` | `VouchModifyService` |

### 2.3 Infrastructure 注册（Infrastructure/DependencyInjection.cs）

| 生命周期 | 注册内容 |
|----------|----------|
| Singleton | `DbConnectionFactory`（PostgreSQL 连接工厂） |
| Singleton | `HwattConnectionFactory`（SQL Server HWATT 连接工厂） |
| Singleton | `ErpConnectionFactory`（动态 ERP 数据源连接工厂） |
| Scoped | 所有 Repository（~15 个仓储实现） |
| Scoped | `IJwtService`、`ExcelService`、`PrintService`、`DynamicDataEngine` |
| Scoped (HttpClient) | `IDingTalkService`（钉钉 API 调用） |
| Scoped | `BackgroundTaskService`（后台任务队列，同时注册为 `IHostedService`） |
| Singleton (Options) | `DingTalkOptions`、`HwattImportOptions`、`DashboardOptions` |

---

## 3. 认证与授权体系

### 3.1 JWT 认证流程

```
用户登录 POST /api/auth/login
    ↓
AuthService.LoginAsync()
    → 查询用户 + BCrypt.Verify(明文密码, PasswordHash)
    → 生成 JWT Token（包含 sub/name/role claims）
    → 返回 LoginResponse（含 token/roles/permissions/forceChangePassword）
    ↓
前端存储到 Pinia + localStorage
    ↓
后续请求 Axios 拦截器自动附加 Authorization: Bearer <token>
    ↓
后端 JWT 中间件验证签名、过期时间、Issuer、Audience
```

### 3.2 权限检查流程（后端）

```
[Authorize(Policy = "erp-report")]
    ↓
PermissionHandler.HandleRequirementAsync()
    → 获取用户所有角色
    → 超级管理员（super_admin）→ 直接放行
    → 遍历角色关联的权限编码
    → 检查是否包含策略对应的权限编码
    → 有则放行，无则 403 Forbidden
```

### 3.3 权限检查流程（前端）

```
v-permission="'erp:report'"
    ↓
permission 指令 mounted/updated
    → authStore.hasPermission(code)
    → super_admin 直接返回 true
    → 否则检查 permissions 数组中是否包含该编码
    → 无权限则 display: none 隐藏元素
```

### 3.4 SignalR 认证

SignalR WebSocket 连接无法发送 HTTP Header，通过 Query String `access_token` 传递 Token：

```csharp
options.Events = new JwtBearerEvents
{
    OnMessageReceived = context =>
    {
        var accessToken = context.Request.Query["access_token"];
        if (!string.IsNullOrEmpty(accessToken) && path.StartsWithSegments("/hubs"))
            context.Token = accessToken;
    }
};
```

---

## 4. 数据层架构

### 4.1 多数据源策略

| 数据源 | 数据库类型 | 用途 | 连接工厂 |
|--------|-----------|------|----------|
| DefaultConnection | PostgreSQL | 主库：所有业务表 | `DbConnectionFactory` |
| HwattConnection | SQL Server | HWATT 考勤打卡原始数据 | `HwattConnectionFactory` |
| U8 ERP（动态） | SQL Server | ERP 销售订单/发货单/客户 | `ErpConnectionFactory` |
| 自定义数据源 | PostgreSQL/SQL Server | 报表模块动态配置的数据源 | `DynamicDataEngine` |

### 4.2 报表数据源动态查询

```
用户选择数据源 → 执行报表
    ↓
ReportService.ExecuteReportAsync()
    → 通过 DynamicDataEngine 或 ReportDataSource 获取连接
    → CreateDataSourceConnectionAsync(datasource)
    → 根据 dbType 创建 NpgsqlConnection / SqlConnection
    → 支持的查询类型：sql / proc / table
    → 执行 SQL + 参数化查询
    → 结果映射为 List<Dictionary<string, object?>>
```

---

## 5. 考勤数据处理流程

### 5.1 HWATT 数据同步

```
HWATT 员工同步
    ↓
HwattImportService.SyncEmployeesAsync()
    → 连接 HWATT SQL Server
    → 查询 Person 表
    → 与本地 AttendanceEmployees 比对
    → 增量同步（新增 + 更新）
    ↓
HWATT 打卡记录同步
    ↓
HwattImportService.SyncCardRecordsAsync(startDate, endDate)
    → 分批查询 HWATT ICData/ICRecords 表
    → 写入本地的 AttendanceEventDeclared 表
```

### 5.2 后台导入任务

```
POST /api/attendance/hwatt/import-all-records
    ↓
BackgroundTaskService.Enqueue(task)
    ↓
后台线程消费队列:
    1. 分批从 HWATT 查询打卡记录
    2. 通过 SignalR ImportHub 推送进度
    3. 前端通过 ImportHub.JoinTaskGroup 订阅进度
    4. 同步完成后更新任务状态
```

### 5.3 考勤计算流程

```
AttendanceCalculationService.CalculateAttendance(employeeId, startDate, endDate)
    ↓
1. 读取该员工在此时间范围内的排班计划（EmployeeRefSchemeClass）
2. 读取打卡事件（AttendanceEventDeclared）
3. 按日匹配日类型（DayType）：工作日/周末/节假日
4. 匹配计划标准时间（PlanTime）
5. 计算偏移量（BOffset/EOffset）和偏移费用（BOffsetFee/EOffsetFee）
6. 按 FeeCalculator 规则计算总费用
7. 输出 AttendanceReport 报表
```

---

## 6. ERP 单据修改逻辑

### 6.1 数据流

```
前端 → VouchModifyController
    ↓
VouchModifyService (业务逻辑)
    ↓
IVouchModifyRepository (U8 ERP 直接 SQL 操作)
    ↓
ErpConnectionFactory → SqlConnection → U8 ERP 数据库
```

### 6.2 修改规则

| 操作 | 前提条件 | 数据库表 |
|------|----------|----------|
| 修改订单客户 | 订单已审核的发货单数量 = 0 | SO_SOMain（订单）Dispatch (发货单) |
| 修改发货单客户 | 发货单未审核 | Dispatch |
| 修改发货单日期 | 发货单未审核 | Dispatch |
| 批量修改日期 | 单个校验单据状态 | Dispatch |

### 6.3 安全控制

- 所有修改必须先校验客户编码在 U8 Customer 表中存在（`GetCustomerReferenceAsync`）
- 已审核单据不可修改
- 每笔修改记录写入 `VouchModifyLogs` 表（who/when/what changed）
- 批量操作逐条处理，失败项记录到 `BatchFailItem` 中，不中断整个批次

---

## 7. 报表引擎

### 7.1 架构

```
ReportService (核心引擎)
    ↓
DynamicDataEngine / IDbConnection
    ↓
动态 SQL 生成器:
    → 过滤条件拼接 (BuildFilterConditions)
    → ORDER BY 拼接 (BuildOrderByClause)
    → 参数化查询 (Dapper DynamicParameters)
    ↓
结果转换:
    → ConvertRowsToColumns (dynamic → List<Dictionary>)
    → ApplyFieldPermissions (字段级权限)
    → ComputeSummaryValues (汇总行)
    ↓
输出:
    → ReportExecuteResult { Columns, Rows, Summary, Charts }
    → CSV/Excel 导出 (ExportToCsv / EPPlus)
```

### 7.2 权限控制

| 权限类型 | 控制粒度 | 实现方式 |
|----------|----------|----------|
| 访问权限 | 报表级 | `ReportPermissions` 表：谁可以查看/管理 |
| 字段权限 | 字段级 | `ReportFieldPermissions` 表：隐藏敏感字段 |
| 书签 | 用户级 | `ReportBookmarks`：用户收藏报表 |

### 7.3 透视表

```
用户在前端拖拽配置：
    → rowFields: 行维度
    → columnFields: 列维度
    → valueFields: 值字段（聚合方式：sum/avg/count）
    ↓
前端完成聚合计算（VTable 内置能力）
    ↓
保存 → 分享给其他用户
```

---

## 8. 前端架构细节

### 8.1 状态管理

```
Pinia Stores
├── auth.ts
│   ├── token/username/employeeName/userId (localStorage 持久化)
│   ├── roles/permissions (权限集合)
│   ├── forceChangePassword (强制改密标志)
│   ├── isLoggedIn / isAdmin (计算属性)
│   ├── login() / logout() / hasPermission()
│   └── clearForceChange()
└── tabs.ts
    ├── tabs (多标签页列表)
    ├── addTab() / removeTab() / reset()
    └── keep-alive 缓存支持的组件名
```

### 8.2 Axios 请求封装

```
request (Axios 实例)
├── baseURL: import.meta.env.VITE_API_BASE ?? '/api'
├── timeout: 30s
├── 请求拦截器: 自动携带 Bearer Token
└── 响应拦截器:
    ├── success=false → ElMessage.error 并 reject
    ├── 401 非登录请求 → 自动登出跳转 /login
    └── 其他错误 → ElMessage.error 提示
```

### 8.3 多标签页实现

```
MainLayout
├── 左侧：可折叠侧边栏（Element Plus el-menu）
├── 顶部：用户信息 + 消息通知（30s 轮询未读数）
├── TabBar 组件：浏览器风格多标签页
├── Main 区域：<keep-alive :include="keepAliveNames">
│   └── <router-view />（缓存访问过的页面）
└── 路由切换时自动 addTab()
```

---

## 9. 中间件管道

```
Request In
    │
    ▼
┌────────────────────────────────────────────────────┐
│ ExceptionMiddleware (全局异常捕获)                   │
│ → try { await _next() }                             │
│ → catch → 统一 JSON 错误响应（404/401/400/500）     │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ Swagger UI (仅开发环境)                             │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ ResponseCompression (Gzip)                          │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ CORS LanAccess                                      │
│ → 开发环境: 允许所有来源 + AllowCredentials          │
│ → 生产环境: 从配置读取 AllowedOrigins                │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ Authentication (JWT Bearer)                         │
│ → 验证 Token 签名 / 过期时间 / Issuer / Audience    │
│ → SignalR: 从 Query String 读取 access_token        │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ Authorization (Policy-based)                        │
│ → super_admin / department / employee / ...等策略   │
│ → PermissionHandler 校验用户权限编码                 │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────────────┐
│ OperationLogMiddleware (操作日志记录)                │
│ → 跳过静态资源 + 登录请求 + 日志自身查询             │
│ → 提取 Module/Operation/Description/IP              │
│ → 写入 OperationLogs 表                             │
└────────────────────┬───────────────────────────────┘
                     │
                     ▼
            Controllers / Hubs
```

---

## 10. 部署架构

```
┌──────────────┐    ┌──────────────┐
│   用户浏览器   │    │  管理员/运维   │
└──────┬───────┘    └──────┬───────┘
       │                   │
       ▼                   ▼
┌──────────────────────────────────────┐
│         Nginx (反向代理)               │
│  /api/* → http://localhost:5106       │
│  /hubs/* → http://localhost:5106 (WS) │
│  /* → static files (dist 目录)        │
└──────────────────┬───────────────────┘
                   │
                   ▼
┌──────────────────────────────────────┐
│   Kestrel (ASP.NET Core) :5106       │
│   EAMS2026.Api.dll                   │
└──────────────────┬───────────────────┘
                   │
        ┌──────────┼──────────┐
        ▼          ▼          ▼
   PostgreSQL   SQL Server  SQL Server
   (eams2026)   (U8 ERP)     (HWATT)
```

### 部署脚本流程

```
publish.ps1
    1. dotnet publish -c Release src/EAMS2026.Api
    2. npm run build (在 src/EAMS2026.Web)
    3. 打包发布目录
    4. 通过 SCP 上传目标服务器
    5. SSH 执行服务重启
```

---

## 11. 安全设计

| 安全维度 | 实现方式 |
|----------|----------|
| 认证 | JWT Bearer Token（HMAC-SHA256） |
| 密码存储 | BCrypt 哈希（`bcrypt.net-next` v4.2） |
| 授权 | RBAC + Policy-based + `[Authorize]` 特性 |
| 数据权限 | 角色级数据可见范围（ALL / DEPARTMENT） |
| XSS 防御 | Token 存储在 localStorage（当前），建议迁移 httpOnly Cookie |
| SQL 注入 | Dapper 参数化查询（`DynamicParameters`） |
| CORS | 开发环境允许所有来源；生产环境白名单 |
| 防暴力登录 | 目前未实现登录锁定 |
| 日志审计 | 自动记录所有业务操作的 OperationLog |

---

## 12. 开发环境

### 12.1 本地开发端口

| 服务 | 端口 | 说明 |
|------|------|------|
| API (Kestrel) | 5106 | ASP.NET Core 监听 `0.0.0.0:5106` |
| 前端 (Vite Dev) | 5173 | Vite 开发服务器 |
| PostgreSQL | 5432 | 默认数据库端口 |

### 12.2 配置文件优先级

```
appsettings.json（基础配置）
  ← appsettings.Development.json（开发环境覆盖）
  ← 环境变量（最高优先级）
```

### 12.3 前端 .env 变量

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `VITE_API_BASE` | `/api` | API 请求前缀（Vite 代理） |
| `VITE_API_TIMEOUT` | `30000` | 请求超时毫秒数 |

---

## 13. 关键技术约定

### 13.1 命名规范

| 类型 | 规范 | 示例 |
|------|------|------|
| Solution 项目 | EAMS2026.{Layer} | EAMS2026.Api |
| Controller | {Module}Controller | UserController |
| Service | {Module}Service | UserService |
| Repository | {Entity}Repository | UserRepository |
| 接口前缀 | I | IUserService |
| 异步方法 | Async 后缀 | GetUsersAsync |
| 路由 | 小写 kebab-case | `api/vouch-modify/dispatch/date` |

### 13.2 响应格式

```json
// 成功
{ "success": true, "data": {}, "message": "操作成功" }

// 失败
{ "success": false, "message": "错误原因" }

// 分页
{ "success": true, "data": { "items": [], "total": 100, "page": 1, "pageSize": 20 } }
```

### 13.3 错误处理

业务异常通过 Controller 返回 Fail(message)，系统异常通过 ExceptionMiddleware 统一处理。

---

## 14. 外部依赖

| 依赖 | 用途 |
|------|------|
| 钉钉开放平台 API | 同步员工信息、打卡记录 |
| HWATT 考勤系统（SQL Server） | 原始刷卡数据 |
| U8 ERP（SQL Server） | 销售订单、发货单、客户参照 |

---

## 15. 演进方向

1. **Token 安全升级**：从 localStorage 迁移到 httpOnly Cookie
2. **登录安全增强**：添加登录失败次数锁定 + 验证码
3. **报表能力增强**：添加更多图表类型和仪表盘
4. **考勤优化**：更智能的排班自动推荐
5. **消息通知**：支持 WebSocket 实时通知替代轮询
6. **国际化**：完整的中英文切换支持
