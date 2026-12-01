# 03 部署册 · EAMS.Notifier 通知/告警框架

> 三个部署单元：中间件（lxc131）、Windows 客户端（员工机）、EAMS 侧（随 eams-api 发布）。
> 首次上线按第 4 节清单逐项执行；日常升级见第 5 节。

## 1. 中间件部署（lxc131）

### 1.1 前置一次性准备（root）

```bash
# 1) 目录与配置（凭据不进代码库）
mkdir -p /var/www/eams/notifier /var/backups/eams
cat > /etc/eams-notifier.env <<'EOF'
Notifier__ListenPort=5116
Notifier__SharedToken=<32位随机串>
Notifier__PgConnectionString=Host=192.168.101.37;Port=5432;Database=eams2026;Username=eams_user;Password=<...>
Pbx__Enabled=true
Pbx__TcpPort=8989
DispatchPoll__Enabled=true
DispatchPoll__DataSourceName=erp_u871_currentYear
DispatchPoll__AuxiliaryDatabase=ufdata_008
DispatchPoll__IntervalSeconds=30
EOF
chmod 600 /etc/eams-notifier.env

# 3) FreeTDS（Linux ODBC 路径，连接 SQL Server 2005；U8 连接串由 ERP 数据源
#    erp_settings_datasource 表实时读取，env 中不再存放 U8 连接串/凭据）
#    eams-api 已在本机部署时 FreeTDS 通常已就位，用下面命令确认：
odbcinst -q -d | grep -i freetds || (apt-get update && apt-get install -y freetds-dev unixodbc-dev)

# 2) systemd 单元（仓库内文件：scripts/eams-notifier.service，全文如下）
cp eams-notifier.service /etc/systemd/system/ && systemctl daemon-reload && systemctl enable eams-notifier
```

`eams-notifier.service` 完整内容（脱离仓库时可直接照抄创建）：

```ini
[Unit]
Description=EAMS Notifier (通知/告警中间件: 来电TCP + U8轮询 + WebSocket推送)
Wants=network-online.target
After=network-online.target

[Service]
Type=exec
WorkingDirectory=/var/www/eams/notifier
ExecStart=/usr/bin/dotnet /var/www/eams/notifier/EAMS.Notifier.dll
EnvironmentFile=/etc/eams-notifier.env
Restart=always
RestartSec=5
KillSignal=SIGINT
SyslogIdentifier=eams-notifier
User=www-data

[Install]
WantedBy=multi-user.target
```

```bash
# 3) 防火墙（按 02-configuration.md 5.1）
#    放行 TCP 8989（仅交换机 IP）+ TCP 5116（办公网段）
```

### 1.2 发布与更新（开发机执行）

```powershell
.\scripts\deploy-lxc131-notifier.ps1 [-AcceptHostKeys] [-SkipVerify]
```

脚本流程：dotnet publish（Release）→ plink/pscp 上传（PuTTY 工具自动下载）→ 远端 tar 备份 → 停服/传文件/启服 → journalctl 尾部验证。

### 1.3 验证

```bash
systemctl is-active eams-notifier
journalctl -u eams-notifier -n 30 --no-pager
# 期望日志：
#   [Gateway] WebSocket 网关已启动 ws://*:5116/notify/
#   [Pbx] 来电 TCP 适配器已启动，监听 :8989（HTTP 感知读取）     （Pbx__Enabled=true 时）
#   [DispatchPoll] 告警轮询已启动，间隔 30s（数据源 erp_u871_currentYear） （DispatchPoll__Enabled=true 时）
ss -ltnp | grep -E '5116|8989'
```

### 1.4 常见启动故障

**启动即退出，journalctl 报 `28P01 用户 "eams_user" Password 认证失败`**

- 根因：`/etc/eams-notifier.env` 中 `Notifier__PgConnectionString` 的 `Password=` 与 PG 实际 `eams_user` 密码不一致（28P01 = TCP 已连通、用户存在，仅密码错）。
- 修复：更正 env 后重启 —— `nano /etc/eams-notifier.env`（或 sed 整行替换）→ `systemctl restart eams-notifier` → `journalctl -u eams-notifier -n 30 --no-pager` 复验。
- 注意：中间件读取 PG 是为了取 `erp_settings_datasource` 里的 U8 连接串（`DispatchPoll__DataSourceName`），所以 PG 密码错会卡住单据告警轮询并使服务退出；来电 TCP（Pbx）与 PG 无关但同进程共生命周期。

