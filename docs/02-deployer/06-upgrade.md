# 版本升级步骤

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.9.26325.002

---

## 安全加固（2026-08-13，可独立于版本升级执行）

### 变更概要

针对代码审查发现的两处凭据风险：

1. **默认管理员口令**：迁移脚本中 admin 初始密码（admin123）为已知值。
   全新部署：种子数据已设置 `force_change_password = TRUE`，首次登录强制改密。
   **存量库**：执行 `scripts/security-harden-20260813.sql` 第 1 步，为现有 admin 开启强制改密。
2. **数据源明文口令**：迁移脚本不再包含真实数据库口令（改为 `__CHANGE_ME__` 占位符）。
   **存量库**：`erp_settings_datasource` 表中现有真实口令属运行期配置，请按
   `scripts/security-harden-20260813.sql` 第 2 步说明轮换口令。

### 执行步骤（存量库）

```bash
# 进入数据库执行（替换连接参数）
psql -h <host> -U postgres -d eams2026 -f scripts/security-harden-20260813.sql
```

---

## v0.4.2026.0624 → v0.5.2026.0730

### 变更概要

本次升级**无需数据库迁移**，仅涉及前端依赖变更和代码调整。

### 升级步骤

1. **更新代码**
   ```bash
   git pull origin main
   git checkout v0.5.2026.0730
   ```

2. **重新安装前端依赖**
   ```bash
   cd src/EAMS2026.Web
   rm -rf node_modules
   npm cache clean --force
   npm install
   ```

3. **重新构建**
   ```bash
   # 前端
   npm run build
   
   # 后端
   dotnet publish -c Release -o ../../publish/api
   ```

4. **部署**
   - 停止旧服务
   - 更新 API 文件和前端静态文件
   - 启动新服务
   - 验证 Swagger 和核心功能

### 回滚步骤

1. 恢复旧版 API 文件
2. 恢复旧版前端文件
3. 重启服务

---

## v0.5.2026.0730 → v0.6.2026.0820

### 变更概要

- 报表汇总配置化（字段配置下拉选汇总方式，数据表下方显示「本页/总量」双值，支持 sum/count/month_count/avg/max/min）
- 报表模块拆分（ReportViewer → useReportViewer composable）、透视表旧格式兼容、日期选择修复
- 安全加固：消息回复越权修复、仪表盘 SSRF/SQL 注入防护、10 个控制器补 `[ApiController]`
- SQL 脚本整合为三类（schema/basedata/currentdata），新增迁移 `022`~`026`
- 数据库迁移：`022_CleanupLegacyIndexes`（清考勤旧索引）、`023_PermissionCleanup`（清 test:* 权限）、`024_RemoveInvalidAttendanceMenu`、`025_CleanupOperationLogIndexes`、`026_CleanupRedundantIndexes`

### 升级步骤（小白可逐步照做）

1. **更新代码**
   ```bash
   git pull origin main
   git checkout v0.6.2026.0820
   ```

2. **执行数据库迁移**（022~026，可重复执行；预期每个文件输出 `UPDATE/DROP/DO` 无报错）
   ```bash
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/022_CleanupLegacyIndexes.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/023_PermissionCleanup.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/024_RemoveInvalidAttendanceMenu.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/025_CleanupOperationLogIndexes.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/026_CleanupRedundantIndexes.sql
   ```

3. **重新构建并部署**
   ```bash
   # 前端
   cd src/EAMS2026.Web
   npm run build

   # 后端
   cd ../..
   dotnet publish src/EAMS2026.Api -c Release -o publish/api
   ```
   - 停止旧服务 → 覆盖 API 与前端静态文件 → 启动新服务

   > **DB-BACKUP 依赖（v0.6.2026.0820+，方案 A）**：数据库备份/恢复由 **PostgreSQL 所在 LXC（lxc137）通过 SSH 远程执行**，
   > API 所在 LXC（lxc131）**无需安装 postgresql-client**，只做控制流转（发起/展示/下载）。
   > 需配置（appsettings 顶层 `Backup` 段 或 环境变量，详见 `03-configuration.md`）：
   > ```json
   > "Backup": {
   >   "SshHost": "192.168.101.37",      // lxc137（PG 所在 LXC）
   >   "SshUser": "postgres",            // lxc137 上执行备份的用户
   >   "SshKey": "/root/.ssh/id_ed25519",// lxc131 → lxc137 免密私钥
   >   "RemoteBackupDir": "/db/backups/eams",  // lxc137 备份目录（生产既有；前端也可在线修改）
   >   "SshPort": 22
   > }
   > ```
   > 前提：lxc131 → lxc137 SSH 免密可用；lxc137 有 `pg_dump`/`pg_restore`（数据库安装自带）；未配置 `SshHost` 时按本地模式执行（需本机有 pg_dump）。
   > 备份文件生成在 lxc137（数据不走网络），下载时由 API 拉回本地临时文件；上传恢复时推送至 lxc137 后远程恢复。

