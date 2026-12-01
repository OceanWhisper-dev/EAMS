# 16 统一通知/告警框架设计（EAMS.Notifier）

> 状态：设计评审稿（2026-10-19）
> 已确认决策：Windows 客户端 = 服务 + 托盘双进程；告警路由 = 配置表映射；中间件 = 独立服务部署于 LXC（与 eams-api 同机 lxc131）。

> **现行说明（2026-10-27）**：本文记录设计过程与决策。现行机制已演进：U8 告警数据源改为 U8 侧视图 `dflview_customReport_FHDPrintimes`（非 DispatchList ⋈ PrintPolicy_VCH 直连）；游标改为保存时间主 + DLID 同秒兜底的复合游标（首次启用前需基线化）；U8 连接串改为 `erp_settings_datasource` 数据源表实时读取（与 ERP 模块共享）；中间件代码按 Core（共享框架）+ Features/Phone（功能一·来电弹窗）+ Features/BillAlert（功能二·单据告警）拆分。现行事实以 [docs/notify/](../notify/README.md) 文档集为准。

## 1. 背景与目标

现有两个独立实现的通知功能，各自为政、不完善：

| 功能 | 事件源 | 路由键 | 动作 | 现状问题 |
|---|---|---|---|---|
| 来电弹屏 | 交换机 **TCP 报文**（类 HTTP 包体 + OMEvent XML，端口 8989）→ 服务端经 **UDP 8224 广播/单播**转发客户端 | 振铃分机号 → 电脑（Phone2Mac 表） | 弹窗 → 打开客户+销售信息（页面待重新开发） | 独立小工具，无统一通道 |
| 打印后修改告警 | U8 触发器 `dflTri_Dispatchlist_ModifyAlarm_Update` 置 `cgatheringplan` 标记 → WinForms 客户端**每分钟轮询** | 单据制单人/固定人员 | 置顶窗口列表展示 | 独立实现，轮询滞后，无推送 |

核心痛点：EAMS Web 页面接收通知时，**未登录 Web 的客户端收不到、有滞后**。

目标：建立统一框架 **事件收集 → 规范化 → 路由 → 推送**，Windows 端以服务常驻接收，弹窗实时；EAMS Web 复用同一事件流；新事件源以适配器插件方式接入。

## 2. 总体架构

```
事件源                              EAMS.Notifier（lxc131, systemd 独立服务）         客户端
─────────                          ────────────────────────────────────────       ─────────────
电话交换机 TCP ──► PbxTcpAdapter ─┐
 (OMEvent XML,端口8989)          ├─► EventNormalizer ─► Router ─► PushGateway ─┬─► Windows 客户端
                                 │   (统一Envelope)   (配置表)  │  (WebSocket)   │   (服务+托盘)
U8 生产库(只读轮询,零改动) ───────┘                             │            └─► EAMS Web (SignalR)
 DispatchList⋈PrintPolicy_VCH                                  │                     └─ 客户端动作:
 WHERE dModifySystime>=lastPrintTime                           ▼                  弹窗 / 打开EAMS页面
 (DispatchPollAdapter, 消费游标                          暂存 + 已读回执
  存 ufdata_008 辅助库)                                  (PostgreSQL, 离线补推)
```

部署要点：

- 中间件为**独立进程** `EAMS.Notifier`，部署在 lxc131（与 eams-api 同机不同进程，systemd 单元 `eams-notifier`），EAMS 发布/重启不影响来电与告警接收。
- 交换机 TCP 报文发往 lxc131 的监听端口（沿用现有 8989，需网络可达交换机，防火墙放行 TCP）。
- 中间件访问两个库：**SQL Server（U8）** —— 生产年度库**只读轮询、零改动**（不加触发器、不写字段，现有两个触发器原样保留）；**PostgreSQL**（EAMS 库：路由配置、事件暂存、回执）+ **ufdata_008 辅助库**（消费游标表，EAMS 自有）。
- 客户端到中间件为 **WebSocket 长连接**（客户端主动外连，中间件无需知道各电脑 IP，跨网段/防火墙友好）。
- EAMS.Api 从中间件订阅事件（内部 WebSocket 客户端），再经其现有 SignalR 广播给已登录 Web 页面——**同一事件流，两个出口**。

