# 税票管理模块 生产部署方案

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-08-13
> 适用：把开发端（本机）已完成的税票模块数据库变更同步到生产端（lxc137 / 192.168.101.37）

---

## 1. 部署范围（本次变更清单）

税票模块（数电票导入/查询/核销 + 批量开票）涉及四处变更：

| 类别 | 内容 | 说明 |
|------|------|------|
| **PostgreSQL 结构 + 种子** | `005_TaxInvoice_Schema.sql` + `005_TaxInvoice_Data.sql`（`src/EAMS2026.Infrastructure/Migrations/`） | 税票主表/明细/关联/核销 5 表 + 批量开票 6 表 + 2 视图 + 菜单/权限 + 字段字典 |
| **PostgreSQL 数据** | 历史税票数据、基础数据 | 原税票库（SQL Server `tax`）与 U8 基础数据（`ufdata_008`）迁移脚本 |
| **U8 SQL Server** | `scripts/alter-tax-u8-stage1-prod.sql` | `ufdata_008_2026` 建临时表 `tax_CheckingLog` + 改 SP `dflproc_taxGenerateTaxInvoiceData`（加 `@checkTime` 参数） |
| **应用代码** | API（`EAMS2026.Api/Application/Infrastructure`）+ 前端（`EAMS2026.Web`） | 税票 6 个页面 + 批量开票 + 权限点 |

> 其他模块（考勤/报表/ERP辅助/签呈/系统管理）不在本次范围，**生产库不允许全量覆盖**（生产有运行中的考勤、报表、用户等业务数据）。

### 1.1 迁移文件明细（已按 001-004 模式整合为 Schema + Data 两个文件）

| 文件 | 内容 | 类型 |
|------|------|------|
| `005_TaxInvoice_Schema.sql` | 税票 5 表（bill_main/detail/ref_erp/verification_main/detail）+ 2 视图 + 批量开票 6 表（batch/detail/result/template/template_column_map/field_dict）+ 基础数据 2 表（goods_tax_code/customer_info） | 纯 DDL（幂等） |
| `005_TaxInvoice_Data.sql` | 税票菜单/权限 + 批量开票权限 + 字段字典种子 + 跨模块菜单补齐与修正（系统/ERP/考勤/OA）+ 超级管理员授权 | 纯 DML（幂等） |

> 原拆分文件 `006`~`013` 已归档至 `backups/sql-archive-20260813/`：009~013 联调补丁（taxautoid 列 / 列加宽 / TEXT / sheet_names / file_bytes）已并入 Schema 最终表定义，006/007 菜单数据已并入 Data。**生产只需执行上面两个文件。**

---

## 2. 部署方式决策

| 方案 | 说明 | 结论 |
|------|------|------|
| **A. 增量：直接执行幂等迁移脚本** | 把 005~013 用 psql 应用到生产库 | ✅ **推荐**。脚本自带种子数据（权限/菜单/字段字典/数据修复），migradiff 无法生成这些 |
| B. 增量：`deploy-lxc137.ps1 -Incremental`（migradiff 对比） | 只生成 schema DDL 差异 | ⚠️ 仅结构。**会漏掉菜单/权限/字段字典等种子数据与 007 数据修复**，不推荐单独使用 |
| C. 全量：从发布包 dump 恢复 | 删除生产库重建 | ❌ **禁止**。会清空生产业务数据 |

> migradiff 可作**双保险**（对比 schema 是否一致），但**不作为生产执行手段**（见 `08-schema-diff-tools.md` 调研结论：生产执行只用版本化前向迁移）。

---

## 3. 部署前提

- [ ] 生产库可访问（SSH root@192.168.101.37，plink/pscp 在 `scripts/` 下）
- [ ] 本机 PostgreSQL 客户端（`D:\Scoop\apps\postgresql\current\bin`）
- [ ] 原税票库 SQL Server（`Server=db;Database=tax`）与 U8（`Server=u8srv;Database=ufdata_008`）**从开发机可访问**（导入脚本直连源库）
- [ ] 已确认生产库当前无税票表（`SELECT to_regclass('public.erp_tax_bill_main')` 返回空）
- [ ] 已备份生产库（见第 4 步）
- [ ] 当前工作区代码 = 税票模块最终版（未提交的改动全部在，构建前先确认）

---

## 4. 步骤

### 阶段 0：备份生产库（必做）

