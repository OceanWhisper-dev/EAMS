# 02 配置册 · EAMS.Notifier 通知/告警框架

> 本册是三端全部配置项的唯一权威清单。改动任何配置后参照各节的"生效方式"执行。

## 1. SharedToken（接入口令）—— 最重要的配置

**三端必须填同一个值**，否则客户端/Api 注册被中间件拒绝（拒绝日志：`[Gateway] 注册被拒绝`）。

| 端 | 配置位置 | 键 |
|---|---|---|
| 中间件 | lxc131 `/etc/eams-notifier.env` | `Notifier__SharedToken=<令牌>` |
| Windows 客户端 | 安装目录 `appsettings.json` | `Agent:SharedToken` |
| EAMS.Api | 环境变量或 appsettings | `NotifierClient__SharedToken` |

规则：

- 生成建议：32 位随机串（`openssl rand -hex 16`）；
- **不进代码库**（代码内 "CHANGE_ME" 仅占位）；
- 轮换流程：改中间件 env → `systemctl restart eams-notifier` → 同步改三端 → 重启各端。轮换窗口内客户端会注册失败并指数退避重连，令牌更新后自动恢复，无需人工干预。

## 2. 中间件配置（lxc131）

位置：`/etc/eams-notifier.env`（systemd EnvironmentFile，键用 `__` 映射 `:`）；代码内默认值见 `src/EAMS.Notifier/appsettings.example.json`。

| 键 | 默认 | 归属 | 说明 |
|---|---|---|---|
| `Notifier__ListenPort` | 5116 | 核心 | WebSocket 网关端口 |
| `Notifier__SharedToken` | — | 核心 | 接入口令（见第 1 节） |
| `Notifier__PgConnectionString` | — | 核心 | EAMS PostgreSQL 连接串（notify_* 表所在库） |
| `Notifier__RetentionDays` | 30 | 核心 | acked 事件保留天数（清理任务用，见 05-maintenance.md 4.1） |
| `Pbx__Enabled` | false | 功能一·来电 | 来电适配器开关 |
| `Pbx__TcpPort` | 8989 | 功能一·来电 | 交换机接入端口（沿用旧系统值，交换机侧零改动） |
| `DispatchPoll__Enabled` | false | 功能二·单据告警 | U8 轮询适配器开关 |
| `DispatchPoll__DataSourceName` | erp_u871_currentYear | 功能二·单据告警 | **ERP 数据源名称**（PG `erp_settings_datasource` 表，与 ERP 模块共享同一数据源）。连接串**每次轮询实时读取**：跨年后在 EAMS"系统设置>数据源配置"把 Database= 改为新年度库即自动跟随，无需改此处或重启 |
| `DispatchPoll__AuxiliaryDatabase` | ufdata_008 | 功能二·单据告警 | 消费游标辅助库名（复用 ERP 数据源的服务器/凭据，仅换库名；无年份后缀、跨年稳定） |
| `DispatchPoll__IntervalSeconds` | 30 | 功能二·单据告警 | 轮询间隔（最小 5s） |

**SQL2005 兼容注意**：连接串由 ERP 数据源统一管理（与 EAMS ErpConnectionFactory 同源同行为）；框架在 Windows 用 System.Data.SqlClient、Linux 走 ODBC+FreeTDS（生产 lxc131 需装 FreeTDS，见 03-deployment.md）。若遇到 TLS 1.0 握手失败，参照 05-maintenance.md 2.4。

生效方式：`systemctl daemon-reload`（若改了 unit）→ `systemctl restart eams-notifier` → `journalctl -u eams-notifier -n 20` 确认适配器启动日志。

## 3. Windows 客户端配置（员工机）

位置：安装目录 `appsettings.json`（服务进程读取），代码内样例 `src/EAMS.NotifyAgent.Service/appsettings.json`。
**推荐：托盘直接编辑**——右键托盘图标 → "编辑服务配置"，可修改下表全部键、**测试连接**（真实注册握手，验证地址可达 + 令牌一致，不占用真实会话索引）、保存后**一键重启服务**（UAC 确认），无需手工改文件与停服务（见 04-operation.md §1.3）。

| 键 | 默认 | 说明 |
|---|---|---|
| `Agent:ServerUrl` | `ws://192.168.101.31:5116/notify/` | 中间件地址（跨网段填 IP 或域名） |
| `Agent:SharedToken` | — | 与中间件一致（第 1 节） |
| `Agent:Machine` | COMPUTERNAME | 注册用机器名（与 notify_route_extension.machine_name 对应） |
| `Agent:Extensions` | 空 | 本机绑定分机号，逗号分隔（一机多分机如 `93,94`） |
| `Agent:User` | 空 | 绑定工号（离线按人补推时用） |
| `Agent:PipeName` | `EAMS.NotifyAgent.Tray` | 与托盘进程的管道名，两端一致 |

托盘进程配置：同目录 `agent-tray.json`（文件随托盘发布，亦需随安装分发）：

| 键 | 说明 |
|---|---|
| `pipeName` | 与服务端 `Agent:PipeName` 一致 |
| `eamsBaseUrl` | EAMS Web 基地址（弹窗点击拼接 ClickUrl，如 `http://192.168.101.32/`） |