## 3. 统一事件模型（Envelope）

所有事件源规范化为同一结构，后续路由/暂存/推送只认这一个模型：

```csharp
public class NotifyEvent
{
    public long Id { get; set; }              // 暂存后由 PG 分配
    public string Type { get; set; }          // 事件类型: "phone.ring" / "erp.bill.modified-after-print" / ...
    public string Priority { get; set; }      // info / warn / alert（决定弹窗样式与声音）
    public string RouteKey { get; set; }      // 路由键: 分机号 | 工号 | 机器名 | 岗位编码
    public string Title { get; set; }         // 弹窗标题
    public string Body { get; set; }          // 弹窗正文
    public string? ClickUrl { get; set; }     // 点击打开的 EAMS 页面（相对路由，客户端拼 base 地址）
    public string? Payload { get; set; }      // JSON 扩展（来电号码、单据号、修改人等，供页面取数）
    public DateTime CreatedAt { get; set; }
    public string? SourceRef { get; set; }    // 源端引用（如队列表行号），用于消费标记与幂等去重
}
```

幂等规则：`Type + SourceRef` 唯一，重推/轮询重复读不产生重复弹窗。

## 4. 中间件组件设计

解决方案内新增项目 `src/EAMS.Notifier`（.NET 8 Worker Service，可跨平台，Linux 上以 systemd 运行）。

### 4.1 接入层（适配器）

统一接口 `IEventSourceAdapter`（后台常驻、独立异常隔离，单个适配器崩溃不影响其他）：

| 适配器 | 实现 | 说明 |
|---|---|---|
| `PbxTcpAdapter` | TcpListener 监听 8989，接收交换机类 HTTP 包体 + `OMEvent` XML（Callid/Attribute=RING\|TRANSIENT/Caller=visitor呼入\|outer呼出/From/To/Extid 分机），解析后 → `phone.ring` 事件，RouteKey=分机号，Payload 含主叫/被叫号码与呼入呼出方向 | 解析逻辑整体移植自现有 `OMListenServer.xmlProcess`（已验证）；报文原文落 PG 便于排错；沿用 8989 端口可保持交换机侧零改动 |
| `DispatchPollAdapter` | 定时（30~60s）**只读轮询** U8 生产年度库：`DispatchList LEFT JOIN PrintPolicy_VCH ON vchid=cDLCode WHERE dModifySystime >= lastPrintTime AND bReturnFlag=0`（打印后修改即命中），消费游标（已处理 dlid+ModifySystime）存 ufdata_008 辅助库自表，命中行 → `erp.bill.modified-after-print` 事件（priority=alert） | **U8 生产库零改动**：不加触发器、不写任何字段；现有触发器（dflTri_PrintPolicyVCH_VouchPrintCount_Update / dflTri_Dispatchlist_ModifyAlarm_Update）原样保留不动，其写的 cgatheringplan/cDefine5 对新链路无影响，可择机退役。幂等靠 SourceRef=dlid+dmodifysystime |

后续新事件源（如库存告警、审批提醒）只需新增一个适配器，不改动路由与推送层。

### 4.2 路由层（配置表驱动）

路由配置存 PostgreSQL EAMS 库（管理界面后续可挂在 EAMS 系统设置下）：

**notify_route_extension**（分机 → 目标）

| 列 | 说明 |
|---|---|
| extension | 分机号（唯一） |
| machine_name | 目标电脑名（客户端注册键之一） |
| target_user | 绑定工号（可选，按人路由时用） |
| enabled | 启用标志 |

**notify_route_event**（事件类型 → 接收者）

| 列 | 说明 |
|---|---|
| event_type | 事件类型，如 `erp.bill.modified-after-print` |
| bill_type | 单据类型（可空=全部），如销售发货单/采购入库单 |
| route_target_type | user / role（岗位） |
| route_target_value | 工号 或 角色编码（多个逗号分隔） |
| channels | 投递渠道，逗号分隔（如 `windows,wechat,email`；空=默认 windows） |
| min_priority | 触发该渠道的最低优先级（如仅 alert 才发短信），可空 |
| enabled | 启用标志 |

