# EAMS2026 企业管理系统

> **版本**: v0.8.26290.08012 | **构建日期**: 2026-10-17 | **状态**: 开发中

---

## 📋 项目概述

EAMS2026（Enterprise Attendance Management System 2026）是一套基于 .NET 8 + Vue 3 的企业管理系统，核心功能覆盖**考勤管理**、**ERP 单据辅助修改**、**自定义报表系统**以及**系统权限管理**四大模块。

### 技术栈

| 层级 | 技术 | 版本 |
|------|------|------|
| **后端框架** | .NET 8 (ASP.NET Core) | 8.0 |
| **ORM** | Dapper | 2.1.79 |
| **数据库** | PostgreSQL (主库) / SQL Server (HWATT/U8 ERP) | - |
| **认证** | JWT Bearer + BCrypt 密码哈希 | - |
| **实时通信** | SignalR | - |
| **前端框架** | Vue 3.5 + TypeScript | ~5.7 |
| **UI 组件库** | Element Plus | 2.9 |
| **状态管理** | Pinia | 3.0 |
| **路由** | Vue Router 4 | 4.5 |
| **HTTP 客户端** | Axios + Vite Proxy | - |
| **图表** | ECharts 6 | 6.1 |
| **表格** | VTable | 1.26 |
| **日志** | Serilog (文件 + 控制台) | - |

### 项目结构

```
eams2026/
├── src/
│   ├── EAMS2026.Api/              # API 层（Controllers / Middleware / Hubs）
│   ├── EAMS2026.Application/      # 应用层（Services / DTOs / Interfaces）
│   ├── EAMS2026.Domain/           # 领域层（Entities / Enums / Repository Interfaces）
│   ├── EAMS2026.Infrastructure/   # 基础设施层（Data / Repositories / External Services）
│   └── EAMS2026.Web/              # Vue 3 前端
├── scripts/                        # 部署脚本与数据库迁移
│   ├── deploy-lxc131.ps1          # 部署到测试环境（lxc131）
│   ├── deploy-lxc132.ps1          # 部署到测试环境（lxc132）
│   ├── deploy-lxc137.ps1          # 部署到测试环境（lxc137）
│   ├── deploy-production.ps1      # 部署到生产环境
│   ├── publish.ps1                # 发布脚本（编译 + 前端构建）
│   ├── db-diff.ps1                # 数据库差异对比
│   ├── backup.ps1                 # 数据库备份
│   ├── sync-from-production.ps1   # 从生产环境同步
│   ├── tax-data-sync.ps1          # 税票数据同步（历史税票/基础数据）
│   ├── deploy-sdzc.ps1            # 政采订单静态站部署（web-static/sdzcOrder）
│   └── README.md                  # 脚本清单与归档索引（废弃脚本见 backups/）
├── web-static/                     # 大体积静态资源（gitignore）：政采订单站 sdzcOrder/
└── .gitignore
```

---

## 🏗️ 四层架构

采用经典的 **DDD 四层架构**，各层职责明确：

```
┌──────────────────────────────────────────┐
│           EAMS2026.Api (API层)            │
│  Controllers / Middleware / Hubs / JWT    │
├──────────────────────────────────────────┤
│       EAMS2026.Application (应用层)        │
│  Service Interfaces / Service Impls      │
├──────────────────────────────────────────┤
│         EAMS2026.Domain (领域层)           │
│  Entities / Enums / Repository Interfaces │
├──────────────────────────────────────────┤
│     EAMS2026.Infrastructure (基础设施层)    │
│  Repository Impls / DB / External APIs    │
└──────────────────────────────────────────┘
```

### 依赖方向

- **API 层 → 应用层**（通过接口注入 Service）
- **应用层 → 领域层**（依赖实体和仓储接口）
- **基础设施层 → 领域层**（实现仓储接口）
- **Infrastructure 注册连接到 Application → API（通过 DI）**

---

## 🔐 认证与授权

### JWT 认证

- 使用 HMAC-SHA256 签名，`SecretKey`≥32 字符
- Token 有效期：1440 分钟（24 小时）
- 支持通过 URL Query String（`access_token`）传递 Token，供 SignalR WebSocket 使用
- Token Payload 包含：`sub`（用户ID）`name`（用户名）`role`（角色编码列表）