**行为说明**：当前 `DispatchPollAdapter` 启动期 PG 不可用会以未处理异常退出服务（systemd 显示 inactive/dead）；PG 恢复后需再次 `systemctl restart`。自动重试加固待办。

**交换机报文收不到（8989 无任何包）**

- 排查顺序：`ufw status`（放行 8989）→ 交换机所在网段 `Test-NetConnection 192.168.101.31 -Port 8989`（验证网络层）→ 旧服务器是否还在收（判断交换机是否真切换）。
- 实测（2026-11-21）：ufw 放行、网络可达后交换机仍无包，**改上报目标后需重启交换机（话务服务）才生效**——配置界面修改但未重启时静默不切换。
- 网络层基线：WS 端口 5116 外部可达（客户端注册成功）即可证明 LXC 容器/PVE 层入站路由正常，与 8989 收不到包无涉。

**多交换机/跨网段接入（如 102.x 经 PPTP VPN）**

- 现象：新交换机 Ping 101.31 通，但 `Test-NetConnection -Port 8989` 为 False——**Ping(ICMP) 通而 TCP 拒 = ufw 网段规则未覆盖**（默认只放行了 `192.168.101.0/24`）。
- 修复（2026-11-23 实测）：为交换机所在网段追加放行规则后立即恢复：
  ```bash
  ufw allow from 192.168.102.0/24 to any port 8989 proto tcp comment 'eams-notifier Pbx (102 VPN)'
  # 若该网段还有员工机使用托盘/浏览器访问 EAMS，5116 同理追加
  ```
- 中间件无需重启：8989 监听 `0.0.0.0`，任何网段的交换机只要网络可达即可接入。
- 注意：VPN 链路断开重连会中断交换机的长连接 TCP（交换机一般自动重连）；偶发不弹先查 VPN 隧道状态。

**内部来电号码（只弹气泡、不弹客户信息页）**

- 场景：本地分机互打、本单位同事来电——无客户信息可弹，仅保留气泡提示。
- 配置：路由管理页 `/notify/routes`「内部来电号码」tab 维护（号码 + 描述 + 启停，需 `notify:route:manage` 权限），表 `notify_internal_call_rule`。
- 生效机制：中间件缓存 60s TTL 自动重读，管理页改库后**最迟 1 分钟生效，无需重启**。
- 行为：命中号码的来电 Title/Body 显示"内部来电:号码（描述）"、点击气泡不打开任何页面；外部客户来电行为不变（点击直达来电信息页）。
- 排障：管理页加规则后不生效 → 确认 `enabled=true` + 等满 60s；托盘收到内部来电仍跳转 → 托盘版本过旧（需含"ClickUrl 空时点击忽略"的版本）。

## 2. Windows 客户端部署（员工机）

### 2.1 构建产物

```powershell
.\scripts\publish-notify-agent.ps1
```

自动读取版本号（NotifyAgent.Service.csproj `<Version>`，缺失时回退 Api.csproj）输出到
`publish\notify-agent\v{版本}_{时间戳}\`，包含 `service\`、`tray\` 产物 + 两个安装器脚本 + README.txt，
整个目录打包拷到员工机即可安装（见 2.2）。

（等价手工命令：`dotnet publish src\EAMS.NotifyAgent.Service -c Release -o publish\notify-agent\service`，Tray 同理。）

### 2.2 安装（两个方案）

方案一：**GUI 安装向导**（推荐非命令行用户）——`scripts\install-notify-agent-gui.ps1`，与脚本、`service\`、`tray\` 同文件夹，管理员执行；窗体内逐项填参数（每个输入框下方有说明），点"安装/升级"或"卸载"，执行日志在窗口下方实时显示。

**运行方式**：`powershell.exe`（5.1）与 `pwsh`（7）均兼容——脚本统一用 `::new()` 构造语法（勿用 `New-Object Type(args)` 内联构造：命令解析模式下运算符参数会把变量解析成数组，曾导致 PS5.1 下 `op_Subtraction` 报错，2026-11-23 修复）。

方案二：**命令行脚本**——`scripts\install-notify-agent.ps1`，与 GUI 同文件夹，参数化执行：

```powershell
# 安装/升级（升级重复执行即可，自动停旧覆盖重启）
.\install-notify-agent.ps1 -SharedToken "<生产令牌>" -Extensions "91,93" -User "028" `
    -ServerUrl "ws://192.168.101.31:5116/notify/" -EamsBaseUrl "http://192.168.101.32/"

# 卸载（停止并删除服务、清除自启；安装目录保留）
.\install-notify-agent.ps1 -Uninstall
```