匹配顺序：精确（event_type+bill_type）→ 通配（仅 event_type）→ 无匹配则落"未路由"便于排查。触发器只写"单据类型+单据号+修改人+最后打印时间"，**接收人判定全部在配置表完成**——新增单据类型或换人只改配置，不动触发器。

### 4.3 暂存、渠道分发与推送层

- **暂存**：事件路由出目标集合后写入 PostgreSQL `notify_event` + 每目标×每渠道一行 `notify_delivery`（状态 pending/delivered/acked/failed）。
- **渠道 Sink 层（多渠道分发，可扩展）**：推送统一抽象为 `INotifySink` 接口，一个渠道一个 Sink 实现，路由配置决定每个目标走哪些渠道。已规划渠道：

| 渠道 | Sink | 定位 | 阶段 |
|---|---|---|---|
| Windows 客户端 | `WebSocketSink` | 一线渠道：实时弹窗、离线补推、点击直达页面 | P1 实现 |
| EAMS Web（SignalR） | 经 EAMS.Api 订阅转发 | 页面内提醒，补充出口 | P4 |
| 手机 App / 移动端推送 | `MobilePushSink`（**混合方案：对接自建 ntfy**，见第 13 节） | 外勤/离机场景 | 预留接口，暂不实现 |
| 微信（企业微信/公众号模板消息） | `WeChatSink`（预留：企业微信应用消息优先） | 移动触达，复用企微组织架构映射 | 预留接口，暂不实现 |
| 邮件 | `EmailSink`（预留：SMTP） | 低时效、留痕类通知 | 预留接口，暂不实现 |
| 短信 | `SmsSink`（预留） | 关键告警兜底，需短信网关 | 预留接口，暂不实现 |

  Sink 设计约束：接口统一为 `Task<SendResult> SendAsync(NotifyEvent target, NotifyTarget recipient)`，各 Sink 自带重试与频控；新渠道只加 Sink + 配置，不改路由与事件模型。**P1 只实现 WebSocketSink，其余预留接口位**，避免首期范围膨胀。
- **推送网关（WebSocketSink）**：WebSocket 服务（端口约定 5116，与 API 5106 区分），客户端连接后发送 `register` 帧（machine_name + token）完成绑定；事件即推。
- **离线补推**：客户端上线 register 时，网关查询其 machine_name/user 名下 pending 事件补推，客户端逐条 `ack` 后置 delivered/acked。**这是解决"未登录 Web 收不到"的关键**——推送不依赖 Web 登录态，只依赖客户端服务在线。
- **EAMS Web 出口**：EAMS.Api 内置一个 NotifierClient（WebSocket 客户端）订阅全部事件，收到后按用户映射经 SignalR 广播；Web 端只做"锦上添花"的页面内提醒，不承担送达责任。

### 4.4 用户标识与渠道地址映射

多渠道要求路由层输出"人"，再由**人员联系方式映射**决定各渠道投递地址（后续渠道共用，不随路由表膨胀）：

**notify_user_channel**（用户 → 各渠道地址）

| 列 | 说明 |
|---|---|
| user_code | 工号（唯一+渠道联合唯一） |
| channel | windows / web / mobile / wechat / email / sms |
| channel_address | 机器名（windows）/ 用户标识（web）/ 设备Token（mobile）/ 企微userid（wechat）/ 邮箱（email）/ 手机号（sms） |
| enabled | 启用标志 |

- 分机路由（`notify_route_extension`）先把"分机→机器名/工号"解析成人，再查本表得各渠道地址。
- 角色/岗位路由（`notify_route_event`）先解析角色→用户列表，再查本表。
- 未来接企业微信时，工号→企微 userid 的映射即可落在此表，路由配置零改动。

### 4.5 安全

- WebSocket 注册需携带共享 Token（配置于中间件与客户端，`/etc/eams-notifier.env` 管理，不进代码库）。
- SQL2005 连接沿用 EAMS 现有 ERP 只读账号原则；队列表回写消费标记需 UPDATE 权限，单独授权最小化。

## 5. 数据库设计