生效方式（手工改文件时）：改配置后重启服务（`net stop EAMS.NotifyAgent && net start EAMS.NotifyAgent`）；托盘进程无需重开（管道自动重连，托盘不在时服务 10s 内自动拉起）。

## 4. EAMS.Api 配置（Web 出口）

| 键 | 默认 | 说明 |
|---|---|---|
| `NotifierClient:Enabled` | false | 订阅服务开关（中间件未上线时保持 false，避免刷重连日志） |
| `NotifierClient:ServerUrl` | `ws://127.0.0.1:5116/notify/` | 中间件地址（同机部署填 127.0.0.1） |
| `NotifierClient:SharedToken` | — | 与中间件一致（第 1 节） |

生效方式：改 `/etc/eams-api.env`（生产）→ `systemctl restart eams-api`。Api 重启不影响中间件与客户端收发（设计目标之一）。

### 4.1 录音播放配置（EAMS.Api，功能一·来电）

| 键 | 默认 | 说明 |
|---|---|---|
| `Recording:RootPath` | — | 录音根目录。Windows 用 UNC（如 `\\192.168.101.19\pbxrecord`，需 eams-api 服务账号有共享读权限）；Linux 挂载 cifs 后填挂载点 |

播放端点 `GET /api/notify/events/recording/{eventId}`（登录即可）：路径取事件 `payload.recording` 相对路径，扩展名双试（先 `.mp3` 后 `.wav`——报文与磁盘扩展名不一致），带路径防穿越校验，Range 流式返回。

通话结果关联（中间件侧，无配置项）：CDR 话单按 TimeEnd−TimeStart 计算时长（报文 Duration 字段不可靠）；BYE 回填录音路径；同分机 + 30 分钟窗口内最近的 phone.ring 为关联目标；RING 后 15 分钟无结果定时标记为未接（missed）。

## 5. 数据库与路由配置

### 5.1 端口与防火墙约定

| 端口 | 协议 | 方向 | 放行来源 |
|---|---|---|---|
| 8989 | TCP | 交换机 → lxc131 | 仅交换机 IP |
| 5116 | TCP | 办公网段/Api → lxc131 | 办公网段 + lxc131 本机 |
| 旧 8224/UDP | — | 旧系统广播 | **新框架废弃**，随旧系统下线关闭 |

### 5.2 路由配置表（改表即生效，无需重启）

> **可视化入口（P5）**：管理页 `/notify/routes`（菜单"通知路由配置"，权限 notify:route:view/manage）
> 已覆盖下面两张表的日常增删改与启停；SQL 方式保留，适合批量初始化与脚本化部署。

```sql
-- 分机 → 目标（来电）
INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled)
VALUES ('93', 'PC-001', '1001', TRUE);

-- 事件类型 → 接收者（告警等）
INSERT INTO notify_route_event
    (event_type, bill_type, route_target_type, route_target_value, channels, min_priority, enabled)
VALUES
    ('erp.bill.modified-after-print', NULL, 'user', '1001,1002', 'windows', NULL, TRUE);
-- route_target_type: user=工号(经 notify_user_channel 展开渠道) / role=角色(解析角色成员工号)
-- channels: 逗号分隔，空 = 默认 windows；min_priority: 空 = 不限

-- 工号 → 渠道地址
INSERT INTO notify_user_channel (user_code, channel, channel_address, enabled)
VALUES ('1001', 'windows', 'PC-001', TRUE);
-- channel 取值: windows / web / mobile / wechat / email / sms（后四者为 P6+ 预留）
```

### 5.3 数据库脚本清单

| 脚本 | 库 | 执行时机 |
|---|---|---|
| `Migrations/schema/notify_schema.sql` | PostgreSQL eams2026 | 首次部署（幂等可重跑） |
| `Migrations/basedata/notify_data.sql` | PostgreSQL eams2026 | 首次部署（菜单种子，幂等） |
| `dfl_NotifyCursor` 建表 | ufdata_008 | **自动**（DispatchPollAdapter 启动时 IF NOT EXISTS；首次启用前需基线化，见 03-deployment.md §4 第 5 步） |
| `dfl_NotifyBillFingerprint` 建表 | ufdata_008 | **自动**（DispatchPollAdapter 启动时 IF NOT EXISTS；指纹基线随首轮候选单自动建立，无需手工操作） |

### 5.4 常量字典

| 字典 | 值 |
|---|---|
| 事件类型 Type | `phone.ring` / `phone.answered` / `phone.outbound`（功能一）/ `erp.bill.modified-after-print`（功能二） |
| 优先级 Priority | info（来电）/ warn / alert（打印后修改告警） |
| 渠道 channel | windows / web / mobile / wechat / email / sms |
| 送达状态 status | pending / delivered / acked / failed |
| 交换机 Event.attribute | RING（振铃，产出事件）/ BYE（挂断，回填录音）/ Cdr（话单，回填通话结果）；BUSY/IDLE 忽略，TRANSIENT 仅记外呼 |