```powershell
# 方式一：部署脚本仅备份（推荐）
.\scripts\deploy-lxc137.ps1 -BackupOnly

# 方式二：服务器上手动备份
# ssh root@192.168.101.37
# sudo -u postgres pg_dump -F c eams2026 -f /db/backups/eams/eams2026_before_tax_$(date +%Y%m%d_%H%M%S).dump
```

同时把备份下载到本地 `database/init/`（同 `eams2026_before_deploy_*` 惯例）。

### 阶段 1：重新生成发布包（⚠️ 当前最新发布包已过期）

> **注意**：`publish/v0.5.2026.0730_20260810-1601/database/` 里是合并归档**之前**的旧迁移文件（`001_CoreSchema.sql`…`030_ErpVouchModify.sql`），**不含税票迁移**。必须重跑 `publish.ps1` 生成新包。

```powershell
.\scripts\publish.ps1
```

- 构建后端（税票 Controller/Service）+ 前端（税票 6 页面）+ `pg_dump` 备份开发库 + 拷贝新迁移脚本
- 生成目录：`publish/v0.5.2026.0730_20260813-HHMM/`

**验证发布包**：
```powershell
# database/ 必须包含新合并文件 001~013
Get-ChildItem publish/v0.5.2026.0730_*/database/*.sql | Select-Object Name
# 应包含 005_TaxInvoice_Schema.sql / 005_TaxInvoice_Data.sql（整合后的两个文件）
# api/ 与 web/ 时间戳为本次构建
```

### 阶段 2：PostgreSQL 结构 + 种子更新（生产 lxc137）

用 psql 按顺序应用迁移文件（先 Schema 后 Data，均幂等）：

```powershell
# 1) 上传迁移脚本到生产服务器
#    pscp -l root -pw <pwd> src/EAMS2026.Infrastructure/Migrations/005_TaxInvoice_Schema.sql \
#                              src/EAMS2026.Infrastructure/Migrations/005_TaxInvoice_Data.sql \
#                          root@192.168.101.37:/tmp/tax-mig/

# 2) 服务器上以 postgres 身份按顺序执行
#    sudo -u postgres psql -d eams2026 -v ON_ERROR_STOP=1 -f /tmp/tax-mig/005_TaxInvoice_Schema.sql || exit 1
#    sudo -u postgres psql -d eams2026 -v ON_ERROR_STOP=1 -f /tmp/tax-mig/005_TaxInvoice_Data.sql || exit 1

# 3) 修复新对象属主与权限（以 postgres 建的默认属主是 postgres → 转给 eams_user）
#    sudo -u postgres psql -d eams2026 -c "REASSIGN OWNED BY postgres TO eams_user;"
#    sudo -u postgres psql -d eams2026 -c "GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO eams_user;"
#    sudo -u postgres psql -d eams2026 -c "GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO eams_user;"
#    sudo -u postgres psql -d eams2026 -c "GRANT ALL PRIVILEGES ON ALL FUNCTIONS IN SCHEMA public TO eams_user;"
```

**验证**：
```sql
-- 表
SELECT table_name FROM information_schema.tables
WHERE table_schema='public' AND table_name IN
('erp_tax_bill_main','erp_tax_bill_detail','erp_tax_ref_erp','erp_tax_verification_main','erp_tax_verification_detail',
 'erp_tax_batch','erp_tax_batch_detail','erp_tax_batch_result','erp_tax_template','erp_tax_template_column_map',
 'erp_tax_field_dict','tax_goods_tax_code','tax_customer_info');
-- 权限
SELECT code, name, type FROM sys_permissions WHERE code LIKE 'erp_tax%';
-- 超级管理员已授权
SELECT count(*) FROM sys_role_permissions rp JOIN sys_permissions p ON p.id=rp.permission_id
WHERE rp.role_id=1 AND p.code LIKE 'erp_tax%';
```

### 阶段 3：数据同步（生产 PostgreSQL）

`tax-data-sync.ps1` 默认指向**本机**，生产执行必须改 `-TargetConn` 指向生产，**先确认再执行**（脚本会 TRUNCATE 目标表后重建）。

```powershell
# ① 基础数据（商品税收编码 / 客户开票信息）——从 u8srv/ufdata_008
powershell -ExecutionPolicy Bypass -File scripts/tax-data-sync.ps1 -Mode base `
  -SourceConn "Server=u8srv;Database=ufdata_008;User ID=sa;Password=***;TrustServerCertificate=True" `
  -TargetConn "Host=192.168.101.37;Port=5432;Database=eams2026;Username=eams_user;Password=***"

# ② 历史税票数据（原税票库 SQL Server tax，SinceDate 默认 2026-01-01，可按需调整）
powershell -ExecutionPolicy Bypass -File scripts/tax-data-sync.ps1 -Mode history `
  -SourceConn "Server=db;Database=tax;User ID=sa;Password=***;TrustServerCertificate=True" `
  -TargetConn "Host=192.168.101.37;Port=5432;Database=eams2026;Username=eams_user;Password=***"
```

