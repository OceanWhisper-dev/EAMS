# 版本升级步骤

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.6.2026.0820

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
