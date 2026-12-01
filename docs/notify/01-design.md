# 01 设计册 · EAMS.Notifier 通知/告警框架

> 本册描述框架的现行设计（自包含）。历史讨论与决策过程见 [../01-developer/16-notify-framework-design.md](../01-developer/16-notify-framework-design.md)。

## 1. 设计目标与原则

| 目标 | 实现手段 |
|---|---|
| 通知实时到达，不依赖 Web 登录 | Windows 客户端以服务常驻，WebSocket 长连接 + 离线补推 |
| 事件不丢、可追溯 | 事件先落 PostgreSQL（幂等唯一键），推送状态机 pending→delivered→acked |
| 不影响 ERP 运行 | U8 生产库**只读**，零 DDL/DML；采集轮询 30~60s，消费游标存自有辅助库 |
| 新事件源/新渠道零侵入扩展 | 接入层 `IEventSourceAdapter`、推送层 `INotifySink` 双插件位 |
| 与 EAMS 发布解耦 | 独立进程/端口/systemd/配置文件/发布脚本（同仓库但独立项目标准） |

## 2. 总体架构

```
事件源                                EAMS.Notifier（lxc131, systemd eams-notifier, :5116）
────────────────────────             ────────────────────────────────────────────────────
电话交换机 ─TCP 8989─► PbxTcpAdapter ─┐
 [功能一·来电弹窗] (Features/Phone)   │
 (类HTTP包体+XML报文)                 ├─► EventRouter ─► 事件落库 ─► EventDispatcher
                                      │   (配置表)      notify_event      │
U8 视图只读轮询 ─► DispatchPollAdapter┘                                渠道 Sink 层
 [功能二·单据告警] (Features/BillAlert)    ├─ WebSocketSink ──► NotifyAgent.Service（员工机 Windows 服务）
 dflview_customReport_FHDPrintimes        │                     └─ 命名管道 ─► NotifyAgent.Tray（气泡弹窗）
 (复合游标 dfl_NotifyCursor 存 ufdata_008) └─ EAMS.Api NotifierClientService（同协议订阅）
                                                                                         └─► SignalR /hubs/notify ─► Web 页面内提醒
```

关键流向规则：

1. **先落库后推送**：适配器产出 `NotifyEvent` → 路由解析目标 → `notify_event` + `notify_delivery(pending)` 落库成功 → 才推 WebSocket；推送失败只标 failed，事件不丢。
2. **在线即推、离线补推**：目标机器/用户不在线时事件保持 pending；客户端 register 成功后按 machine/user 维度补推，客户端逐条 ack。
3. **Web 是补充出口**：EAMS.Api 订阅同一事件流广播给已登录页面；送达责任在 Windows 客户端，Web 提醒"锦上添花"。

## 3. 事件模型（Envelope）

所有事件源规范化为同一结构（`EAMS.Notifier.Contracts/NotifyEvent.cs`）：

```csharp
public class NotifyEvent
{
    public long Id;              // PG 分配
    public string Type;          // phone.ring / erp.bill.modified-after-print / ...
    public string Priority;      // info / warn / alert
    public string? RouteKey;     // 分机号 | 工号 | 机器名 | 岗位编码
    public string Title, Body;
    public string? ClickUrl;     // 相对路由，客户端拼 EAMS 基地址
    public string? Payload;      // JSON 扩展（号码/单据号/修改人...）
    public DateTime CreatedAt;
    public string? SourceRef;    // 幂等键，与 Type 联合唯一
}
```

幂等规则：`UNIQUE(type, source_ref)`，重复投递/重放不产生重复弹窗。

## 4. 接入层（事件源适配器）

统一形态：`BackgroundService`，独立异常隔离（单个功能崩溃不影响另一功能与网关）。两个功能的代码分别在 `src/EAMS.Notifier/Features/Phone/` 与 `src/EAMS.Notifier/Features/BillAlert/`，互不引用。

### 4.1 功能一 · 来电弹窗（PbxTcpAdapter）

- **TcpListener :8989**，交换机主动连入，报文 = 类 HTTP 头（`POST /xml`）+ `<?xml ... ?>` 包体（从 `<?xml` 起始至最后一个 `>` 提取）；
- 实测报文形态（2026-10-23 现场实测）：

| 报文 | 含义 | 处理 |
|---|---|---|
| `<Event attribute="RING">` | 振铃：`<ext id="91"/>`（振铃分机 = RouteKey）+ `<visitor from="93"/>`（主叫号码） | 产出 `phone.ring`（priority=info，ClickUrl=`/phone/call?phone=<号码>`） |
| `<Cdr>` | 话单：callid / TimeStart / TimeEnd / Type(IN\|OU) / CPN / CDPN | `CallResultStore` 按同分机 + 30 分钟窗口关联到 `phone.ring`，回填 answered/missed/duration（时长 = TimeEnd−TimeStart，报文 Duration 字段不可靠） |
| `<Event attribute="BYE">` | 挂断：含 `<recording>` 录音相对路径 | 回填录音路径（外呼 callid 不同但幂等回填同一记录，无副作用） |
| `<Event attribute="ANSWER"/"ANSWERED">` | 接通：ext=接通的各分机 | `CallResultStore` 关联同分机未终结 `phone.ring` 置 in-call，产出 `phone.answered`（RouteKey=接听分机 → 分机路由弹屏并自动打开客户页） |
| `<Event attribute="DIVERT">` | 转接/代接：`<divert from="93" to="99" reason="no-answer"/>`（from=原叫分机，to=实际接听分机） | `RecordDivertAsync`：以 to 身份生成振铃事件（继承 from 原始主叫）+ 标记 from/同振事件，见下 |
| `BUSY` / `IDLE` | 忙 / 空闲 | 忽略 |
| `TRANSIENT`（outer from=本机分机） | 外呼 | 仅产出 `phone.outbound` 列表记录，托盘不弹 |