> **决策点**：生产是否需要同步历史税票数据、时间范围多大（默认 `2026-01-01` 起）？由业务确认。若生产不需要历史数据可跳过 ②（新票从导入功能录入）。

**验证**：
```sql
SELECT 'bill_main' t, count(*) FROM erp_tax_bill_main UNION ALL
SELECT 'bill_detail', count(*) FROM erp_tax_bill_detail UNION ALL
SELECT 'ref_erp', count(*) FROM erp_tax_ref_erp UNION ALL
SELECT 'goods_tax_code', count(*) FROM tax_goods_tax_code UNION ALL
SELECT 'customer_info', count(*) FROM tax_customer_info;
```

### 阶段 4：U8 SQL Server 改造（ufdata_008_2026）

```sql
-- 目标库：U8SRV / ufdata_008_2026（用 Navicat 或 sqlcmd 执行）
-- 文件：scripts/alter-tax-u8-stage1-prod.sql
-- 内容：建本库临时表 tax_CheckingLog + ALTER PROCEDURE dflproc_taxGenerateTaxInvoiceData（加 @checkTime，表引用改本库）
```

- 前置：开发阶段版 `alter-tax-u8-stage1.sql`（视图函数化）已在开发 U8 验证，生产 U8 需确认视图 `dflview_taxBeforeCheck_Dispatch` 存在
- SP 用 `ALTER PROCEDURE`，保留现有授权，无 DROP 窗口期
- 执行后核对输出中的校验提示（临时表 + SP 参数）

### 阶段 4.1（可选）：基础数据定时修复存储过程

> 目标：把「税票管理-基础数据」页的"检查修复 U8"（客户开票信息 / 商品税收编码）做成存储过程，用 SQL Server 计划任务定时执行，无人值守地把 EAMS 维护的开票信息修复回 U8 档案（U8 界面改脏的、U8 后补建的客户）。

**环境前提（三库分工，SQL Server 2005 同服务器）**：

| 库 | 角色 | 本功能涉及对象 |
|----|------|----------------|
| `ufdata_008`（辅助库，账套号非 008 时替换为实际库名） | 本功能**全部对象**集中于此（跨年度存活） | 基准表 `tax_CustomerInfo` / `tax_GoodsTaxCode`（原表**即基准**，不新建、不种子拷贝）；配置表 `tax_RepairConfig`（单行=当前生产库名）；日志表 `tax_RepairRun`/`tax_RepairLog`；三个 SP |
| `ufdata_008_2026`（U8 年度生产库） | 仅被**跨库引用** | 修复目标 `Customer` / `inventory`；**本脚本不在生产库建任何对象**（生产库零自研对象，贴近 U8 原状） |
| `eams2026`（PostgreSQL） | EAMS 本地基础数据权威 | `tax_customer_info` / `tax_goods_tax_code`（页面读写） |

**为什么 SP 放辅助库而不是生产库**：生产库 `dfl*` 对象均为自研（非 U8 原版）、每年年结转后需手动重建；修复 SP 放辅助库后，生产库零自研对象、Agent 作业建一次永不动、年结只 `UPDATE tax_RepairConfig` 一行。生产库名经动态 SQL 拼三段名引用（同服务器跨库读写在 2005 合法；2005 限制的是跨**服务器** TVF）。

**数据流**：

```
EAMS 页面保存/导入 ─► PG（本地权威）─► ufdata_008 基准表（同步 upsert；清空基础数据时同步清空）
                                        │ 计划任务（Agent，每日）
                                        ▼
ufdata_008.dbo.dflproc_taxRepairBaseData ─► 读 tax_RepairConfig 取生产库名
                                       ─► 动态 SQL 跨库覆盖 <生产库>.Customer / inventory.cinvdefine5
                                       └──► 辅助库 tax_RepairRun / tax_RepairLog（执行日志）
```