### RBAC 权限模型

```
用户 → 角色（多对多）→ 权限（多对多）
```

- **超级管理员**：角色编码 `super_admin`，绕过所有权限检查
- **权限类型**：Menu（菜单）/ Button（按钮）/ Api（接口）
- **数据权限**：ALL（全部可见）/ DEPARTMENT（仅本部门可见）
- 前端通过 `v-permission` 指令控制元素可见性
- 后端通过 `[Authorize(Policy = "module_code")]` 策略授权

### 后端权限策略

| 策略编码 | 对应模块 |
|----------|----------|
| `department` | 部门管理 |
| `employee` | 员工管理 |
| `user` | 用户管理 |
| `role` | 角色管理 |
| `permission` | 权限管理 |
| `dict` | 字典管理 |
| `dashboard-config` | 仪表盘配置 |
| `operation-log` | 操作日志 |
| `message` | 消息管理 |
| `attendance` | 考勤管理 |
| `data-permission` | 数据权限 |
| `erp-report` | ERP 报表 |
| `erp-vouchmodify` | ERP 单据修改 |
| `erp-settings` | ERP 设置 |

---

## 🗄️ 数据库

### 主库（PostgreSQL - eams2026）

系统核心数据存储，包含所有业务实体。

#### 系统管理模块表

| 表 | 说明 |
|----|------|
| `Departments` | 部门（支持树形层级，`ParentId` 自引用） |
| `Employees` | 员工信息（关联部门） |
| `Users` | 系统用户（BCrypt 密码哈希，关联员工） |
| `Roles` | 角色（`super_admin` 为超级管理员保留编码） |
| `Permissions` | 权限（Menu/Button/Api 三种类型，树形结构） |
| `RolePermissions` | 角色-权限关联表 |
| `UserRoles` | 用户-角色关联表 |
| `DictTypes` | 字典类型 |
| `DictItems` | 字典项 |
| `OperationLogs` | 操作日志 |
| `Messages` | 站内消息（支持回复链） |
| `DashboardWidgets` | 仪表盘组件配置 |
| `DataPermissionRules` | 数据权限规则 |

#### 考勤模块表

| 表 | 说明 |
|----|------|
| `AttendanceEmployees` | 考勤员工（对接 HWATT/钉钉） |
| `AttendanceDayTypes` | 考勤日类型（如：工作日、周末、节假日） |
| `AttendanceSchemeClasses` | 排班类别 |
| `AttendancePlanTimes` | 计划标准时间 |
| `AttendancePlanRefClasses` | 计划时间-排班关联 |
| `AttendanceRecords` | 考勤记录明细 |
| `AttendanceEventDeclared` | 考勤事件（打卡记录） |
| `AttendanceHolidays` | 节假日定义 |
| `AttendanceEmployeeRefSchemeClasses` | 员工-排班关联 |
| `AttendanceFeeCalculators` | 费用计算规则 |
| `AttendanceReports` | 考勤报表视图 |

#### ERP 报表模块表

| 表 | 说明 |
|----|------|
| `ReportCategories` | 报表分类（树形） |
| `ReportEntities` | 报表主表 |
| `ReportFields` | 报表字段定义 |
| `ReportFilters` | 报表过滤条件 |
| `ReportSorts` | 报表排序规则 |
| `ReportCharts` | 报表图表配置 |
| `ReportPermissions` | 报表访问权限 |
| `ReportFieldPermissions` | 报表字段级权限 |
| `ReportDataSources` | 报表数据源配置 |
| `ReportBookmarks` | 报表书签 |
| `ReportExecutionLogs` | 报表执行日志 |

#### ERP 单据修改模块表

| 表 | 说明 |
|----|------|
| `VouchModifyLogs` | 单据修改操作日志 |

### 外部数据源

- **HWATT 考勤系统**（SQL Server）：存储原始打卡记录，通过 `HwattImportService` 定期同步
- **U8 ERP**（SQL Server）：存储销售订单、发货单、客户资料等业务数据，通过动态数据源查询

### 通用审计字段（BaseEntity）

所有领域实体继承 `BaseEntity`，包含：

