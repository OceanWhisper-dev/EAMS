# 配置文件说明

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## appsettings.json 结构

```json
{
  "EAMS": {
    "Version": "v0.9.26325.002",
    "BuildDate": "2026-10-17"
  },
  "Serilog": { /* 日志配置 */ },
  "ConnectionStrings": {
    "DefaultConnection": "Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=your_password",
    "HwattConnection": "Server=db;Database=HWATT;User ID=sa;Password=***;TrustServerCertificate=True"
  },
  "ErpSettings": {
    "AccountSet": "008",
    "DataSourceName": "erp_u871_currentYear"
  },
  "Jwt": {
    "SecretKey": "must_be_at_least_32_characters_long!",
    "Issuer": "EAMS2026",
    "Audience": "EAMS2026",
    "ExpireMinutes": 1440
  },
  "DingTalk": {
    "AppKey": "your_appkey",
    "AppSecret": "your_appsecret"
  },
  "HwattImport": {
    "BrchId": 3,
    "DefaultSyncStartDate": "2024-01-01",
    "BatchDays": 7
  },
  "Dashboard": {
    "RecentLogLimit": 10
  }
}
```

## 各字段说明

### ConnectionStrings

| 键 | 说明 | 必填 |
|----|------|------|
| DefaultConnection | PostgreSQL 主库连接串 | ✅ |
| HwattConnection | HWATT 考勤机 SQL Server 连接串 | HWATT 导入时需要 |

### Jwt

> ⚠️ 安全要求（S4）：`SecretKey` 不允许明文写入 appsettings.json 提交源码。
> `appsettings.json` 中已改为占位符 `__SET_ENV_Jwt__SecretKey__`，必须通过**环境变量 `Jwt__SecretKey`** 注入真实密钥，否则服务启动直接抛异常（防止误用弱密钥/泄露密钥）。

| 键 | 说明 | 默认值 | 必填 |
|----|------|--------|------|
| SecretKey | Token 签名密钥，≥32 字符（环境变量 `Jwt__SecretKey` 注入） | - | ✅ |
| Issuer | 签发者 | EAMS2026 | - |
| Audience | 受众 | EAMS2026 | - |
| ExpireMinutes | Token 过期分钟数 | 1440 | - |

### ErpSettings

| 键 | 说明 | 默认值 |
|----|------|--------|
| AccountSet | U8 账套编码 | 008 |
| DataSourceName | 数据源名称（用于从 erp_rpt_datasource 表查找连接串） | erp_u871_currentYear |

### 部署约束（Q3：登录限速为进程内存级，仅支持单实例）

> ⚠️ **登录失败限速（S3）与导入任务进度（B5）均为进程内内存状态，仅支持 API 单实例部署。**
> - 登录限速计数存于 `AuthService` 的 `static` 字典（每进程一份）：同一用户名连续 5 次失败锁定 15 分钟。
> - 若横向扩容为多实例（如负载均衡后多个 API 进程），限速计数互不共享，暴力破解可分散到不同实例绕过；
>   导入任务（SignalR）进度也仅本进程可见，跨实例订阅会失败。
> - **约束**：生产环境 API 只能部署 1 个实例；如需多实例，须将登录限速与导入任务状态改造为 Redis/DB 共享（当前未实现）。
> - 定位依据：`AuthService.cs`（`static readonly ConcurrentDictionary` 注释）、`ImportTaskService.cs`。

### DingTalk

> ⚠️ 安全要求（S4）：`AppKey`/`AppSecret` 不允许明文写入 appsettings.json 提交源码。
> `appsettings.json` 中已改为占位符 `__SET_ENV_DingTalk__AppKey__` / `__SET_ENV_DingTalk__AppSecret__`，必须通过**环境变量 `DingTalk__AppKey` / `DingTalk__AppSecret`** 注入；未注入时钉钉同步会抛"占位符"异常（有意的安全拦截）。

| 键 | 说明 |
|----|------|
| AppKey | 钉钉应用 AppKey（环境变量 `DingTalk__AppKey` 注入） |
| AppSecret | 钉钉应用 AppSecret（环境变量 `DingTalk__AppSecret` 注入） |

### HwattImport