```sql
-- 执行上下文：U8SRV / ufdata_008（辅助库，sqlcmd -d ufdata_008 -f 65001）
-- 文件：scripts/tax-repair-u8-sqlserver2005.sql
-- 内容（SQL Server 2005 兼容，幂等，可重复执行）：
--   1) 配置表 tax_RepairConfig（种子值 ufdata_008_2026；年结只 UPDATE 这一行）
--   2) 日志表 tax_RepairRun / tax_RepairLog（建在辅助库；每次执行汇总 + 未修复明细）
--   3) 部署自检（本库只读：基准表存在性/行数、autoid 列形态、配置的生产库名存在）
--   4) dflproc_taxRepairCustomerU8：读本库 tax_CustomerInfo，动态 SQL 跨库覆盖生产库 Customer 六字段
--      （cCusName 匹配 0 行记日志不修改；同名多行全部覆盖）
--   5) dflproc_taxRepairGoodsU8：读本库 tax_GoodsTaxCode，动态 SQL 跨库覆盖生产库 inventory.cinvdefine5
--      （生产库无此分类记日志不修改；空编码/空值不参与）
--   6) 入口 dflproc_taxRepairBaseData：顺序执行客户→商品，单项失败不影响另一项
--   7) 一次性清理上一版误建在生产库的日志表/SP（幂等，可忽略无输出）
--   8) （可选）Agent 作业注册段（辅助库内执行，@database_name 固定辅助库）
```

- **修复语义与页面"检查修复 U8"按钮一致**（以 EAMS 实际执行行为为准）：客户 `cCusName` 匹配 0 行仅记日志、匹配 ≥1 行（含同名）覆盖写六字段；商品分类存在即覆盖写 `cinvdefine5`（已有值也覆盖，空编码/空税收编码不参与）
- **基准数据来源**：EAMS 保存/Excel 导入成功后自动 upsert 到辅助库基准表（应用侧已内置，默认 `ufdata_{ErpSettings:AccountSet}.dbo.*`，可经 `ErpSettings:BaseDataTables` 显式覆盖）；清空基础数据时先清基准表再清 PG（防旧基准回写）
- **执行脚本输出检查**：`[错误]` 行表示辅助库基准表缺失或配置的生产库名不存在；`[警告]` 行表示 `autoid` 为 NOT NULL 且非 IDENTITY、无默认值——按提示先 `ALTER TABLE dbo.tax_CustomerInfo ALTER COLUMN autoid INT NULL` 再继续
- **年度切换（两步）**：U8 新年新建 `ufdata_008_2027` 后：
  1. `UPDATE ufdata_008.dbo.tax_RepairConfig SET u8_db_name = N'ufdata_008_2027'`（SP 自动读新库，**计划任务本身不动**）
  2. 新年度生产库给计划任务登录授权 `UPDATE Customer / inventory`（旧库授权随旧库保留）
  辅助库对象（基准/配置/日志/SP）跨年度存活无需重建；生产库自研 `dfl*` 视图/函数仍按原流程在新年度库手动重建（与本脚本无关）
- **计划任务注册**：2005 的 Agent 是**按库注册**——在**辅助库 `ufdata_008`** 内执行脚本第八节的 `sp_add_job` 段（时间按需改）；U8 服务器未开 Agent 则用 Windows 计划任务：`sqlcmd -S u8srv -d ufdata_008 -f 65001 -Q "EXEC dbo.dflproc_taxRepairBaseData"`
- **权限**（动态 SQL 以调用者身份执行，非 SP 拥有者）：计划任务所用 SQL 登录需对**辅助库**有 `EXECUTE dflproc_taxRepairBaseData` + 基准表/配置表 SELECT + 日志表 INSERT，对**生产库**有 `Customer` / `inventory` 的 UPDATE；EAMS 应用账号需对**辅助库**两张基准表有 SELECT + INSERT + UPDATE（保存/导入时同步）
- 执行完手动跑一次 `EXEC dbo.dflproc_taxRepairBaseData`（辅助库），查 `tax_RepairRun` 确认 scanned/repaired/unrepaired 符合预期

### 阶段 5：应用部署（API + 前端）

```powershell
# 数据库已手动更新，跳过 lxc137，只部署 API + Nginx
.\scripts\deploy-production.ps1 -PublishDir publish/v0.5.2026.0730_20260813-HHMM -SkipDatabase
# 等价于：lxc131（API）→ lxc132（Nginx）
```

> 生产 `appsettings.json` 若与开发不同（连接串/SecretKey），按 `03-configuration.md` 在服务器上核对，避免覆盖。

### 阶段 6：部署后验证清单

