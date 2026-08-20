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
| U8 SQL Server | 恢复旧版 SP（备份 `dflproc_taxGenerateTaxInvoiceData` 定义）+ `DROP TABLE dbo.tax_CheckingLog` |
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
8. **U8 库名**：生产 U8 库是 `ufdata_008_2026`（非 `ufdata_008`），生产版脚本已按此编写，执行时确认连接的是生产库。