### 5.1 SQL Server（ufdata_008 辅助库）——消费游标表

U8 生产年度库**零改动**（不加表、不加触发器、不写字段）。告警采集改为中间件只读轮询，消费状态记在 EAMS 自有辅助库：

```sql
CREATE TABLE dbo.dfl_NotifyCursor (
    event_type     VARCHAR(50) NOT NULL PRIMARY KEY,  -- 每类事件一条游标
    last_dlid      INT          NOT NULL DEFAULT 0,   -- 已处理的最后一张单据 DLID
    last_modifysystime DATETIME NULL,                 -- 已处理的最后修改时间（幂等判断）
    updated_at     DATETIME     NOT NULL DEFAULT GETDATE()
);
```

- 轮询 SQL 只读：`SELECT dl.DLID, dl.cDLCode, dl.cMaker, dl.cmodifier, dl.dModifySystime, dl.cCusName, vch.lastPrintTime FROM DispatchList dl LEFT JOIN PrintPolicy_VCH vch ON vch.vchid = dl.cDLCode WHERE dl.bReturnFlag = 0 AND dl.dModifySystime >= vch.lastPrintTime AND dl.DLID > @lastDlid ORDER BY dl.DLID`；
- 命中行写入 PG `notify_event`（SourceRef = `dlid + dmodifysystime` 幂等）成功后才推进游标——事件暂存可靠，游标丢失最多重复一单（幂等去重兜底）；
- 告警级别说明：现触发器区分 `cgatheringplan='2'`（客户/备注变更，alarm）与 `'1'`（收货地址变更）；只读轮询无法感知字段级差异，**首期统一 alert 级**，后续如需区分可对比轮询快照增强。

**触发器改造原则（原设计作废）**：不再新增/改造任何 U8 触发器，也不使用 `cgatheringplan` 作为事件通道。生产库两个现有触发器保持原样（其行为已核对：打印触发器回写打印次数 cDefine5、置空 cgatheringplan；修改告警触发器按字段变更写 cgatheringplan），对新链路无影响，待新框架稳定后择机退役。生产年度库 ufdata_008_2026 保持原状的原则不变；ufdata_008 辅助库仅新增 EAMS 自有游标表。

### 5.2 PostgreSQL（EAMS 库）——暂存/回执/配置

```sql
CREATE TABLE notify_event (
    id          BIGSERIAL PRIMARY KEY,
    type        VARCHAR(50) NOT NULL,
    priority    VARCHAR(10) NOT NULL DEFAULT 'info',
    route_key   VARCHAR(100),
    title       VARCHAR(200) NOT NULL,
    body        VARCHAR(1000),
    click_url   VARCHAR(500),
    payload     JSONB,
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (type, source_ref)               -- 幂等
);
CREATE TABLE notify_delivery (
    id          BIGSERIAL PRIMARY KEY,
    event_id    BIGINT NOT NULL REFERENCES notify_event(id),
    target_type VARCHAR(10) NOT NULL,       -- machine / user
    target_value VARCHAR(100) NOT NULL,     -- 机器名 或 工号
    channel     VARCHAR(20) NOT NULL DEFAULT 'windows',  -- windows/web/mobile/wechat/email/sms
    status      VARCHAR(10) NOT NULL DEFAULT 'pending',  -- pending/delivered/acked/failed
    fail_reason VARCHAR(500),
    retry_count INT NOT NULL DEFAULT 0,
    delivered_at TIMESTAMPTZ, acked_at TIMESTAMPTZ,
    UNIQUE (event_id, target_type, target_value, channel)
);
-- notify_route_extension / notify_route_event 见 4.2
```

保留策略：acked 事件保留 30 天后清理（中间件内定时任务）。

## 6. Windows 客户端（EAMS.NotifyAgent）

**双进程**：`NotifyAgentService`（Windows 服务）+ `NotifyAgentTray`（用户会话内托盘程序）。