| 字段 | 类型 | 说明 |
|------|------|------|
| `Id` | BIGINT | 自增主键 |
| `IsDeleted` | BOOLEAN | 软删除标志 |
| `CreatedAt` | TIMESTAMP | 创建时间（UTC） |
| `CreatedBy` | BIGINT | 创建人 ID |
| `UpdatedAt` | TIMESTAMP | 更新时间（UTC） |
| `UpdatedBy` | BIGINT | 更新人 ID |

---

## 📦 模块详解

### 1️⃣ 考勤管理（Attendance）

> **路由前缀**: `api/attendance`

支持两个打卡数据源：**HWATT 硬件系统** 和 **钉钉开放平台**。

#### 核心功能

| 功能 | 说明 |
|------|------|
| 打卡数据同步 | 从 HWATT / 钉钉同步员工和打卡记录（支持 SignalR 实时进度推送） |
| 考勤计算 | 基于排班计划 + 打卡记录自动计算考勤结果 |
| 费用计算 | 按日类型 + 偏移时间段计算考勤费用 |
| 考勤报表 | 按时间段、员工维度生成考勤统计报表 |
| 数据导入 | 从 HWATT 分批导入（后台任务队列） |

#### 异步导入流程

```
用户发起导入请求
      ↓
BackgroundTaskService 入队
      ↓
后台线程执行导入，通过 SignalR 推送进度
      ↓
ImportHub / ImportHub.JoinTaskGroup 订阅任务进度
```

### 2️⃣ ERP 单据修改（Vouch Modify）

> **路由前缀**: `api/erp/vouch-modify`

针对 U8 ERP 未审核单据的辅助修改功能。

#### 支持的操作

| 操作 | 说明 |
|------|------|
| 修改订单客户 | 单个修改销售订单的客户，可选同步修改关联发货单 |
| 修改发货单客户 | 单个或批量修改发货单客户 |
| 修改发货单日期 | 单个或批量修改发货单日期，支持自动计算下月第一个周日 |

#### 校验规则

- 只能修改**未审核**的单据
- 修改前校验新客户编码在 U8 ERP 中是否存在
- 所有修改操作均记录详细日志

### 3️⃣ 报表系统（Report Designer）

> **路由前缀**: `api/reports`

功能强大的自定义报表引擎，支持多数据源、动态 SQL、图表和权限控制。

#### 核心能力

| 功能 | 说明 |
|------|------|
| 数据源管理 | 支持 PostgreSQL / SQL Server 多数据源配置和连接测试 |
| 报表定义 | 支持 SQL 查询、存储过程、数据表三种查询类型 |
| 字段配置 | 自定义字段标题、类型、对齐、汇总方式 |
| 过滤条件 | 支持文本、选择框、日期、日期范围等多种控件 |
| 图表 | 柱状图、折线图、饼图、散点图、雷达图 |
| 透视表 | 动态行/列/值拖拽聚合，支持保存视图和分享 |
| 导出 | CSV 和 Excel 格式导出 |
| 权限 | 报表级 + 字段级权限控制 |
| 书签 | 用户收藏常用报表 |

### 4️⃣ 系统管理（System）

> **路由前缀**: `api/{module}`

基于 RBAC 模型的完整系统管理功能。

| 模块 | 路由 | 说明 |
|------|------|------|
| 部门管理 | `api/department` | 树形部门结构 CRUD |
| 员工管理 | `api/employee` | 员工信息 CRUD（支持软删除恢复） |
| 用户管理 | `api/user` | 系统用户 CRUD、分配角色、重置密码 |
| 角色管理 | `api/role` | 角色 CRUD、分配权限、分配用户 |
| 权限管理 | `api/permission` | 权限树形 CRUD |
| 字典管理 | `api/dict` | 字典类型 + 字典项管理 |
| 仪表盘配置 | `api/dashboard` | 仪表盘组件配置、角色级仪表盘 |
| 操作日志 | `api/operation-log` | 自动记录的操作日志查询 |
| 消息管理 | `api/message` | 站内消息发送、回复、分组（收件/已发） |
| 数据权限 | `api/data-permission` | 按角色配置模块的数据可见范围 |
| 导入导出 | `api/import-export` | Excel 导入导出通用模块 |
| 打印 | `api/print` | 打印模板服务 |

---

## 🎨 前端架构

### 技术选型