4. **设置环境变量**（生产务必配置，PowerShell 用 `$env:`，Linux systemd 用 EnvironmentFile）
   ```bash
   Jwt__SecretKey=...   # 至少 32 字符
   DingTalk__AppKey=...
   DingTalk__AppSecret=...
   ```

5. **验证**（预期结果）
   - 登录成功、仪表盘正常
   - 报表设计 → 字段配置出现「汇总方式」下拉；执行报表后数据表下方显示 `汇总(当前页/总量)`
   - 消息收发正常（越权修复后仅参与方可回复）
   - 系统设置 → 数据库备份：点「立即备份」成功生成备份文件（侧边栏可见「数据库备份」菜单，依赖迁移 039/040）

### 回滚步骤

1. 恢复旧版 API/前端文件，重启服务（代码回滚）
2. 迁移 022~026 均为幂等清理（清冗余索引/无效权限），无需反向迁移；如需还原被清权限，从 `backups/sql-archive-20260813/` 恢复对应数据

---

## v0.6.2026.0820 → v0.6.2026.1016

### 变更概要

- 税票批量开票完善：未开票发货单不自动查询、基础数据列名映射配置化与清空功能、「检查修复 U8」链路注释/文案与实际行为（以本地为准覆盖写）对齐
- ODBC/FreeTDS 兼容修复、自动核销多条候选组合核销
- 发货签回 Web 化迁移（`erp_dispatch_operator` 字典表 + erp_dispatch 菜单/5 个 Tab 权限码 + 送货人字典菜单）、当日送货汇总/明细报表种子（id=50001/50002）——4 个新增独立 SQL
- 考勤 M12 打卡唯一约束、税票 M13 客户开票信息唯一约束与部分索引、数据权限 ④b 三键唯一索引——均并入模块 schema/basedata 整合脚本（幂等，重跑生效）
- 全项目审查修复（打印样式、路由守卫）、publish.ps1 构建日志与 UTF-8 输出改进
- U8 侧新增 `scripts/tax-repair-u8-sqlserver2005.sql`（SQL Server 2005 兼容，对象全部放辅助库 `ufdata_008`；Agent 计划任务段默认注释备用，当前用 EAMS 页面按钮执行）

### 升级步骤（小白可逐步照做）

1. **更新代码**
   ```bash
   git pull origin main
   git checkout v0.6.2026.1016
   ```

2. **执行数据库迁移**（PG，全部幂等可重复执行；执行顺序：schema 先于其 basedata）
   ```bash
   # 2a. 重跑 0820 以来有变更的整合脚本（M12/M13/④b 修复与权限点，均已并入）
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/schema/attendance_schema.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/schema/system_schema.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/schema/tax_schema.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/attendance_data.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/oa_data.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/tax_data.sql

   # 2b. 执行 0820 以来新增的独立脚本（发货签回 + 船运报表；schema 先于 data）
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/schema/dispatch_signback_schema.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/dispatch_signback_data.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/ship_summary_report_data.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/ship_detail_report_data.sql
   ```
   - 一次性条件项：`041_AdvanceDataPermissionSeq.sql`（推进数据权限 id 序列）——若 0820 升级时未执行过，此时补执行（setval 幂等）；已执行过则跳过
   - 2a 中三个 schema 脚本含数据去重兜底（打卡记录、tax_customer_info），已部署库直接重跑安全

3. **重新构建并部署**
   ```bash
   # 前端（publish.ps1 已内置 NODE_OPTIONS 大堆内存与构建日志）
   cd src/EAMS2026.Web
   npm run build

   # 后端
   cd ../..
   dotnet publish src/EAMS2026.Api -c Release -o publish/api
   ```
   - 停止旧服务 → 覆盖 API 与前端静态文件 → 启动新服务

4. **验证**（预期结果）
   - 登录成功、侧边栏版本号显示 `v0.6.2026.1016`
   - 税票 → 基础数据：列名映射可配置、「检查修复 U8」按钮执行后返回「回填 N 条；未修复 M 条」
   - 侧边栏出现「发货签回」「送货人字典」菜单（按权限），页面 5 个 Tab 正常切换
   - 报表管理出现「当日送货汇总表」「当日送货明细」（默认过滤当日）
   - 未开票发货单页不再自动查询（需手动触发）
   - 报表打印样式正常、路由守卫按权限跳转

### 回滚步骤

1. 恢复旧版 API/前端文件，重启服务（代码回滚）
2. 数据库无需反向迁移：全部脚本幂等（重跑即收敛），新增菜单/权限/报表种子对旧版无害（旧前端无对应路由，不点击即无影响）；如需彻底清理，按 `sys_permissions.code LIKE 'erp_dispatch%'` 与报表 id 50001/50002 删除

---

## v0.9.26290.001 → v0.9.26325.002

### 变更概要