- **服务进程**：开机自启（不依赖用户登录），维持 WebSocket 连接、心跳（30s）、断线指数退避重连、上线补拉 pending、接收事件后经**命名管道**发给托盘进程；同时落本地日志（排错）。
- **托盘进程**：开机自启（HKCU Run），监听命名管道；收到事件按 Priority 弹 Windows Toast/气泡通知：
  - `phone.ring`：弹窗显示来电号码+客户匹配信息，**点击** → 调默认浏览器打开 `EAMS Web 地址 + ClickUrl`（客户信息/销售信息页，带参数直达）；
  - `bill.modified-after-print`（alert）：置顶警告弹窗 + 声音，点击打开单据页。
- 服务与托盘都不在线时（如托盘崩溃），事件仍记为已 delivered（服务收到即计），托盘恢复后从服务本地缓存补弹；服务端 ack 以客户端服务确认为准。

分机与本机绑定：安装时配置 `machine_name` + `extensions`（一机可绑多分机），写入客户端 config；与中间件 `notify_route_extension` 配置保持一致（后续可由 EAMS 管理页统一下发）。

## 7. WebSocket 协议（客户端 ↔ 中间件）

```jsonc
// C→S 注册
{ "op": "register", "token": "...", "machine": "PC-001", "extensions": ["8001","8002"], "user": "1001" }
// S→C 注册应答 + 补推事件流
{ "op": "registered", "pending": 3 }
{ "op": "event", "id": 123, "type": "phone.ring", "priority": "info", "title": "...", "body": "...", "clickUrl": "...", "payload": { "caller": "0531-xxxx" } }
// C→S 确认
{ "op": "ack", "id": 123 }
// 心跳
{ "op": "ping" } / { "op": "pong" }
```

## 8. EAMS Web 端（复用出口）

- EAMS.Api 增加 `NotifierClient` 后台服务（连中间件 WebSocket，订阅全部事件）。
- 收到事件 → 按分机/工号映射到在线用户 → SignalR 推送页面内提醒（Toast + 铃铛）。
- Web 端通知列表可直接查 `notify_event`（分页接口，权限沿用现有体系）——历史通知可追溯。

## 9. 配置与部署（lxc131）

`/etc/eams-notifier.env`（systemd EnvironmentFile，与 eams-api 同模式）：

```
Notifier__ListenPort=5116
Notifier__SharedToken=<共享令牌>
Pbx__UdpPort=<交换机端口>
Pbx__PacketPattern=<报文解析配置>
SqlQueue__SqlServer=<SQL2005 地址>
SqlQueue__Database=ufdata_008
Pg__ConnectionString=<EAMS 库连接>
```

- systemd 单元 `eams-notifier.service`（Wants=network-online.target）。
- 发布沿用 `scripts/publish.ps1` 模式新增 notifier 打包；部署脚本后续新增 `deploy-lxc131-notifier.ps1`（可并入现有 deploy-lxc131.ps1）。
- 防火墙：放行 UDP 交换机端口（来源=交换机 IP）、TCP 5116（来源=办公网段）。

## 10. 实施计划（分期）

| 阶段 | 内容 | 交付物 |
|---|---|---|
| P1 中间件骨架 | 项目脚手架、Envelope、WebSocket 网关（register/ack/补推）、PG 暂存表 | eams-notifier 服务可跑 |
| P2 来电链路 | PbxTcpAdapter（移植 OMEvent XML 解析）、分机路由表（承接 Phone2Mac 数据）、客户端服务+托盘、**EAMS 来电客户/销售信息聚合页（重新开发）** | 替换现有来电弹屏工具 |
| P3 告警链路 | DispatchPollAdapter（只读轮询+ufdata_008 游标表）、事件类型路由配置、警告弹窗 | 替换现有 WinFormsErpDispatchAlarm |
| P4 Web 出口 | EAMS.Api NotifierClient + SignalR 广播 + 通知列表页 | Web 端同步提醒 |
| P5 收尾 | 管理页（路由配置/用户渠道映射/事件查询）、清理旧工具、运维文档 | 全量切换 |
| P6+ 多渠道扩展（按需启动） | `INotifySink` 接口下沉为稳定契约 → 逐个实现 `EmailSink`（最简单，先行验证接口设计）→ `WeChatSink`（企业微信应用消息）→ `MobilePushSink` / `SmsSink` | 新渠道只加 Sink + 配置，零侵入 |