#### 功能
- [ ] 登录系统，侧边栏出现「ERP辅助 → 税票管理」及 5 个子菜单（发票导入/查询/核销/未开票发货单/批量开票）
- [ ] 发票导入：上传数电票 xlsx，能解析主表/明细，备注自动核销成功/待核销提示正确
- [ ] 发票查询 / 核销处理：历史数据可见，手工核销可用
- [ ] 未开票发货单：能查询（走 U8 视图），勾选 → 生成 → 导出金税模板（导出文件保留下拉字典/样式/数据验证 = `file_bytes` 生效）
- [ ] 模板管理：上传金税模板 → 自动列映射 → 保存成功
- [ ] 基础数据：商品税收编码 / 客户开票信息 可见，Excel 导入可用
- [ ] 批量开票生成后，U8 `tax_CheckingLog` 有对应批次 `checkTime` 数据，SP 结果集正常
- [ ]（可选）在基础数据页保存/导入一条记录后，辅助库 `ufdata_008.dbo.tax_CustomerInfo` / `tax_GoodsTaxCode` 有对应基准行；在辅助库手动 `EXEC dbo.dflproc_taxRepairBaseData` 后 `tax_RepairRun` 有记录，且生产库 `Customer` / `inventory` 对应字段被覆盖

#### 权限
- [ ] `super_admin` 可见全部税票菜单/按钮（005/007/008 已自动授权 role_id=1）
- [ ] 其他角色如需使用，在「权限管理」中手动授权（脚本只授超级管理员）

#### 数据
- [ ] 税票 5 表 / 批量开票 6 表行数符合预期
- [ ] `erp_tax_template` 有模板版本记录（含 `file_bytes`）
- [ ] 操作日志/API 日志无异常

---

## 5. 回滚方案

| 层 | 回滚操作 |
|----|----------|
| PostgreSQL | `pg_restore -U postgres -d eams2026 <阶段0备份.dump>`（推荐，一次还原）<br>或手动：`DROP TABLE IF EXISTS erp_tax_* , tax_* ; DROP VIEW IF EXISTS v_erp_tax_invoice, v_erp_tax_main_verification;` 再删 `sys_permissions` 中 `erp_tax%` 记录及 `sys_role_permissions` 关联 |
| U8 SQL Server（阶段 4） | 恢复旧版 SP（备份 `dflproc_taxGenerateTaxInvoiceData` 定义）+ `DROP TABLE dbo.tax_CheckingLog`（生产库 `ufdata_008_2026` 内） |
| U8 SQL Server（阶段 4.1 定时修复，可选） | 辅助库 `ufdata_008` 内：停用/删除 Agent 作业 `税票基础数据检查修复U8`；`DROP PROCEDURE dbo.dflproc_taxRepairBaseData, dbo.dflproc_taxRepairCustomerU8, dbo.dflproc_taxRepairGoodsU8; DROP TABLE dbo.tax_RepairConfig, dbo.tax_RepairRun, dbo.tax_RepairLog`（基准表 `tax_CustomerInfo`/`tax_GoodsTaxCode` 不删，EAMS 保存/导入仍在使用） |
| 应用 | 用上一个发布包覆盖 `api/` 与 Nginx 静态目录，重启服务 |

---

## 6. 风险与注意

1. **禁止全量恢复**：生产有运行业务数据，只做增量。
2. **发布包过期**：现有最新发布包 `database/` 是旧文件，**必须重跑 `publish.ps1`**。
3. **导入脚本会 TRUNCATE**：`tax-data-sync.ps1`（`-Mode base` / `-Mode history`）都是「先清空目标表再重建」，执行前**再三核对 `-TargetConn` 指向生产**，写错会清空错误环境。
4. **属主修复**：以 `postgres` 执行的 DDL 建出的新对象属主为 postgres，必须 `REASSIGN OWNED BY postgres TO eams_user` + GRANT，否则 `eams_user`（应用连接用户）无权访问。
5. **金税模板二进制在库里**（`erp_tax_template.file_bytes`）：模板通过 UI 上传，版本化管理；生产首次使用需人工上传一次金税模板。
6. **凭据不落库**：密码走交互输入 / 参数，不写入脚本或文档。
7. **迁移文件已整合**：税票模块已按 001-004 模式整合为 `005_TaxInvoice_Schema.sql` + `005_TaxInvoice_Data.sql` 两个文件，生产只跑这两个；原 006~013 已归档（`backups/sql-archive-20260813/`），不要在新环境单独执行。
8. **U8 库名**：生产 U8 库是 `ufdata_008_2026`（非 `ufdata_008`），阶段 4 生产版脚本在**生产库**内执行；阶段 4.1 修复脚本在**辅助库** `ufdata_008` 内执行（生产库名经 `tax_RepairConfig` 配置，年结只改这一行）。