- **签呈安全专项（P0）**：详情 IDOR 校验（GetDetailAsync 带 userId 可见性）、数据权限空集旁路封堵（哨兵 `__NO_ATTENDER__`）、5 个签呈控制器挂模块级 `oa-signform` 策略 + 审批三端点挂 `oa-signform:approve` 按钮级策略、打印渲染用户值 HTML 转义、附件上传扩展名白名单 + 下载 nosniff/MIME 回落
- **通知模块生产加固（C6）**：WebSocket 每会话发送锁（30s 超时）、准入多令牌 + `Notifier__ListenHost` 可配置（生产 127.0.0.1 + TLS 反代）、ack 归属校验（防枚举冒认）、命名管道 ACL（SYSTEM/管理员/已认证用户）
- **P1 五项**：本地 pg_dump/pg_restore 60 分钟超时（防 BackupLock 死锁）、OperationLogMiddleware 带上限缓冲流（修 Content-Length 不一致）、`NotifierClient` 配置节绑定补齐（修 Enabled 恒 false）、自动核销 U8 回写失败补偿（删孤儿审计）、ODBC 内联日期 InvariantCulture 解析
- **性能优化**：23 个带 override 的未密封叶子类 `sealed`、5 处静态字典 `FrozenDictionary`、4 处 Compiled 正则迁 `[GeneratedRegex]`、EAI 替换正则 ConcurrentDictionary 缓存、10 处 `ToLower/ToUpper` → Invariant

### 升级步骤

1. **备份数据库**（备份入口：系统设置 → 数据库备份）
2. **执行 6 个迁移脚本**（幂等，重跑安全；schema 先于 data）：`notify_schema` / `eai_schema` / `phone_call_schema` → `notify_data` / `eai_data` / `message_data`
3. **导入新增功能配置数据**（先审阅）：`scripts/import_new_features_config.sql`（幂等；notify_route_extension 三条 TEST-PC 测试路由按生产实际修改）
4. **部署**：API（deploy-lxc131/137）+ 前端（lxc132）照常；Notifier 中间件首次部署用 `deploy-lxc131-notifier.ps1`（前置清单见 docs/notify/03-deployment.md 第 1 节）
5. **启用通知**：appsettings `NotifierClient:Enabled=true`，三处 SharedToken 保持一致（/etc/eams-notifier.env、API、Agent）
6. 重启 API 使新权限点进入 JWT claims

---

## v0.8.26290.08012 → v0.9.26290.001

### 变更概要

- **新增 EAIExchange 模块**（次版本 0.8→0.9）：U8 EAI 数据交换工作台（`/erp/eai-exchange`，权限 `erp_eai`）——对 U8 单据执行 Query/Add/Delete/Edit；UFMeta_{账套} 元数据驱动（单据目录/字段映射免维护）；查询条件（逐条/SQL 脚本）与值替换规则可视化配置；查询测试→导入测试闭环；每次交换全文留痕日志（可回放重导）。设计文档：`01-developer/15-eai-exchange-design.md`
- PG 新增三表 `eai_filter`/`eai_replace`/`eai_log`（U8 侧零自研对象）；旧工具的远程账套/VPN 动态解析机制**停用不迁移**（仅本地通道 `LocalSrv`）
- 联调修复：请求 XML 声明统一 utf-8、响应 charset 解码 + GB2312 编码提供器、替换规则源值/目标值必填校验（整值替换源值填 `*`）、导入面板懒挂载带入丢失

### 升级步骤

1. **备份数据库**（备份入口：系统设置 → 数据库备份）

2. **执行迁移脚本**（幂等，重跑安全；schema 先于 data）
   ```bash
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/schema/eai_schema.sql
   psql -h <host> -U postgres -d eams2026 -f src/EAMS2026.Infrastructure/Migrations/basedata/eai_data.sql
   ```

3. **补 API 配置**（appsettings.json 新增节，无凭据；本地服务器按实际改）
   ```jsonc
   "EaiSettings": {
     "UriPath": "/u8eai/import.asp",
     "LocalSrv": "u8srv",
     "LocalPort": 80,
     "TimeoutSeconds": 600
   }
   ```

4. **权限授权**：系统管理 → 角色管理，为相关角色勾选「EAI数据交换」（`erp_eai`）及按钮权限（`erp_eai:config`/`:query`/`:import`）；⚠️ 导入测试直接写 U8 单据，`erp_eai:import` 从严授权

5. **重新构建并部署**（同上一章节第 3 步：前端 `npm run build` + 后端 `dotnet publish` → 停旧服 → 覆盖 → 启动）

### 验证（预期结果）

- 登录成功、侧边栏出现「ERP辅助 → EAI数据交换」菜单（按权限）
- 进入页面：账套下拉有值（EAI_SenderAccount）；选账套后单据目录自动带出（读 UFMeta_{账套}）
- 配置查询条件/SQL 脚本 → 查询测试返回请求/响应 XML（中文正常无乱码），值替换生效
- 「带入导入测试」自动填充响应 XML；日志区可检索、可回放
- 导入测试（Add/Edit/Delete）计划月底验证，首次执行前先在测试账套演练

### 回滚步骤

1. 恢复旧版 API/前端文件，重启服务（代码回滚）
2. 数据库无需反向迁移：两个脚本幂等，新增表/菜单对旧版无害；如需彻底清理，`DROP TABLE eai_filter, eai_replace, eai_log` 并按 `sys_permissions.code LIKE 'erp_eai%'` 删除权限行