## 11. 待确认/风险

1. ~~交换机 UDP 报文格式样本需提供~~ **已解决**：实测为 TCP 8989 类 HTTP 包体 + OMEvent XML，解析逻辑已在现有代码验证，可整体移植。
2. ~~SQL2005 触发器所在表/字段需确认~~ **已解决**：U8 生产库已有 `dflTri_PrintPolicyVCH_VouchPrintCount_Update`（PrintPolicy_VCH 插入/更新时动态 SQL 回写单据表 cgatheringplan=null、cDefine5=打印次数）与 `dflTri_Dispatchlist_ModifyAlarm_Update`（DispatchList 更新时对比 dModifySystime 与 lastPrintTime，客户/备注变更置 cgatheringplan='2'、地址变更置 '1'）。新链路不依赖两者，采集改为只读轮询（见 4.1/5.1）。
3. 客户端运行环境若有安全软件拦截命名管道/自启动，需提前报备。
4. 中间件与 eams-api 同机部署，端口需与网络组确认：TCP 8989（交换机侧沿用）、5116（客户端 WebSocket）；原 UDP 8224 广播随旧系统下线废弃。
5. 多渠道扩展（P6+）前置条件：企业微信需开通自建应用并拿到 corpid/secret；邮件需 SMTP 账号；短信需短信网关账号——均到实施时再定，P1~P5 不依赖。
6. 旧系统数据迁移：AppData 库的 OMLog（通话日志）与 Phone2Mac（分机→机器映射）需迁入新框架（Phone2Mac → notify_route_extension；OMLog 历史是否保留由您定）。
7. 旧系统配置中存在明文 sa 密码（AppData/U8 连接串），新框架配置一律走 env/密管，不落代码库。

## 12. 现状系统盘点（2026-10-19 代码核实）

### 12.1 来电系统（Project_to_be_Imported/AsyncTcpServerOM，.NET Framework 4.8）

```
交换机 ──TCP 8989(POST /xml 包体+OMEvent XML)──► OMListenServer（Windows服务 WindowsServiceOM 宿主，另有 FrmServer 测试窗体）
  │ 解析 XML → OMEvent{Callid, Attribute(RING|TRANSIENT), Caller(visitor呼入|outer呼出), From, To, Extid分机}
  │ 落库 AppData.OMLog（SQL Server 192.168.1.15）
  │ 按 Extid 查 Phone2Mac → 分机对应机器 IP 列表
  ▼
UDP 8224 广播+单播（Encoding.Unicode，Message JSON：Type=电话/Title=呼入:号码/呼出:号码/DataJson=OMEvent）
  ▼
NoticeForm 客户端（托盘 WinForms，UdpClient 收）过滤 oMEvent.Extid == 本机配置 localPhone
  ▼ 弹窗 LinkLabel → Process.Start(URL)（现代码为百度占位，实际页面待重新开发）
```

配套：WindowsServiceClientWatcher（客户端进程守护）、PhoneConfiguration（本机分机号/MAC 配置）、authcode=MAC+时间生成透传 URL。旧链路缺陷：UDP 广播跨网段不可靠、无 ack/离线补推、明文 sa 密码、无重连。

### 12.2 告警系统（Project_to_be_Imported/WinFormsErpDispatchAlarm，.NET 6 WinForms）

- WinForms Timer（默认 1 分钟，可配置）轮询 U8：`DispatchList WHERE isnull(cgatheringplan,0)>0`（cgatheringplan 被 U8 侧触发器挪用作告警标记）；
- 打印时间查 `PrintPolicy_VCH`（VchID=单据号、lastPrintTime、PolicyID=模板cardNumber_vtId，按配置 vtName 关联 vouchertemplates）；
- 展示：置顶窗口 + DataGridView（单据号/修改时间/打印时间/制单人），可复制单据号、可忽略（忽略记录存本地 SQLite LocalDB.db，修改时间晚于忽略时间会再次告警）；
- U8 侧两个触发器定义见第 11 节第 2 条（已核实原文）。

### 12.3 新框架的承接关系