| 键 | 说明 | 默认值 |
|----|------|--------|
| BrchId | HWATT 分公司 ID | 3 |
| DefaultSyncStartDate | 首次同步起始日期 | 2024-01-01 |
| BatchDays | 每批同步天数 | 7 |

### Backup（数据库备份·方案 A 远程执行）

> 数据库备份/恢复（系统设置 → 数据库备份）由 **PostgreSQL 所在 LXC（lxc137）通过 SSH 远程执行**，
> API 所在 LXC（lxc131）只做控制流转，**无需安装 postgresql-client**。配置了 `SshHost` 即启用远程模式；
> 未配置时按**本地模式**执行（需 API 所在机有 pg_dump/pg_restore，开发环境）。

| 键 | 说明 | 默认值 |
|----|------|--------|
| `SshHost` | PG 所在 LXC 的 IP/主机名（如 lxc137 `192.168.101.37`）；配置后启用远程模式 | 空（本地模式） |
| `SshUser` | lxc137 上执行备份的用户（需能本地连 PG，通常 `postgres`） | `postgres` |
| `SshKey` | lxc131 → lxc137 免密私钥路径（如 `/root/.ssh/id_ed25519`） | 空（默认用户家目录密钥） |
| `SshPort` | SSH 端口 | 22 |
| `RemoteBackupDir` | lxc137 上备份文件目录（需有写权限；生产既有 `/db/backups/eams`） | `/db/backups/eams` |

> **远程目录优先级**：前端"系统设置 → 数据库备份 → 远程备份目录"（存 `sys_config.db_backup.remote_dir`，可在线修改）**优先于** `RemoteBackupDir` 配置。
> 备份文件生成在 lxc137（数据不走网络）；下载时由 API 拉回本地临时文件；上传恢复时推送至 lxc137 后远程恢复。

**appsettings.json 配置示例（顶层 `Backup` 段）**：
```json
"Backup": {
  "SshHost": "192.168.101.37",
  "SshUser": "postgres",
  "SshKey": "/root/.ssh/id_ed25519",
  "SshPort": 22,
  "RemoteBackupDir": "/db/backups/eams"
}
```

**环境变量方式（生产推荐，systemd EnvironmentFile）**——`/etc/eams-api.env` 内容示例：
```bash
Backup__SshHost=192.168.101.37
Backup__SshUser=postgres
Backup__SshKey=/root/.ssh/id_ed25519
Backup__SshPort=22
Backup__RemoteBackupDir=/db/backups/eams
```
> 键名用**双下划线**（.NET 约定 `__` 映射 `:`）；SshKey 指向免密私钥（与 lxc137 上写入的公钥对应）。

**生效步骤（lxc131 上 root，服务名 `eams-api`）**：
```bash
systemctl cat eams-api | grep -i environment   # 确认 unit 引用了 EnvironmentFile=/etc/eams-api.env
systemctl daemon-reload                         # 重新加载 unit（EnvironmentFile 变更后必须）
systemctl restart eams-api                      # 重启 API 加载新环境变量
systemctl show eams-api -p Environment | tr ' ' '\n' | grep Backup  # 确认已加载 Backup__*
```

### Backup 前置：SSH 免密（lxc131 → lxc137）

> `postgres` 是系统用户（home 为 `/db/pgdata`），密码可能被锁定或 sshd 禁用密码认证——
> **推荐直接写公钥（不依赖密码认证）**。

**第 1 步：lxc131 生成密钥**（如已有 `id_ed25519.pub` 可跳过）
```bash
ssh-keygen -t ed25519 -N "" -f /root/.ssh/id_ed25519
cat /root/.ssh/id_ed25519.pub   # 复制输出（ssh-ed25519 开头的一行）
```

**第 2 步：在 lxc137 上以 root 写公钥到 postgres 用户**（把上一步那行公钥替换进命令）
```bash
mkdir -p /db/pgdata/.ssh
echo 'ssh-ed25519 AAAA...你的公钥内容...' >> /db/pgdata/.ssh/authorized_keys
chown -R postgres:postgres /db/pgdata/.ssh
chmod 700 /db/pgdata/.ssh
chmod 600 /db/pgdata/.ssh/authorized_keys
```
> 权限三件套（属主 postgres、目录 700、文件 600）缺一不可——sshd `StrictModes` 会拒绝属主/权限错误的 authorized_keys。

