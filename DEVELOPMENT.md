# EAMS2026 开发指南

> **文档版本**: v0.4.2026.0630 | **项目版本**: v0.4.2026.0630 | **更新日期**: 2026-06-30

---

## 目录

1. [开发环境搭建](#1-开发环境搭建)
2. [项目运行](#2-项目运行)
3. [代码规范](#3-代码规范)
4. [分支与发布流程](#4-分支与发布流程)
5. [数据库迁移](#5-数据库迁移)
6. [常见问题](#6-常见问题)

---

## 1. 开发环境搭建

### 1.1 前置要求

| 工具 | 版本要求 | 验证命令 |
|------|----------|----------|
| .NET SDK | 8.0.x | `dotnet --version` |
| Node.js | ≥ 20 | `node --version` |
| npm | ≥ 10 | `npm --version` |
| PostgreSQL | ≥ 15 | `psql --version` |
| SQL Server | 2019+ | 可选（仅 HWATT/U8 功能需要） |

### 1.2 首次配置

```bash
# 1. 克隆仓库
git clone <repo-url>
cd eams2026

# 2. 创建 appsettings.json（复制示例文件）
cp src/EAMS2026.Api/appsettings.example.json src/EAMS2026.Api/appsettings.json

# 3. 编辑 appsettings.json，修改以下配置：
#    - ConnectionStrings.DefaultConnection → 填入本地 PostgreSQL 连接
#    - ConnectionStrings.HwattConnection → 填入 HWATT SQL Server 连接
#    - Jwt.SecretKey → 修改为至少32字符的密钥
#    - DingTalk.* → 填入钉钉应用配置（可选）

# 4. 创建数据库（PostgreSQL）
psql -U postgres -c "CREATE DATABASE eams2026;"

# 5. 还原 NuGet 包
cd src/EAMS2026.Api
dotnet restore

# 6. 安装前端依赖
cd ../EAMS2026.Web
npm install
```

### 1.3 数据库初始化

```bash
# 初始化数据库结构（项目使用 Dapper，无 EF Core 迁移）
# 按编号顺序执行 src/EAMS2026.Infrastructure/Migrations/ 下的 Schema/Data 脚本，
# 详见 docs/02-deployer/05-database-init.md
# 例（数据源种子已含在 003_Erp_Schema.sql 中）：
psql -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/003_Erp_Schema.sql
```

---

## 2. 项目运行

### 2.1 同时启动后端和前端

```bash
# 终端 1：启动后端
cd src/EAMS2026.Api
dotnet run
# 输出: Now listening on: http://0.0.0.0:5106

# 终端 2：启动前端
cd src/EAMS2026.Web
npm run dev
# 输出: Local: http://localhost:5173
```

### 2.2 访问地址

| 服务 | URL | 说明 |
|------|-----|------|
| 前端 | http://localhost:5173 | Vue 开发服务器 |
| Swagger | http://localhost:5106/swagger | API 文档 |
| API | http://localhost:5106/api | API 基地址 |

### 2.3 开发热重载

- **后端**: `dotnet watch run`（自动检测代码变更并重启）
- **前端**: `npm run dev` 自带 HMR（修改即生效）

### 2.4 构建发布

```bash
# 完整构建
.\scripts\publish.ps1

# 或手动构建
# 后端
dotnet publish src/EAMS2026.Api -c Release -o publish/api

# 前端
cd src/EAMS2026.Web
npm run build   # 输出到 src/EAMS2026.Web/dist
```

---

## 3. 代码规范

### 3.1 C# 代码规范

#### 项目结构

```
EAMS2026.{Layer}/
├── Common/           # 通用类型（DTOs、Interfaces）
├── Entities/         # 领域实体（仅 Domain 层）
│   ├── Attendance/
│   ├── Erp/
│   │   └── Report/
│   └── System/
├── Enums/            # 枚举（仅 Domain 层）
├── Services/         # 业务服务实现
├── Controllers/      # API 控制器（仅 Api 层）
├── Middleware/        # 中间件（仅 Api 层）
└── Data/             # 仓储实现（仅 Infrastructure 层）
    ├── Repositories/
    │   ├── Attendance/
    │   ├── Erp/
    │   └── System/
    └── *.cs
```

#### 命名约定

| 类型 | 约定 | 示例 |
|------|------|------|
| 类/接口 | PascalCase | `UserService`、`IUserService` |
| 方法 | PascalCase | `GetUsersAsync` |
| 参数 | camelCase | `userId`、`pageSize` |
| 局部变量 | camelCase | `var result = ...` |
| 私有字段 | _camelCase | `_userService` |
| 常量 | PascalCase | `MaxRetryCount` |
| 异步方法 | Async 后缀 | `SaveChangesAsync` |

#### 编码风格

```csharp
// ✅ 正确：使用文件作用域命名空间
namespace EAMS2026.Application.Services;

// ✅ 正确：使用主构造函数（C# 12）
public class UserService(IUserRepository repo) : IUserService
{
    // ✅ 正确：异步方法使用 Async 后缀
    public async Task<UserDto> GetByIdAsync(long id) { ... }
}

// ✅ 正确：使用记录类型（record）作为 DTO
public record UserDto(long Id, string Name);
```

### 3.2 TypeScript/Vue 代码规范

#### 目录结构

```
src/
├── api/          # API 封装（按模块拆分）
├── stores/       # Pinia 状态管理
├── views/        # 页面组件（按模块组织）
│   ├── system/   # 系统管理
│   ├── attendance/  # 考勤
│   ├── erp/      # ERP
│   └── report/   # 报表
├── components/   # 公共组件
├── composables/  # 组合式函数
├── utils/        # 工具函数
└── directives/   # 自定义指令
```

#### 命名约定

| 类型 | 约定 | 示例 |
|------|------|------|
| 组件文件名 | PascalCase | `UserList.vue` |
| 目录名 | kebab-case | `system/`、`erp/` |
| API 文件 | camelCase | `erp.ts`、`system.ts` |
| 函数 | camelCase | `fetchUsers()` |
| 接口 | PascalCase | `UserData` |
| 类型 | PascalCase | `PagedResult<T>` |
| 常量 | UPPER_SNAKE | `MAX_RETRY_COUNT` |

#### Vue 组件规范

```vue
<!-- ✅ 正确：Composition API + <script setup> -->
<script setup lang="ts">
import { ref, onMounted } from 'vue'

// 响应式状态
const loading = ref(false)

// 生命周期
onMounted(() => { fetchData() })

// 方法
async function fetchData() { ... }
</script>
```

### 3.3 SQL 规范

- 表和字段名使用 `snake_case`
- SQL 关键字大写（SELECT, FROM, WHERE）
- 所有用户输入使用参数化查询（Dapper `DynamicParameters`）

### 3.4 Git 提交规范

```
<type>(<scope>): <subject>

示例:
feat(attendance): 添加 HWATT 打卡记录批量导入功能
fix(vouch-modify): 修复已审核单据判断逻辑
refactor(report): 重构报表查询引擎
docs: 更新 API 文档
chore: 更新 NuGet 包
```

---

## 4. 分支与发布流程

### 4.1 分支策略

```
master          ← 生产分支（只合并，不直接提交）
  ├── develop   ← 开发主分支
  │   ├── feature/xxx  ← 功能分支
  │   └── fix/xxx      ← 修复分支
  └── release/x.x.x    ← 发布分支
```

### 4.2 版本号规范

遵循语义化版本：`v{major}.{minor}.{year}{month}{day}`

示例：`v0.4.20260630`

- `0` - 主版本（未正式发布前为 0）
- `4` - 次版本（功能迭代次数）
- `20260630` - 构建日期

### 4.3 发布流程

```
1. 从 develop 创建 release/x.x.x 分支
2. 更新 appsettings.json 中的 Version 和 BuildDate
3. 运行测试
4. 合并到 master
5. 打 Tag（git tag v0.4.20260630）
6. 运行 publish.ps1 构建
7. 部署到目标环境
```

---

## 5. 数据库迁移

### 5.1 架构变更

当前项目使用 Dapper，**未启用 EF Core 自动迁移**。数据库架构变更需：

1. 编写 SQL 迁移脚本，存放在 `scripts/` 目录
2. 在部署时手动执行 SQL 脚本
3. 修改对应的实体类（`Domain/Entities/`）
4. 更新对应的仓储实现

### 5.2 版本对比

```powershell
# 对比开发库与生产库 schema 差异并生成增量 SQL（migra 实现）
.\scripts\db-diff.ps1 -DiffOnly

# 数据库增量部署（对比发布包与生产库 schema，仅应用差异 DDL）
.\scripts\deploy-lxc137.ps1 -Incremental
```

> 旧的 apgdiff 已停更废弃，详见 `docs/02-deployer/08-schema-diff-tools.md`。

---

## 6. 常见问题

### 6.1 后端启动失败

**症状**: `dotnet run` 报错 "JWT SecretKey 未在配置文件"
**解决**: 确认 `appsettings.json` 中 `Jwt.SecretKey` 已配置且 ≥ 32 字符

**症状**: 连接数据库失败
**解决**: 检查 `ConnectionStrings.DefaultConnection` 是否正确，PostgreSQL 服务是否运行

### 6.2 前端启动失败

**症状**: `npm run dev` 报错
**解决**:
```bash
# 清理 node_modules 重新安装
rm -rf node_modules package-lock.json
npm install
```

**症状**: 接口请求 404
**解决**: 确认后端已启动且端口号正确，Vite 代理配置指向正确的后端地址

### 6.3 跨域问题

开发环境通过 Vite 代理解决跨域（配置在 `vite.config.ts`），无需额外配置。
生产环境由 Nginx 反向代理处理，也不涉及跨域。

### 6.4 SignalR 连接失败

- 确认已登录（需要携带 Token）
- 确认后端 `/hubs/import` 路由可访问
- 开发环境检查 Vite 代理配置了 `ws: true`

### 6.5 钉钉 API 调用失败

- 检查 `DingTalk.AppKey` 和 `DingTalk.AppSecret` 配置
- 确认钉钉应用有考勤数据读取权限
- 检查网络是否可访问 `https://oapi.dingtalk.com`

### 6.6 Npgsql 类型映射问题

如果遇到 `DateOnly`/`TimeOnly` 相关异常，确认 `Program.cs` 中已设置：

```csharp
AppContext.SetSwitch("Npgsql.EnableLegacyTimestampBehavior", true);
```

---

## 附录

### A. 项目 CSPROJ 依赖

| 项目 | 依赖项目 |
|------|----------|
| EAMS2026.Api | Application, Infrastructure |
| EAMS2026.Application | Domain |
| EAMS2026.Infrastructure | Application, Domain |
| EAMS2026.Domain | 无（纯 POCO） |

### B. 关键 NuGet 包

| 包名 | 版本 | 用途 |
|------|------|------|
| Dapper | 2.1.79 | 轻量级 ORM |
| Npgsql | 10.0.2 | PostgreSQL 驱动 |
| Microsoft.Data.SqlClient | 5.2.2 | SQL Server 驱动 |
| BCrypt.Net-Next | 4.2.0 | 密码哈希 |
| Serilog.AspNetCore | 10.0.0 | 结构化日志 |
| EPPlus | 8.5.4 | Excel 导出 |
| PuppeteerSharp | 25.0.4 | PDF/打印 |
| Swashbuckle.AspNetCore | 6.6.2 | Swagger |
| Azure.Identity | 1.11.4 | Azure 认证 |

### C. 关键前端包

| 包名 | 版本 | 用途 |
|------|------|------|
| Element Plus | 2.9 | UI 组件库 |
| ECharts | 6.1 | 图表 |
| @visactor/vtable | 1.26 | 高级数据表格/透视表 |
| @microsoft/signalr | 10.0 | 实时通信 |
| Pinia | 3.0 | 状态管理 |
| Axios | 1.7 | HTTP 请求 |
| xlsx | 0.18 | Excel 处理 |

### D. 测试账号

初次部署后使用以下默认账号登录（请立即修改密码）：

| 用户名 | 密码 | 角色 |
|--------|------|------|
| `admin` | `admin123` | 超级管理员 |

### E. 相关文档

- [项目总览](README.md)
- [架构设计](ARCHITECTURE.md)
- 部署脚本：`scripts/publish.ps1`、`scripts/deploy-*.ps1`

---

> 本文档由 AtomCode 自动生成，如有不符请以实际代码为准。