- 未接判定：RING 后 15 分钟无 CDR 结果，定时扫描标记 missed；
- 录音播放：EAMS 侧 `GET /api/notify/events/recording/{eventId}`（JWT blob、扩展名双试 `.mp3`→`.wav`、Range 流式，见 [02-configuration.md](02-configuration.md) 4.1）；
- **转接/代接路由**（2026-11-19 实测：转接目标工位须收到来电弹屏；交换机转接上报不一致——RING 有时带原始主叫 visitor、有时仅双分机，DIVERT 报文时发时不发），双重兜底：
  - **DIVERT 处理**：from 未终结振铃标 `transferred`（防未接误标）、同窗口同振事件标终结（防 ANSWER 误投主叫工位）、以 to 身份生成振铃事件（继承 from 原始主叫号码 + transferred 标记）；
  - **通话中去重**：生成振铃事件前，该分机 30 分钟内存在未终结 in-call 振铃（通话中/转接中）→ 跳过（转接重振噪声）；
  - **对端通话继承**：内线同振且对端分机通话中 → 继承对端原始主叫号码并标记 transferred（不依赖 DIVERT 报文的兜底）；
  - 转接振铃（transferred=true）接通时豁免"内线同振不弹客户页"限制，Title 带"（分机 X 转接）"提示；
  - 转接目标分机须在 `notify_route_extension` 配置路由，否则事件无投递目标（日志提示）。

### 4.2 功能二 · 单据告警（DispatchPollAdapter）

- 间隔 30~60s **只读轮询** U8 侧维护的视图 `dflview_customReport_FHDPrintimes`（行级：同一 DLID 可多行；`保存时间 = ISNULL(dModifySystime, dcreatesystime)`），**候选** = 保存时间 ≥ 打印时间 且 非退货单（候选口径与 U8 既有触发器一致）；
- **键字段指纹比对**（剔除非数据操作）：候选上再算指纹 = MD5(明细键字段 存货/数量/价税单价 + 表头 客户代码/备注/收货地址 的确定性序列化，明细指向 `DispatchLists` 复数表)；快照存 `ufdata_008.dfl_NotifyBillFingerprint`（指纹 + 序列化串）。**三分支判定：无快照/快照缺失 = 首次见单建基线不告警；指纹一致 = 数据未变（审核/弃审等状态操作只刷新 dModifySystime）跳过；指纹不一致 = 字段级 diff（BillModDiff）→ 告警（正文/简述含变更明细）→ 修改记录写 PG `notify_bill_modlog` → 快照刷新为当前状态**。**快照每次记录后刷新**：该单后续每一次数据修改都被追踪，修改记录按单据聚合（前端列表"打开"弹窗展示全部记录）；
- **连接**：`DispatchPoll__DataSourceName` 数据源（PG `erp_settings_datasource` 表，与 ERP 模块共享），连接串**每次轮询实时读取**——跨年后在 EAMS"系统设置>数据源配置"把 Database= 改为新年度库即自动跟随，中间件不缓存、不写死；
- **游标**：`ufdata_008.dfl_NotifyCursor` 采用**保存时间主游标 + DLID 同秒兜底**的复合游标（年度库内 DLID 非时间单调，不能单独作增量游标）；**首次启用前必须基线化**（否则全库历史单据会告警风暴）；
- **先落库后推进**：事件落 PG 成功后游标才推进——PG 不可用时游标不动，下轮重试；
- 幂等：SourceRef = `dlid|保存时间`；priority=alert；
- **U8 生产年度库零新增对象**；U8 既有两个触发器保持原样、本链路不依赖；
- 已知边界：同秒批量修改超过 TOP 50 时尾部单据可能丢失（概率极低，见 [05-maintenance.md](05-maintenance.md) 第 6 节）。

## 5. 路由层（配置表驱动）

```
phone.* 系列（功能一·来电）:  notify_route_extension（分机→machine/user）
其他事件类型（功能二·单据告警等）:
                             notify_route_event（事件类型[+单据类型]→工号/角色，channels 列决定渠道）
                             → notify_user_channel（工号→各渠道投递地址）
```

- 匹配顺序：精确（event_type+bill_type）→ 通配（bill_type 为空）；无匹配落日志"未路由"；
- `min_priority` 过滤：如仅 alert 才发短信（P6+ 生效）；
- **换人/换单据类型/加渠道 = 改配置表**，代码与触发器不动。