两方案实际安装逻辑相同（GUI 复用命令行脚本）：停旧 → 拷贝产物到 `C:\Program Files\EAMS\NotifyAgent\{service,tray}` → 生成两份配置（`Agent:ServerUrl/SharedToken/Machine/Extensions/User` 与 `pipeName/eamsBaseUrl`）→ 注册并启动服务 → 托盘自启并拉起。打包时四个文件（两脚本 + `service\` + `tray\`）放同一文件夹。

**运行时预检**：GUI 向导打开时自动检测员工机 .NET 8 Desktop Runtime（`dotnet --list-runtimes` 是否有 `Microsoft.WindowsDesktop.App 8.x`）：已装显示绿色可直接安装；未装显示红色，点"安装/升级"会弹窗引导打开官方下载页（https://dotnet.microsoft.com/en-us/download/dotnet/8.0），安装运行时后重试。命令行脚本无预检，直接安装。

**打包模式**：`publish-notify-agent.ps1` 默认框架依赖（包小，配合 GUI 预检）；加 `-SelfContained` 开关则发布自包含版（运行时打进包内，员工机免装，`service\` ≈74MB、`tray\` ≈161MB）。

### 2.2.1 手工安装（可脚本化等价步骤）

```powershell
# 1) 拷贝两个目录到 C:\Program Files\EAMS\NotifyAgent\{service,tray}
# 2) 改 service\appsettings.json：ServerUrl / SharedToken / Extensions（本机分机）/ User
#    改 tray\agent-tray.json：pipeName（默认不改）/ eamsBaseUrl
# 3) 注册 Windows 服务
sc.exe create "EAMS.NotifyAgent" binPath= "C:\Program Files\EAMS\NotifyAgent\service\EAMS.NotifyAgent.Service.exe" start= auto
sc.exe description "EAMS.NotifyAgent" "EAMS 通知/告警接收服务"
sc.exe start "EAMS.NotifyAgent"
# 4) 托盘自启动（HKCU Run，登录时兜底；会话内由服务 TrayGuard 监视，退出自动拉起）
reg add HKCU\Software\Microsoft\Windows\CurrentVersion\Run /v EAMS.NotifyAgent.Tray /t REG_SZ /d "C:\Program Files\EAMS\NotifyAgent\tray\EAMS.NotifyAgent.Tray.exe" /f
# 5) 启动托盘（当次会话；可省略——服务 10s 内自动拉起）
Start-Process "C:\Program Files\EAMS\NotifyAgent\tray\EAMS.NotifyAgent.Tray.exe"
```

### 2.3 验证

| 检查点 | 方法 |
|---|---|
| 服务连接成功 | 服务事件日志 `[Agent] 已连接中间件` + 中间件日志 `[Gateway] 客户端注册 machine=...` |
| 管道就绪 | 托盘图标出现在系统托盘；服务事件日志 `[Agent] 托盘已连接（管道就绪）` |
| 托盘自动拉起 | 任务管理器结束托盘进程 → 10s 内托盘重现；事件日志 `[TrayGuard] 托盘进程未检测到，已在用户会话自动拉起` |
| 弹窗链路 | 中间件侧查该分机 pending 事件补推；或等真实来电/告警 |

服务日志位置：事件查看器 → Windows 日志 → **应用程序**，筛选来源 **EAMS.NotifyAgent**（Warning 及以上；关键事件：已连接中间件 / 连接中断 / 托盘已连接 / 托盘自动拉起）。
| 点击直达 | 弹窗点击 → 浏览器打开 EAMS（未登录则先登录，登录后到 /phone/call） |

### 2.4 卸载

```powershell
sc.exe stop "EAMS.NotifyAgent"; sc.exe delete "EAMS.NotifyAgent"
reg delete HKCU\Software\Microsoft\Windows\CurrentVersion\Run /v EAMS.NotifyAgent.Tray /f
```

## 3. EAMS 侧（随 eams-api 正常发布，无独立部署）

EAMS 侧四个文件（NotifyHub / NotifierClientService / NotifyController / PhoneCallController）随 EAMS2026.Api 标准发布流程走，**无需额外部署**，仅确认配置：

- `NotifierClient__Enabled=true`（中间件上线后）+ `ServerUrl`（同机 `ws://127.0.0.1:5116/notify/`）+ `SharedToken`；
- 数据库脚本已执行（notify_schema.sql / notify_data.sql）；
- 前端构建包含 `views/phone/CallInfo.vue`（componentMap 已注册）。

