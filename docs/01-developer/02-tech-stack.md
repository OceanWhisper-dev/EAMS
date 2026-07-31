# EAMS2026 技术栈

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 后端技术栈

| 技术 | 版本 | 用途 |
|------|------|------|
| .NET 8 | net8.0 | 应用运行时 |
| ASP.NET Core | 8.0 | Web 框架 |
| Npgsql | 10.0.2 | PostgreSQL 驱动 |
| Dapper | 2.1.79 | 轻量级 ORM |
| BCrypt.Net-Next | 4.2.0 | 密码哈希 |
| Serilog.AspNetCore | 10.0.0 | 结构化日志 |
| EPPlus | 8.5.4 | Excel 导入导出 |
| Swashbuckle.AspNetCore | 6.6.2 | Swagger API 文档 |
| PuppeteerSharp | 25.0.4 | HTML → PDF 打印 |
| Swashbuckle.AspNetCore | 6.6.2 | Swagger API 文档 |
| Microsoft.AspNetCore.Authentication.JwtBearer | 8.0.0 | JWT 认证 |
| Microsoft.Data.SqlClient | 5.2.2 | SQL Server 驱动（HWATT） |
| System.Data.SqlClient | 4.9.1 | SQL Server 2005 兼容驱动 |
| System.Data.Odbc | 8.0.0 | Linux ODBC 兼容层 |
| Microsoft.AspNetCore.SignalR | 内置 | 实时通信（导入进度推送） |
| Microsoft.Extensions.Http | 内置 | HttpClientFactory + DingTalk/DynamicData 客户端 |

## 前端技术栈

| 技术 | 版本 | 用途 |
|------|------|------|
| Vue 3 | ^3.5.13 | 前端框架 |
| TypeScript | ~5.7.0 | 类型系统 |
| Vite | ^6.3.0 | 构建工具 |
| Element Plus | ^2.9.0 | UI 组件库 |
| Pinia | ^3.0.0 | 状态管理 |
| Vue Router | ^4.5.0 | 路由管理 |
| Axios | ^1.7.0 | HTTP 请求 |
| ECharts | ^6.1.0 | 图表 |
| @visactor/vue-vtable | latest | 表格 + 透视表 |
| xlsx | ^0.18.5 | Excel 处理 |

## 数据库

| 数据库 | 类型 | 用途 |
|--------|------|------|
| PostgreSQL (eams2026) | 主库 | 存储系统业务数据（部门/员工/用户/角色/权限/考勤/报表配置） |
| SQL Server (HWATT) | 外部 | 考勤打卡原始数据（只读同步，SQL Server 2005） |
| SQL Server (U8 ERP) | 外部 | 销售订单/发货单/客户（只读查询，通过报表数据源配置连接） |

## 脚本工具

| 脚本 | 用途 |
|------|------|
| `scripts/publish.ps1` | 一键发布打包（构建前后端 + 备份数据库 + 生成发布目录） |
| `scripts/backup.ps1` | 项目源码 + 数据库备份（带配置脱敏、完整性检查） |
| `scripts/deploy-production.ps1` | 三阶段生产部署串联（lxc137 DB → lxc131 API → lxc132 Nginx） |
| `scripts/deploy-lxc131.ps1` | 部署 .NET API 到 Linux 服务器（含 systemd 服务配置） |
| `scripts/deploy-lxc132.ps1` | 部署前端静态文件到 Nginx 服务器 |
| `scripts/deploy-lxc137.ps1` | 部署/恢复 PostgreSQL 数据库（全量/增量） |

## ⚠️ SQL Server 2005 兼容注意事项

本系统对接的两个外部数据库均为 SQL Server，其中 **HWATT 考勤机为 SQL Server 2005**，存在严重兼容限制：

| 问题 | 说明 | 解决方案 |
|------|------|---------|
| TLS 版本不匹配 | SQL Server 2005 不支持 TLS 1.2+，.NET 8 默认拒绝握手 | 连接串追加 `Encrypt=False;TrustServerCertificate=True;` 禁用 TLS 加密协商 |
| 驱动兼容 | Microsoft.Data.SqlClient 对 SQL Server 2005 部分 API 不兼容 | 项目同时引用 `System.Data.SqlClient 4.9.1` 作为后备 |
| U8 ERP 年份切换 | U8 ERP 数据库按年分库：`UFDATA_{账套}_{年份}` | 通过 `erp_settings_datasource` 表配置，支持 `{账套号}` `{年份}` 占位符动态替换 |
| Linux ODBC 兼容 | Linux 环境无法直接使用 SqlClient | 引入 `System.Data.Odbc 8.0.0` + FreeTDS，通过 `OdbcCompatibleConnection` 封装统一接口 |

> **LLM 注意：** 涉及 HWATT 或 U8 ERP 连接的代码生成时，务必确认连接字符串包含 `Encrypt=False;TrustServerCertificate=True;`，并在 Linux 部署场景使用 ODBC 模式而非 SqlClient 模式。