**第 3 步：lxc131 验证免密**
```bash
ssh -i /root/.ssh/id_ed25519 postgres@192.168.101.37 "echo OK"
```
输出 `OK` 即成功；之后把 `Backup__SshKey=/root/.ssh/id_ed25519` 配入环境变量。

**备选（仅当 sshd 允许密码认证）**：lxc137 上 root 执行 `passwd postgres` 设密码后，lxc131 用 `ssh-copy-id postgres@192.168.101.37`。
**仍失败时诊断**（lxc137 root）：
```bash
grep -E "PasswordAuthentication" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/*.conf 2>/dev/null
passwd -S postgres        # L=锁定 / P=可用
ls -ld /db/pgdata /db/pgdata/.ssh 2>/dev/null
```

## 示例配置（appsettings.example.json）

项目提供脱敏后的示例配置 `appsettings.example.json`，复制后修改敏感字段即可使用。

---

## 敏感配置注入（环境变量，LXC / Debian 12）

> 适用：后端 API 部署在 PVE LXC（Debian 12）容器，由 **systemd** 托管（服务名 `eams-api`）。
> 安全要求（S4）：JWT 密钥与钉钉凭据**不写进 appsettings.json**（仓库中为 `__SET_ENV_*` 占位符），
> 改由环境变量注入，避免密钥随源码/发布包泄露。

### 需要注入的环境变量

| 环境变量（.NET 约定：`__` 代替 `:`） | 对应 appsettings 键 | 必填 | 说明 |
|---|---|---|---|
| `Jwt__SecretKey` | `Jwt:SecretKey` | ✅ | JWT 签名密钥，≥32 字符 |
| `DingTalk__AppKey` | `DingTalk:AppKey` | 钉钉同步需要 | 钉钉应用 AppKey |
| `DingTalk__AppSecret` | `DingTalk:AppSecret` | 钉钉同步需要 | 钉钉应用 AppSecret |

> 其余配置（连接串、ERP 账套等）仍走 `appsettings.json`。
> 数据库口令如需隐藏，同样可用环境变量 `ConnectionStrings__DefaultConnection` 覆盖。

### 推荐：systemd EnvironmentFile（持久、重启生效）

在 LXC 内创建密钥文件（建议权限 600，属主为运行服务的用户）：

```bash
# 与生产现行一致：/etc/eams-api.env（服务名 eams-api 对应，勿用旧路径 /etc/eams/eams-api.env）
sudo tee /etc/eams-api.env > /dev/null <<'EOF'
# EAMS API 敏感配置（勿提交 git，权限 600）
Jwt__SecretKey=你的32位以上随机密钥
DingTalk__AppKey=你的钉钉AppKey
DingTalk__AppSecret=你的钉钉AppSecret
EOF
sudo chmod 600 /etc/eams-api.env
```

修改 systemd 服务单元，让 API 进程读取该文件：

```ini
# /etc/systemd/system/eams-api.service
[Service]
User=www-data          # 按实际运行用户调整
EnvironmentFile=/etc/eams-api.env
ExecStart=/usr/bin/dotnet /opt/eams/publish/api/EAMS2026.Api.dll
# ...其余指令保持
```

重新加载并重启：

```bash
sudo systemctl daemon-reload
sudo systemctl restart eams-api
# 验证：应无"占位符"异常且正常监听
sudo systemctl status eams-api
curl http://localhost:5106/api/health
```

### 备选方式

| 方式 | 说明 | 适用场景 |
|---|---|---|
| `Environment=` 直接写在 unit 内 | 简单但密钥进 unit 文件，不建议存敏感值 | 测试/临时 |
| `/etc/environment` + `systemctl import-environment` | 全系统变量，需手动导入到服务 | 少量变量应急 |
| 手动 `export` | 仅当前 shell 有效，`systemctl restart` 后失效 | 临时调试 |

### 验证注入是否生效

启动日志出现 `JWT SecretKey 仍为占位符` / `钉钉 AppKey/AppSecret 仍为占位符` 即表示环境变量未注入成功，
请检查 EnvironmentFile 路径与键名拼写（注意是 `Jwt__SecretKey` 双下划线，不是 `Jwt:SecretKey`）。

