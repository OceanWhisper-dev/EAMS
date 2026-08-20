# EAMS2026 scripts 目录说明

> 最后更新：2026-08-18
> 一次性/已废弃脚本归档至 `backups/scripts-archive-20260818/`（按主题分子目录）。

## 现行脚本

### 部署 / 发布

| 文件 | 用途 |
|---|---|
| `deploy-production.ps1` | 一键生产部署，串联 lxc137(DB) → lxc131(API) → lxc132(Nginx) |
| `deploy-lxc137.ps1` | PostgreSQL 数据库部署（全量恢复 / `-Incremental` 增量 / `-BackupOnly` 备份） |
| `deploy-lxc131.ps1` | .NET API 部署（192.168.101.31）；unit 模板已含 `EnvironmentFile=/etc/eams-api.env`（DB-ENVF：防部署覆盖丢失 Backup__* 环境变量） |
| `deploy-lxc132.ps1` | Nginx 前端部署（192.168.101.32）；配置模板已含 `/gpo`、`/sdzc` 政采静态站反代（GPO-反代） |
| `publish.ps1` | 发布打包：后端 `dotnet publish` + 前端 `npm run build` + `pg_dump` + 拷贝迁移脚本 |
| `deploy-sdzc.ps1` | 部署政采订单静态站（`web-static/sdzcOrder/` → API wwwroot/gpo，API 提供鉴权） |

### 数据库运维

| 文件 | 用途 |
|---|---|
| `db-diff.ps1` | 开发库 vs 生产库 schema 差异对比与增量更新（migra） |
| `backup.ps1` | 项目源码/文档/脚本一键备份。**数据库备份请用系统设置 → 数据库备份**（内置 DB-BACKUP 功能，方案 A：由 PG 所在 LXC 远程执行，支持定时/手动/下载/跨环境恢复） |
| `sync-from-production.ps1` | 生产库备份 → 传输 → 恢复本地开发环境 |

### 税票模块（部署依赖）

| 文件 | 用途 |
|---|---|
| `tax-data-sync.ps1` | 税票数据同步：`-Mode history` 历史税票（原 tax 库） / `-Mode base` 基础数据（U8 ufdata_008），TRUNCATE 后全量重建（幂等） |

### 辅助工具

| 文件 | 用途 |
|---|---|
| `git-commit.ps1` | Git 提交辅助（Conventional Commits 向导 + 可选推送） |
| `run-tests.ps1` | 测试运行辅助（后端测试 / 前端 vue-tsc） |

## 静态站目录（web-static/）

| 目录 | 说明 |
|---|---|
| `web-static/sdzcOrder/` | 政采订单静态站（合并自独立项目 sdzcOrder），gitignore 不纳入版本库，用 `deploy-sdzc.ps1` 部署 |
| `plink.exe` / `pscp.exe` | PuTTY SSH/SCP 客户端（部署脚本依赖，缺失时自动下载） |

## 归档索引（backups/scripts-archive-20260818/）

| 子目录/文件 | 内容 |
|---|---|
| `alter-tax-u8-stage1.sql` / `-prod.sql` / `-navicat.sql` | U8 批量开票改造一次性 SQL（开发版/生产版/Navicat 变体，已执行，功能并入迁移与 `tax-data-sync.ps1`） |
| `security-harden-20260813.sql` | 安全加固一次性 SQL（已执行） |

## 历史归档索引（backups/scripts-archive-20260813/）

| 子目录 | 内容 |
|---|---|
| `report-migration/` | `migrate-reports.ps1`、`migrate-reports-generated.sql`、`migrate-pivot-view.sql`、`ReportMigrator/`（v0.2~v0.4 报表数据一次性迁移） |
| `db-maintenance/` | `seed-datasource.sql`、`cleanup-unused-tables.sql`、`db-clean-to-seed.sql`（旧表名 `rpt_*` 已废弃，功能并入迁移脚本） |
| `docs-migration/` | `migrate-docs-archive.ps1`、`migrate-docs-structure.bat`、`move-archive-	files.ps1`（2026-07 文档结构调整，已完成） |
| `signform-oneoff/` | 签呈模块一次性 SQL（生产 schema 对齐、测试模板兜底、模板导出） |
| `tax-data-migration/` | `import-tax-source-data.ps1`、`migrate-tax-base-data.ps1`（已合并为 `tax-data-sync.ps1`） |
| （根目录） | `apgdiff.jar`（已停更，被 migradiff 替代）、`db-diff-output/`（2026-07-30 过期 diff 产物） |
