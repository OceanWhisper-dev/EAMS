# EAMS.Notifier 通知/告警框架 · 独立文档集

> 版本：v1.0（2026-10-22）
> 定位：本目录是通知/告警框架的**独立项目级文档**，按"将来可拆为独立仓库"的标准编写。
> 当前代码与 EAMS2026 同仓库（`src/EAMS.Notifier*`、`src/EAMS.NotifyAgent.*`），进程/部署/配置/数据库对象已完全独立。
> 历史设计过程与决策记录见 [../01-developer/16-notify-framework-design.md](../01-developer/16-notify-framework-design.md)（本集不重复，只保留现行事实）。

## 这是什么

一套 **事件收集 → 规范化 → 路由 → 多渠道推送** 的通知框架（中间件 `EAMS.Notifier`），在同一框架下承载两个一等功能：

| 功能 | 事件源 | 终端 |
|---|---|---|
| 功能一 · 来电弹窗（Phone） | 电话交换机 TCP 报文（Event/Cdr/BYE XML，端口 8989） | Windows 桌面弹窗 → 点击打开 EAMS 客户/销售信息页（含通话结果与录音播放） |
| 功能二 · 单据打印后修改告警（BillAlert） | U8 侧视图 `dflview_customReport_FHDPrintimes` 只读轮询 + 键字段指纹比对 + 字段级 diff 修改记录（游标/指纹快照存 ufdata_008；修改记录存 PG `notify_bill_modlog`；仅键字段真实变更才告警，审核/弃审不误报） | Windows 桌面警告弹窗 + EAMS 通知列表页（修改简述列 + "打开"弹修改记录） |

设计原则：**U8 生产库零改动**（不加触发器、不写字段）；Windows 客户端服务常驻，未登录 Web 也能实时收到；新事件源/新渠道以插件接入，不改核心。

## 功能地图

两个功能共享框架核心（网关/路由/暂存/分发，`src/EAMS.Notifier/Core/`），各自拥有独立代码目录、配置节、开关与路由表——**可单独启停，互不影响**：

| 维度 | 功能一 · 来电弹窗 | 功能二 · 单据告警 |
|---|---|---|
| 代码 | `src/EAMS.Notifier/Features/Phone/`（PbxTcpAdapter 事件源 / CallResultStore 通话结果 / PbxOptions） | `src/EAMS.Notifier/Features/BillAlert/`（DispatchPollAdapter 事件源 / ErpU8Access 连接层 / DispatchPollOptions） |
| 配置节 | `Pbx__*`（见 [02-configuration.md](02-configuration.md) §2） | `DispatchPoll__*` |
| 事件类型 | `phone.ring` / `phone.answered` / `phone.outbound`（契约 `PhoneEventTypes`） | `erp.bill.modified-after-print`（契约 `BillAlertEventTypes`） |
| 路由表 | `notify_route_extension`（分机→机器/人） | `notify_route_event`（事件类型→角色/工号） |
| 终端 | 桌面弹窗 + 来电信息页 + 录音试听 | 桌面弹窗 + 通知列表页 |
| 端口/连接依赖 | TCP 8989（仅交换机 IP 可达） | U8 只读连接（数据源 `erp_u871_currentYear`，PG 表实时读取） |
| 独立开关 | `Pbx__Enabled` | `DispatchPoll__Enabled` |

## 组件地图

```
事件源                          EAMS.Notifier 中间件（lxc131, :5116）            终端
────────                       ────────────────────────────────────           ────────
交换机 TCP 8989 ──► PbxTcpAdapter ─┐
                                   ├─► Router ─► 事件落库(PG) ─► WebSocketSink ──► NotifyAgent.Service（Windows 服务）
U8 生产库只读轮询 ─► DispatchPollAdapter┘   (配置表)    notify_event/            ├─► 命名管道 ─► NotifyAgent.Tray（托盘弹窗）
(_NotifyCursor 游标存 ufdata_008)                       notify_delivery          └─► EAMS.Api NotifierClient ─► SignalR /hubs/notify ─► Web 页面
                                                                                  （P6+ 预留：ntfy/企微/邮件/短信 Sink）
```

| 组件 | 代码位置 | 运行位置 | 形态 |
|---|---|---|---|
| 中间件 | `src/EAMS.Notifier` | lxc131 | .NET 8 Worker，systemd `eams-notifier`，端口 5116 |
| 协议契约 | `src/EAMS.Notifier.Contracts` | （被三方引用） | 事件模型 + WS 帧协议 POCO |
| 客户端服务 | `src/EAMS.NotifyAgent.Service` | 员工 Windows 机 | .NET 8 Worker，Windows 服务 `EAMS.NotifyAgent` |
| 客户端托盘 | `src/EAMS.NotifyAgent.Tray` | 员工 Windows 机 | .NET 8 WinForms 托盘，气泡弹窗 |
| EAMS 侧出口 | `src/EAMS2026.Api`（NotifierClientService / NotifyHub / NotifyController / PhoneCallController） | lxc131 | EAMS 内置订阅与页面接口 |
| 数据库 | PG `notify_event/notify_delivery/notify_route_extension/notify_route_event/notify_user_channel`；SQL Server `ufdata_008.dfl_NotifyCursor` / `dfl_NotifyBillFingerprint` | lxc137 / U8 服务器 | 见 [01-design.md](01-design.md) 数据模型 |

## 文档导航（按角色）

| 你是谁 / 要做什么 | 看哪册 |
|---|---|
| 了解架构、协议、数据模型、扩展点 | [01-design.md](01-design.md) 设计册 |
| 配置三端（中间件/客户端/Api）参数、令牌、端口 | [02-configuration.md](02-configuration.md) 配置册 |
| 首次部署、升级、客户端装机 | [03-deployment.md](03-deployment.md) 部署册 |
| 日常启停、状态检查、事件查询、改路由、接新事件源 | [04-operation.md](04-operation.md) 操作册 |
| 排障手册、数据清理、备份恢复、监控、未来拆分路径 | [05-maintenance.md](05-maintenance.md) 维护册 |

## 5 分钟快速理解

1. **中间件是唯一枢纽**：所有事件先进中间件，先落 PostgreSQL（幂等、可追溯），再推渠道。
2. **推送不依赖 Web 登录**：Windows 客户端服务开机即连，离线事件上线补推——这是本框架存在的核心理由。
3. **一切路由靠配置表**（notify_route_*）：换人、换单据类型、加渠道，改表即生效，不动代码。
4. **三端 SharedToken 必须一致**：中间件 / Windows 客户端 / EAMS.Api 三处配置同一口令（见 [02-configuration.md](02-configuration.md) 第 1 节）。
5. **U8 侧只读**：轮询 SQL 只 SELECT；游标（消费进度）存 EAMS 自有辅助库 ufdata_008。