```
Vue 3.5 + Composition API + TypeScript
    ├── Pinia（状态管理）
    ├── Vue Router 4（路由 + 守卫）
    ├── Element Plus（UI 组件库）
    ├── Axios（HTTP 请求）
    ├── ECharts（图表）
    ├── VTable（数据表格）
    ├── SignalR（实时通信）
    └── xlsx（Excel 处理）
```

### 前端目录结构

```
src/
├── api/              # API 接口封装（Axios）
│   ├── system.ts     # 系统管理模块
│   ├── attendance.ts # 考勤模块
│   ├── erp.ts        # ERP 单据修改
│   ├── report.ts     # 报表系统
│   ├── dashboard.ts  # 仪表盘
│   └── erpSettings.ts# ERP 设置
├── stores/           # Pinia 状态管理
│   ├── auth.ts       # 认证状态（Token/Roles/Permissions）
│   └── tabs.ts       # 多标签页状态
├── router/           # 路由配置 + 全局守卫
├── layouts/          # 主布局（侧边栏 + 顶栏 + TabBar）
├── views/            # 页面组件
│   ├── system/       # 系统管理页面
│   ├── attendance/   # 考勤管理页面
│   ├── erp/          # ERP 单据修改页面
│   ├── report/       # 报表系统页面
│   ├── message/      # 消息页面
│   └── test/         # 测试页面
├── components/       # 公共组件（TabBar）
├── composables/      # 组合式函数
├── directives/       # 自定义指令（v-permission）
├── utils/            # 工具函数
│   ├── request.ts    # Axios 实例 + 拦截器
│   ├── signalr.ts    # SignalR 连接管理
│   ├── date.ts       # 日期工具
│   └── print.ts      # 打印工具
└── styles/           # 全局样式
```

### 路由结构

```
/login                    → 登录页（无需认证）
/                         → 主布局（需认证）
├── /dashboard            → 仪表盘
├── /system/department    → 部门管理
├── /system/employee      → 员工管理
├── /system/user          → 用户管理
├── /system/role          → 角色管理
├── /system/permission    → 权限管理
├── /system/dict          → 字典管理
├── /system/operation-log → 操作日志
├── /system/dashboard-config → 仪表盘配置
├── /system/data-permission  → 数据权限配置
├── /message/inbox        → 收件箱
├── /message/sent         → 已发送
├── /message/compose      → 写消息
├── /profile              → 个人信息
├── /attendance/report    → 考勤报表
├── /attendance/*         → 考勤设置（7个子页面）
├── /erp/vouch-date       → 发货日期修改
├── /erp/vouch-order      → 订单客户修改
├── /erp/vouch-dispatch   → 发货单客户修改
├── /erp/vouch-log        → 修改日志
├── /erp/reports          → 报表列表
├── /erp/reports/designer → 报表设计器
├── /erp/reports/view/:id → 报表查看
├── /erp/settings/*       → ERP 设置
└── /test/*               → 测试页面
```

---

## 🔧 开发环境配置

### 前置要求

- .NET SDK 8.0
- Node.js ≥ 20
- PostgreSQL 15+
- SQL Server（可选，用于 HWATT/U8 ERP 对接）

### 快速开始

```bash
# 1. 克隆仓库
git clone <repo-url>
cd eams2026

# 2. 配置数据库连接
# 复制配置文件
cp src/EAMS2026.Api/appsettings.example.json src/EAMS2026.Api/appsettings.json
# 修改 appsettings.json 中的数据库连接字符串

# 3. 启动后端
cd src/EAMS2026.Api
dotnet run

# 4. 启动前端（新终端）
cd src/EAMS2026.Web
npm install
npm run dev

# 5. 访问
# 前端: http://localhost:5173
# Swagger: http://localhost:5106/swagger
```

### 配置文件说明

| 文件 | 说明 |
|------|------|
| `appsettings.json` | 主配置（数据库、JWT、钉钉、HWATT） |
| `appsettings.Development.json` | 开发环境配置 |
| `src/EAMS2026.Web/.env` | 前端环境变量 |
| `scripts/sync-from-production.ps1` | 生产数据同步脚本 |

#### 关键配置项