## 6. 推送层与协议

### 6.1 WebSocket 网关（WebSocketSink）

- HttpListener `ws://*:5116/notify/`；连接后首帧必须 `register`（SharedToken 校验，失败回 `rejected` 断开）；
- 会话索引：machine / user / extensions（一机多分机）三维可寻址；
- 心跳 30s（ping/pong），30s 清理轮剔除死连接。

### 6.2 帧协议（三端契约 `WsMessage`）

```jsonc
C→S  { "op":"register", "token":"...", "machine":"PC-001", "extensions":["93"], "user":"1001" }
S→C  { "op":"registered", "pending":3 }
S→C  { "op":"event", "id":123, "event": { ...NotifyEvent... } }   // id = notify_delivery.id
C→S  { "op":"ack", "id":123 }
C↔S  { "op":"ping" } / { "op":"pong" }
```

- 送达状态机：pending →（推送到客户端）delivered →（客户端弹窗后 ack）acked；失败 failed（记 fail_reason/retry_count）。
- **ack 语义**：Windows 客户端把事件经命名管道成功交给托盘进程即 ack；EAMS.Api 收到即 ack（广播为即发即忘）。

### 6.3 渠道 Sink（INotifySink 扩展位）

| 渠道 | Sink | 状态 |
|---|---|---|
| Windows 客户端 | WebSocketSink | ✅ 现行 |
| EAMS Web（SignalR） | 经 Api 订阅转发 | ✅ 现行 |
| 移动端推送 | MobilePushSink → 自建 **ntfy**（HTTP POST 即发布，App/长连接/离线全由 ntfy 承担） | 预留 |
| 企业微信 / 邮件 / 短信 | WeChatSink / EmailSink / SmsSink | 预留 |

新渠道 = 一个 Sink 实现 + `notify_user_channel` 加渠道行，路由配置 `channels` 列即生效。

## 7. 数据模型

### 7.1 PostgreSQL（EAMS 库，6 表）

| 表 | 职责 | 关键约束 |
|---|---|---|
| notify_event | 事件正文（唯一正文来源） | UNIQUE(type, source_ref) |
| notify_delivery | 事件×目标×渠道 的送达流水 | UNIQUE(event_id, target_type, target_value, channel)；pending 部分索引 |
| notify_route_extension | 分机 → machine/user | PK extension |
| notify_route_event | 事件类型(+单据类型) → 接收者+渠道 | UNIQUE(event_type,bill_type,target_type,target_value) |
| notify_user_channel | 工号 → 渠道投递地址 | UNIQUE(user_code, channel) |
| notify_bill_modlog | 功能二单据修改记录（字段级 diff：表头三字段 + 明细逐存货比对；随 notify_event 级联删除，30 天清理天然生效） | uq(event_id, scope, key, label, old, new) 幂等去重 |

DDL：`src/EAMS2026.Infrastructure/Migrations/schema/notify_schema.sql`（幂等可重跑）。

### 7.2 SQL Server（ufdata_008 辅助库，2 表）

| 表 | 职责 |
|---|---|
| dfl_NotifyCursor | 每事件类型一条复合消费游标（保存时间主游标 last_modifysystime + DLID 同秒兜底 last_dlid），由适配器启动时自动创建；**首次启用前必须基线化** |
| dfl_NotifyBillFingerprint | 功能二键字段指纹快照（dlid → MD5，CHAR(32)），支撑三分支判定剔除审核/弃审等非数据操作；适配器启动时自动创建，体量与单据数同阶，暂不挂清理 |

U8 生产年度库 **无任何新增对象**；U8 既有两个触发器（dflTri_PrintPolicyVCH_VouchPrintCount_Update / dflTri_Dispatchlist_ModifyAlarm_Update）保持原样、新链路不依赖。

## 8. 安全设计

- **SharedToken**：三端一致的接入口令，防内网伪装接入/事件截收（详见 [02-configuration.md](02-configuration.md)）；
- **最小权限**：U8 侧连接串统一由 PG `erp_settings_datasource` 表管理（与 ERP 模块共享同一数据源，中间件实时读取、不落代码库）；辅助库仅需 dfl_NotifyCursor / dfl_NotifyBillFingerprint 读写；
- **凭据不落库**：连接串/令牌一律 env / appsettings，不进代码库（旧系统明文 sa 密码问题不重演）；
- **U8 只读**：框架对生产年度库零写入，安全审计面 = 一个只读账号。

## 9. 扩展指引

- **新增事件源（新特征功能）**：在 `src/EAMS.Notifier/Features/<功能名>/` 下实现一个 `IEventSourceAdapter`（BackgroundService）+ Contracts 中新增该功能的事件类型常量类 + Program.cs 按功能分组注册 + 新增路由配置行；接入层之外的代码零改动。
- **新增渠道**：实现 Sink + 挂到 EventDispatcher 渠道分发处 + `notify_user_channel` 支持的 channel 枚举值。
- **未来拆独立仓库**：Contracts 已是独立项目，转 NuGet 包即可；表归属、配置、部署均已是独立单元（详见 [05-maintenance.md](05-maintenance.md) 第 6 节）。
