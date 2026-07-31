# 部署环境要求

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## 硬件要求

| 环境 | 配置 |
|------|------|
| 开发机 | 8GB+ RAM, SSD, 4 核 CPU |
| 生产服务器 | 16GB+ RAM, SSD, 8 核 CPU |

## 软件要求

| 软件 | 版本 | 用途 |
|------|------|------|
| Windows Server / Linux | - | 生产服务器 OS |
| .NET 8 SDK/Runtime | 8.0+ | 后端运行时 |
| PostgreSQL | 14+ | 主数据库 |
| Node.js | 18+ | 前端构建（仅构建时需要） |
| Nginx | - | 反向代理（可选） |

## 外部依赖

| 系统 | 类型 | 说明 |
|------|------|------|
| SQL Server (HWATT) | 只读 | 考勤打卡原始数据，SQL Server 2005+ |
| U8 ERP (SQL Server) | 只读 | ERP 数据源，报表查询 |

## 网络端口

| 端口 | 用途 | 说明 |
|------|------|------|
| 5106 (TCP) | 后端 API | Kestrel HTTP 服务 |
| 5107 (TCP) | 前端开发 | Vite Dev Server（仅开发） |
| 5432 (TCP) | PostgreSQL | 数据库 |
| 1433 (TCP) | SQL Server | ERP/HWATT（按需） |

## LXC 生产环境拓扑

| 主机 | IP | 角色 | 服务 |
|------|-----|------|------|
| lxc137 | 192.168.101.37 | 数据库 | PostgreSQL |
| lxc131 | 192.168.101.31 | 后端 | .NET API (systemd: eams-api) |
| lxc132 | 192.168.101.32 | 前端 | Nginx 静态文件 |