## 4. 首次上线清单（按序执行）

| # | 归属 | 事项 | 校验 |
|---|---|---|---|
| 1 | 核心 | PG 执行 `notify_schema.sql` + `basedata/notify_data.sql` | psql 重跑无报错；`\dt notify_*` 见 5 表 |
| 2 | 核心 + 功能一 | lxc131 防火墙：8989（交换机 IP，功能一）/ 5116（办公网段，核心） | 交换机侧 telnet 8989 通；办公机 Test-NetConnection 5116 通 |
| 3 | 核心 | 生成 SharedToken，写入三端配置（02-configuration.md 第 1 节） | — |
| 4 | 功能二 | ERP 数据源就绪：`erp_settings_datasource` 中存在 `erp_u871_currentYear`（与 ERP 模块共享，连接串 Database= 指向当前年度库） | 中间件启动后轮询日志无 "ERP 数据源未在 erp_settings_datasource 表中配置" |
| 5 | 功能二 | 游标基线化（防历史存量告警风暴）：辅助库执行 `UPDATE dbo.dfl_NotifyCursor SET last_modifysystime=GETDATE() WHERE event_type='erp.bill.modified-after-print'`；指纹基线无需手工操作（首轮候选单首次见单自动建基线，不告警） | `SELECT last_modifysystime FROM dbo.dfl_NotifyCursor` 非空 |
| 6 | 核心 | 发布中间件（1.1 → 1.3） | 三个启动日志齐 |
| 7 | 功能一 | 交换机报文目标改指 `lxc131:8989`（原旧 Windows 服务停用或改转发） | 中间件日志出现 `[Pbx] 来电事件 Extid=...` |
| 8 | 核心 | EAMS.Api 配置 NotifierClient 并重启 | 日志 `[NotifierClient] 已订阅中间件` |
| 9 | 核心 | 装机 1~2 台试点客户端（2.2） | 注册/补推/弹窗/点击全链路 |
| 10 | 功能一 + 功能二 | 路由表灌入分机映射（Phone2Mac 迁移）+ 告警接收人（`notify_user_channel` 同步配置接收人工号） | 查表 `notify_route_extension/notify_route_event/notify_user_channel` |
| 11 | — | 观察一个工作日 → 全员铺开 | 见 05-maintenance.md 第 1 节日常检查 |

回退：交换机报文目标切回旧 Windows 服务即恢复旧链路（新旧可并存过渡）；中间件异常停服不影响 ERP 与 EAMS 其他功能。

## 5. 日常升级

| 对象 | 步骤 | 中断影响 |
|---|---|---|
| 中间件 | deploy-lxc131-notifier.ps1（自动备份+重启，秒级） | 重启瞬间客户端断线，自动重连；离线事件补推，**无丢失** |
| Windows 客户端 | 停服务→覆盖文件→启服务（托盘需用户重开） | 仅该机收不到通知，事件留 pending 待补推 |
| EAMS 侧 | 随 eams-api 常规发布 | 不影响中间件与客户端 |
| 配置变更 | 见 02-configuration.md 各节"生效方式" | 按键而定 |

> 客户端升级提示：托盘进程由用户会话持有，覆盖前需结束进程（任务管理器 EAMS.NotifyAgent.Tray.exe）。