```json
{
  "ConnectionStrings": {
    "DefaultConnection": "PostgreSQL 主库连接",
    "HwattConnection": "SQL Server HWATT 连接"
  },
  "ErpSettings": {
    "AccountSet": "ERP 帐套编号",
    "DataSourceName": "ERP 数据源名称"
  },
  "Jwt": {
    "SecretKey": "至少32字符的密钥",
    "ExpireMinutes": 1440
  },
  "DingTalk": {
    "AppKey": "钉钉应用 AppKey",
    "AppSecret": "钉钉应用 AppSecret"
  }
}
```

---

## 🚀 部署

项目提供 PowerShell 部署脚本：

```bash
# 发布（构建后端 + 前端）
.\scripts\publish.ps1

# 部署到测试环境（lxc131/lxc132/lxc137）
.\scripts\deploy-lxc131.ps1

# 部署到生产环境
.\scripts\deploy-production.ps1
```

部署流程：
1. `publish.ps1` 编译 .NET 项目并构建 Vue 前端
2. 将产出物打包上传到目标服务器
3. 更新配置文件、数据库迁移
4. 重启服务

### 部署结构（目标服务器）

```
/app/eams2026/
├── api/             # .NET 发布文件
├── web/             # Vue 构建文件（dist）
├── logs/            # Serilog 日志
├── appsettings.json # 生产配置
└── deploy.ps1       # 部署脚本
```

前端通过 Nginx/Apache 反向代理 `/api` 和 `/hubs` 到后端。

---

## 🔌 API 路由总览

### 系统管理

| 方法 | 路由 | 说明 |
|------|------|------|
| POST | `/api/auth/login` | 登录 |
| GET | `/api/auth/profile` | 获取个人信息 |
| POST | `/api/auth/change-password` | 修改密码 |
| PUT | `/api/auth/profile` | 更新个人信息 |
| GET/POST/PUT/DELETE | `/api/department/**` | 部门 CRUD |
| GET/POST/PUT/DELETE | `/api/employee/**` | 员工 CRUD |
| GET/POST/PUT/DELETE | `/api/user/**` | 用户 CRUD |
| GET/POST/PUT/DELETE | `/api/role/**` | 角色 CRUD + 分配权限/用户 |
| GET/POST/PUT/DELETE | `/api/permission/**` | 权限 CRUD |
| GET/POST/PUT/DELETE | `/api/dict/**` | 字典 CRUD |
| GET/POST/PUT/DELETE | `/api/message/**` | 消息 CRUD |
| GET | `/api/operation-log/**` | 操作日志查询 |
| GET/POST/PUT/DELETE | `/api/dashboard/**` | 仪表盘配置 |
| GET/POST/DELETE | `/api/data-permission/**` | 数据权限配置 |
| GET | `/api/import-export/**` | 导入导出 |
| GET | `/api/print/**` | 打印服务 |

### 考勤管理

