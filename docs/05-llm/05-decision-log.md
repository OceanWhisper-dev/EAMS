# 技术决策日志

> 属于：05-llm | 类型：evergreen | 最后更新：2026-07-02

---

## 架构决策

| 决策 | 选择 | 理由 | 被否方案 |
|------|------|------|---------|
| ORM | Dapper | 手写 SQL 完全可控性能，避免 EF Core 的 N+1 问题 | Entity Framework Core |
| 数据库 | PostgreSQL | 开源、性能好、支持 JSON/数组 | SQL Server |
| 前端表格 | @visactor/vue-vtable | 高性能大数据渲染、内置透视表支持 | el-table / PivotTable.js |
| 前端图表 | ECharts | 功能全面、Vue 集成成熟 | Chart.js / D3.js |
| 认证 | JWT 无状态 | 无需服务端 Session，适合 SPA | Session/Cookie 认证 |
| 实时推送 | SignalR | ASP.NET Core 内置，双向通信 | WebSocket 原生 / SSE |
| Excel | EPPlus | 功能全面、支持格式丰富 | NPOI / ClosedXML |
| 日志 | Serilog | 结构化日志、配置灵活 | NLog / log4net |
| PDF 打印 | PuppeteerSharp | HTML→PDF 质量高，样式可控 | jsPDF / Rotativa |
| 依赖注入 | ASP.NET Core 内置 | 框架原生支持 | Autofac |

## API 响应格式

**选择：** BaseController 提供统一的 `Success(data)` / `Fail(message)` / `ExecuteAsync(func)` 方法，所有响应格式为 `{ success, data?, message? }`

**理由：** 前端可统一处理响应，减少错误处理代码。

## 路由前缀

**选择：** 系统管理模块统一使用 `/system/*` 前缀（v0.5.2026.0730 引入）

**理由：** 便于权限控制统一匹配，避免路由冲突。

## 密码策略

**选择：** 最小长度 3 位（v0.5.2026.0730 调整）

**理由：** 用户反馈 6 位限制过高，降低到 3 位后配合 BCrypt 加密仍保证安全。

## 批量操作结果

**选择：** 批量修改返回 `{ totalCount, successCount, failCount, failures: [{ dlid, dlCode, errorMessage }] }`

**理由：** 用户需要知道每一条记录的处理结果，而非仅有成功/失败状态。

## SQL Server 2005 兼容

**背景：** HWATT 考勤机和 U8 ERP 均为 SQL Server 数据库，其中 HWATT 版本为 SQL Server 2005（2005 年发布，不支持 TLS 1.2+）。

**方案：**
1. HWATT 连接时追加 `Encrypt=False;TrustServerCertificate=True;` 禁用 TLS 加密协商
2. 引入 `System.Data.SqlClient 4.9.1` 作为 `Microsoft.Data.SqlClient` 的后备驱动
3. Linux 环境下使用 `System.Data.Odbc 8.0.0` + FreeTDS 驱动
4. 封装 `ErpConnectionFactory` 统一管理 ERP 连接逻辑，屏蔽底层差异

**⚠️ LLM 代码生成约束：** 所有涉及 HWATT 或 U8 ERP 数据库连接的代码，必须：
- 使用 `ErpConnectionFactory` / `HwattConnectionFactory`，禁止直接 `new SqlConnection()`
- 连接字符串中的 `Encrypt=False;TrustServerCertificate=True;` 不可省略或修改
- U8 ERP 数据库名支持 `{账套号}` 和 `{年份}` 占位符，运行时替换