| 旧系统资产 | 新框架承接 |
|---|---|
| OMListenServer OMEvent XML 解析 | `PbxTcpAdapter` 整体移植 |
| Phone2Mac（分机→机器 IP） | `notify_route_extension`（分机→机器名/工号） |
| NoticeForm 托盘/配置窗体 | 新客户端（.NET 8 服务+托盘）重写，吸收交互雏形 |
| cgatheringplan 标记 + 客户端轮询 | `DispatchPollAdapter` 只读轮询 + PG 暂存 + WebSocket 推送 |
| PrintPolicy_VCH.lastPrintTime 判定逻辑 | 轮询 SQL 中沿用同一定义 |

## 13. 技术参照：混合方案（2026-10-19 调研结论）

> 定位：**技术参照，不是架构变更**。本框架仍以自研为主；混合方案仅用于 P6+ 扩展渠道推送环节，降低移动端开发成本。**Windows 客户端始终自研**（弹窗、分机路由、离线补推、点击直达页面是需求主体，无现成开源可替代）。

### 13.1 调研背景与结论

调研了主流开源通知中间件（ntfy、Gotify、austin、message-pusher、notifo、Novu、rpush、multi-channel-message-reach 等），对照本需求的三个特殊点：

| 本需求的特殊点 | 开源项目普遍覆盖情况 |
|---|---|
| 事件源：交换机 UDP 报文、SQL2005 队列表轮询 | ❌ 均只支持 HTTP API 入口，无 UDP/DB 适配器 |
| 客户端：Windows 服务+托盘弹窗、按分机/机器名路由、离线补推 | ❌ 客户端均为手机 App 或 Web 收件箱，无桌面弹窗方案 |
| 部署：内网 LXC、无外网依赖、SQL2005 老栈 | ⚠️ 仅 Go/.NET 轻量项目可内网自建，Java 系依赖全家桶过重 |

结论：**自建中间件的决策不变**。开源项目能借力的只有"推送渠道"这一环。

### 13.2 候选项目评估摘要

| 项目 | 技术栈 | 结论 |
|---|---|---|
| **ntfy**（Apache-2.0，Go 单二进制） | Go | ✅ **采用为移动端推送后端**：HTTP PUT/POST 即发布，自带 Android/iOS 客户端，内网自建极简 |
| notifo（MIT，**.NET**） | C# | 参考其送达确认/SignalR 通道设计；不整体引入（无桌面端，需 Docker） |
| message-pusher（MIT，Go 单文件） | Go | 备选轻量推送器，但"按 token 单人推"模型与路由需求不匹配 |
| austin / rpush / multi-channel-message-reach | Java/SpringCloud | 渠道全但架构过重（Kafka/Redis/Nacos 全家桶），内网小场景不适用 |
| Gotify | Go | 备选 ntfy 的替代品，客户端生态较弱 |
| Novu | Node/TS | 体量巨大、open-core 部分收费，不适用 |

### 13.3 混合方案（P6+ 启用）

```
EAMS.Notifier ── MobilePushSink ──HTTP POST──► 自建 ntfy (lxc131, 另一端口) ──► ntfy Android/iOS App（员工手机）
```

- `MobilePushSink` 实现退化为一次 HTTP 调用（ntfy 发布 API，支持 title/body/priority/tags/click），**手机端 App、推送长连接、离线消息全部由 ntfy 承担**；
- 事件仍先落 `notify_event/notify_delivery`，ntfy 只是投递通道，送达状态以 ntfy 响应记 delivered；
- 优先级映射：info→ntfy priority 3，warn→4，alert→5（高优先级手机强提醒）；
- `ClickUrl` 透传给 ntfy 的 click 字段，手机点击直达 EAMS 页面。

### 13.4 现阶段边界（明确不做）

- **现阶段（P1~P5）以 Windows 客户端为主线**，扩展渠道推送（ntfy/企微/邮件/短信）一律往后放，仅保留 `INotifySink` 接口位；
- 不因混合方案引入任何新的 P1~P5 工作量；ntfy 部署属于 P6+ 事项，届时只需：lxc131 部署 ntfy 二进制 + `MobilePushSink` 一个实现类 + `notify_user_channel` 补手机渠道地址。