| 方法 | 路由 | 说明 |
|------|------|------|
| POST | `/api/attendance/report/search` | 考勤报表查询 |
| GET | `/api/attendance/employees` | 考勤员工列表 |
| GET/POST/PUT/DELETE | `/api/attendance/day-types` | 考勤日类型 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/scheme-classes` | 排班类别 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/plan-times` | 计划标准时间 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/holidays` | 节假日 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/fee-calculators` | 费用计算规则 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/employee-ref-classes` | 员工排班关联 CRUD |
| GET/POST/PUT/DELETE | `/api/attendance/records/**` | 考勤记录 CRUD |
| POST | `/api/attendance/hwatt/sync-employees` | 同步 HWATT 员工 |
| POST | `/api/attendance/hwatt/import-records` | 导入 HWATT 打卡记录 |
| POST | `/api/attendance/hwatt/import-all-records` | 批量导入（后台任务） |
| POST | `/api/attendance/dingtalk/sync-employees` | 同步钉钉员工 |
| POST | `/api/attendance/dingtalk/sync-card-records` | 同步钉钉打卡记录 |
| POST | `/api/attendance/card-records` | 查询原始打卡记录 |
| GET | `/api/attendance/hwatt/import-tasks/{taskId}` | 获取导入任务状态 |

### ERP 单据修改

| 方法 | 路由 | 说明 |
|------|------|------|
| GET | `/api/erp/vouch-modify/orders` | 查询销售订单 |
| GET | `/api/erp/vouch-modify/dispatches` | 查询发货单 |
| GET | `/api/erp/vouch-modify/unverified-dispatches` | 查询未审核发货单 |
| GET | `/api/erp/vouch-modify/dispatch/{dlcode}` | 查询发货单详情 |
| GET | `/api/erp/vouch-modify/orders/{soid}/has-verified-dispatches` | 检查订单是否有已审核发货单 |
| PUT | `/api/erp/vouch-modify/order/customer` | 修改订单客户 |
| PUT | `/api/erp/vouch-modify/dispatch/customer` | 修改发货单客户 |
| PUT | `/api/erp/vouch-modify/dispatch/date` | 修改发货单日期 |
| PUT | `/api/erp/vouch-modify/dispatch/date/batch` | 批量修改发货单日期 |
| PUT | `/api/erp/vouch-modify/dispatch/customer/batch` | 批量修改发货单客户 |
| GET | `/api/erp/vouch-modify/customer-ref/{code}` | 客户参照查询 |
| GET | `/api/erp/vouch-modify/logs` | 修改日志查询 |
| GET | `/api/erp/vouch-modify/salespersons` | 业务员列表 |

### ERP 报表

| 方法 | 路由 | 说明 |
|------|------|------|
| GET/POST/PUT/DELETE | `/api/reports/categories` | 报表分类 CRUD |
| GET/POST/PUT/DELETE | `/api/reports` | 报表 CRUD |
| POST | `/api/reports/{id}/execute` | 执行报表查询 |
| POST | `/api/reports/preview` | 预览 SQL |
| POST | `/api/reports/{id}/export` | 导出报表 |
| GET/POST/DELETE | `/api/reports/bookmarks` | 报表书签 |
| GET/POST/PUT/DELETE | `/api/reports/datasources` | 数据源配置 |
| GET/POST/DELETE | `/api/reports/**/permissions` | 报表权限管理 |
| GET/POST/DELETE | `/api/reports/pivots/**` | 透视表管理 |
| GET/POST/DELETE | `/api/reports/table-views/**` | 表格视图管理 |
| GET/POST/DELETE | `/api/reports/**/shares` | 视图分享 |
| GET/POST | `/api/reports/export-config` / `import-config` | 报表配置导入导出 |

### ERP 设置（共享）

| 方法 | 路由 | 说明 |
|------|------|------|
| GET/POST/PUT/DELETE | `/api/erp/settings/datasources` | 数据源配置 |
| POST | `/api/erp/settings/datasources/test` | 测试连接 |
| GET/POST/DELETE | `/api/erp/settings/salespersons/mappings` | 业务员映射管理 |

---

## 🧩 中间件与管道

### 管道顺序

```
ExceptionMiddleware（全局异常处理）
  → Swagger（开发环境）
  → ResponseCompression
  → CORS（LanAccess）
  → Authentication（JWT）
  → Authorization（策略）
  → OperationLogMiddleware（操作日志）
  → Controllers / Hubs
```

### ExceptionMiddleware

全局异常 → 统一 JSON 格式响应：

| 异常类型 | HTTP 状态码 | 消息 |
|----------|-------------|------|
| `KeyNotFoundException` | 404 | 请求的资源不存在 |
| `UnauthorizedAccessException` | 401 | 无权限访问 |
| `ArgumentException` | 400 | 参数错误消息 |
| 其他 | 500 | 服务器内部错误（开发环境返回异常详情） |

### OperationLogMiddleware

自动记录操作日志，跳过静态资源和非业务请求（如 `/swagger`、`/api/operation-log` 本身）。

---

## ⚙️ 关键技术决策

### 为什么用 Dapper 而非 EF Core？

- 需要直接操作 U8 ERP 和 HWATT 的复杂数据库结构
- 报表模块需要动态拼接 SQL 和执行存储过程
- Dapper 提供更直接的 SQL 控制和更好的性能

### Npgsql 兼容模式

```csharp
AppContext.SetSwitch("Npgsql.EnableLegacyTimestampBehavior", true);
```

使 PostgreSQL 的 `DATE`/`TIME` 类型映射为 `DateTime`/`TimeSpan` 而非 `DateOnly`/`TimeOnly`，保持与现有代码的兼容性。

### Token 存储安全说明

当前 JWT Token 存储在 localStorage，存在 XSS 攻击风险。生产环境建议迁移到 httpOnly Cookie 方式。

---

## 📄 许可证

内部项目，仅供授权用户使用。
