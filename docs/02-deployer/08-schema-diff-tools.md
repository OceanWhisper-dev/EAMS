# Schema 差异/增量更新方案调研

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-08-10
> 调研目的：为 eams2026 恢复可靠的差异/增量更新能力（原 apgdiff 已失效）提供依据。

---

## 1. 背景与现状

- 项目当前迁移方式：手写编号 SQL 脚本（`src/EAMS2026.Infrastructure/Migrations/` 下 `001_System_Schema.sql` … `004_OaSignForm_Data.sql`、`Seed_TestPermissions.sql`，按模块分结构/数据），用 `psql -f` 按编号手工执行（见 `05-database-init.md`）。2026-08-10 已将旧拆分文件（`001_CoreSchema.sql` … `007_ErpVouchModify.sql`、`044_*` 等 44 个）合并归档至 `backups/sql-archive-20260810/`。
- 增量更新此前依赖 apgdiff（对比 dump schema 与生产 schema 生成差异 DDL），现已失效，增量模式已从部署脚本移除。
- 技术栈：.NET 8 + Npgsql/Dapper + PostgreSQL（无 EF Core、无 DbContext）。
- 部署方式：SSH 脚本（plink/pscp）驱动服务器上的 psql/pg_dump/pg_restore，无 CI 流水线。

## 2. 关键结论（业界共识）

1. **生产执行只用版本化前向迁移**（versioned, forward-only, 可校验），diff/声明式工具只用于生成草稿、差异预览、漂移检测，绝不作为生产自动执行机制。
2. diff 工具生成的 DDL **天然不含 GRANT/owner/数据回填**，且函数、触发器、视图的对比不完整，必须人工评审后执行。
3. 零停机迁移 = expand-contract / Parallel Change；PG11+ 加带常量默认值列不重写表；`SET NOT NULL` 需三步法（加可空列→回填→SET NOT NULL）；大表建索引用 `CREATE INDEX CONCURRENTLY`。
4. 漂移检测 = 迁移工具 checksum 校验 + schema diff/影子库 CI 门禁 + 生产最小权限（回收手工 DDL）。

## 3. 工具对比（已在线核实一手来源）

| 工具 | 流派 | PostgreSQL | 维护状态 | 回滚 | 漂移检测 | .NET 集成 |
|---|---|---|---|---|---|---|
| Flyway | 版本化 SQL-first | 一等公民（社区版即可） | 🟢 活跃 | 仅商业版 undo | checksum 免费；drift 检测商业 | 无官方库，走 CLI/Docker |
| Liquibase | changelog 版本化+diff | 成熟 | 🟢 活跃 | ✅ 原生 | diff/snapshot/checks | 无官方库，走 CLI/Docker |
| Sqitch | 版本化 SQL-first | 最佳 | 🟡 维护缓慢 | ✅ revert | 弱（verify 脚本） | 无（Perl CLI） |
| Atlas | 声明式+diff | 支持 | 🟢 活跃 | 无原生 | diff/CI 门禁 | CLI |
| apgdiff | diff 生成器 | 纯 PG | 🔴 停更（"mainly unmaintained"，最后稳定 2.4/2.7） | 无 | 生成差异 | Java CLI |
| migra（官方） | diff 生成器 | 纯 PG | 🔴 官方停更（2024 弃用） | 无 | 生成差异 | Python CLI |
| migra 活跃 fork（`postgresql-tools/migra`，pip 包 `migradiff`） | diff 生成器 | 纯 PG | 🟢 活跃（承接官方） | 无 | 生成差异 | Python CLI |
| pgroll（Xata） | 零停机声明式 | PG14+ | 🟢 活跃 | ✅ 即时 | — | Go CLI |

主要来源：
- apgdiff 状态：https://github.com/fordfrog/apgdiff （"This repo is mainly unmaintained"）
- migra 弃用声明：https://github.com/djrobstep/migra ；活跃 fork：https://github.com/postgresql-tools/migra 、https://pypi.org/project/migradiff/
- pgroll：https://github.com/xataio/pgroll
- Flyway：https://flywaydb.org/documentation/ 、editions https://www.red-gate.com/products/flyway/editions/
- Liquibase：https://docs.liquibase.com/
- Atlas：https://atlasgo.io/ （注意：extension/自定义类型等高级能力需 Pro 登录；免费云额度 2024-09 起调整，见 https://github.com/ariga/atlas/discussions/2670 、https://atlasgo.io/pricing）
- 零停机/expand-contract：Martin Fowler Parallel Change https://martinfowler.com/bliki/ParallelChange.html ；PG 锁清单 https://wiki.postgresql.org/wiki/ALTER_TABLE_locking_notes
- PG11+ fast default：https://www.postgresql.org/docs/11/release-11.html
- CREATE INDEX CONCURRENTLY：https://www.postgresql.org/docs/current/sql-createindex.html

## 4. 推荐方案（方向 C：migradiff 替代 apgdiff + 轻量迁移校验）

**4.1 恢复增量能力（migradiff 替代 apgdiff）**
- 用活跃 fork `migradiff`（Python CLI，纯 PostgreSQL 差异生成）替换 apgdiff：对比"发布包 schema vs 生产库 schema"生成差异 SQL。
- 沿用现有部署脚本交互：生成差异 → 预览 → 人工确认（'YES'）→ 执行。生成的 DDL 不含 GRANT/owner/数据回填，需评审后执行。
- 备选：Atlas 免费版（若未来接受登录/Pro 边界）；或维持 `pg_dump --schema-only` + 文本 diff 作轻量兜底。

**4.2 补迁移元数据与校验（防止重复执行/脚本被篡改）**
- 建 `migration_history` 表（文件名 + checksum），部署脚本：
  - 自动跳过已执行过的脚本（防重复执行幂等）；
  - 校验已执行脚本 checksum 未被改动（防"脚本被改后重跑"漂移）；
  - 只允许新增迁移文件，不改已发布文件。
- 生产账号回收手工 DDL 权限（`eams_user` 最小权限），所有变更走迁移脚本。

**4.3 明确不推荐**
- EF Core Migrations：需引入 DbContext、重写数据访问层，成本极高；且生成的 DDL 是通用模板（无 CONCURRENTLY、无 PG 特有能力表达）。
- Atlas Pro：extension/自定义类型等被付费墙，且需登录云服务。
- pgroll：零停机方案对内部系统过重（视图层多版本），适合高可用大流量场景。

## 5. 落地清单

- [ ] deploy-lxc137.ps1：用 migradiff 重建增量模式（生成→预览→确认→执行）
- [ ] 建立 migration_history 表与 checksum 校验逻辑
- [ ] 将手写编号脚本纳入同一执行框架（跳过已执行）
- [ ] 部署文档（05-database-init.md / 06-upgrade.md）同步更新
