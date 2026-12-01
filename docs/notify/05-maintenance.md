# 05 维护册 · EAMS.Notifier 通知/告警框架

> 面向维护人员：排障决策树、数据治理、监控点、升级与回退、未来拆分路径。

## 1. 日常健康检查（建议纳入巡检）

| 检查项 | 归属 | 方法 | 正常态 |
|---|---|---|---|
| 中间件存活 | 核心 | `systemctl is-active eams-notifier` | active |
| 网关端口 | 核心 + 功能一 | `ss -ltnp \| grep -E '5116\|8989'` | 两个端口在监听 |
| 客户端在线面 | 核心 | 中间件日志 grep "客户端注册/断开"，或 PG 查近 24h 送达分布 | 工作时间在线数 ≈ 装机数 |
| 托盘自动拉起 | 核心 | 服务事件日志（来源 EAMS.NotifyAgent）grep `TrayGuard` | 无"自动拉起失败"记录 |
| 事件积压 | 核心 | `SELECT count(*) FROM notify_delivery WHERE status='pending'` | 稳定为 0 或极小 |
| 投递失败 | 核心 | `SELECT * FROM notify_delivery WHERE status='failed' ORDER BY id DESC LIMIT 20` | 无新增 |
| 轮询推进 | 功能二 | `SELECT * FROM ufdata_008.dbo.dfl_NotifyCursor` | last_modifysystime（主游标）随新单据增长 |
| 幂等完整性 | 两个功能 | 04-operation.md 2.5 SQL | 无重复行 |

## 2. 排障决策树

### 2.1 客户端收不到任何通知

```
弹窗不来
├─ 服务在跑？ Get-Service EAMS.NotifyAgent ──否──► sc start；看服务事件日志（应用程序日志，来源 EAMS.NotifyAgent）
├─ 中间件日志有该机注册？ journalctl | grep "machine=<机名>"
│   ├─ 无注册 ──► 网络：客户端 Test-NetConnection lxc131 -Port 5116
│   │             token：三端是否一致（02-configuration.md §1，日志见"注册被拒绝"）
│   ├─ 有注册但无推送 ──► PG: 该目标 delivery 行存在？status？
│   │        ├─ 无行 ──► 路由未命中（04-operation.md §3 排错助手）
│   │        └─ pending ──► machine_name 与客户端 Agent:Machine 是否一致（大小写/改名）
│   └─ 推送了但没弹窗 ──► 托盘进程在？（被结束后服务 10s 内自动拉起；一直不出现查 [TrayGuard] 日志——常见原因：无用户登录会话）
│                          管道名两端一致？（03-deployment §2.2）
└─ 仅来电不来 ──► Pbx__Enabled？交换机仍指旧服务？8989 防火墙只放行交换机 IP 是否变动
```

### 2.2 来电弹屏信息不对

- 号码不对：先抓中间件原始报文日志（PbxTcpAdapter 记录 raw）核对交换机报文（Event/Cdr/BYE）字段；
- 分机不弹：核对 `notify_route_extension.extension` 与报文 Extid 一致；
- 弹了但点开页面"未匹配客户"：查 U8 Customer 的 cCusPhone/cCusHand 是否登记该号码（尾 8 位匹配规则见 04-operation.md §5）。

### 2.3 告警误报/漏报

| 现象 | 排查 |
|---|---|
| 误报 | 已启用指纹比对：审核/弃审等状态操作（键字段未变）不再告警。仍误报时：① 核对修改是否真实涉及键字段（存货/数量/价税单价/客户代码/备注/收货地址）；② 核对视图行"保存时间 / 打印时间"实际值（即 dModifySystime / 打印时间，用友字段语义）；③ 接收人配置问题改路由表 |
| 漏报 | ① 该单据 bReturnFlag=1（退货单被排除）？② 该单据无打印时间（视图行不命中"已打印"）？③ 单据保存时间早于主游标（基线化之前的修改不扫描——设计如此，防历史风暴；见 §6）？④ 该单首次出现（建基线轮）——基线建立后的修改才会告警，属设计语义 |
| 大批误报 | 检查是否有批量导入/接口程序在改单据且 dModifySystime 被刷新——属数据入口问题，非框架缺陷 |

### 2.4 SQL2005 连接故障

- TLS 握手失败（Linux ODBC 路径）：FreeTDS 版本配置参照 EAMS 主项目 erp_u871_currentYear 数据源的可用配置（同栈已验证）；
- 登录失败：确认账号属**只读**（生产库）与游标读写（辅助库）两个不同连接串未接反；
- 超时：轮询窗口仅 TOP 50/轮，正常 <1s；持续超时查 U8 服务器负载。

### 2.5 客户端服务事件日志速查

- 位置：事件查看器 → **Windows 日志 → 应用程序**，筛选来源 `EAMS.NotifyAgent`（Warning 及以上）；
- 关键日志：`[Agent] 已连接中间件`（连接建立）/ `[Agent] 连接中断，Nms 后重连`（中间件不可达，60s 退避）/ `[Agent] 托盘已连接（管道就绪）`（管道打通、积压补弹开始）/ `[TrayGuard] 托盘进程未检测到，已在用户会话自动拉起`（自动拉起成功）/ `[TrayGuard] 托盘自动拉起失败`（失败：常见原因——无已登录用户会话，或安装目录托盘文件缺失）；
- 客户端服务无常驻控制台，事件日志是员工机侧排障的第一手渠道（中间件侧用 journalctl，见 04-operation.md §1.1）。

## 3. 数据治理

### 3.1 保留与清理

| 数据 | 保留策略 | 现状 |
|---|---|---|
| notify_event / notify_delivery | acked 且满 RetentionDays（默认 30 天）清理 | `NotifyRepository.CleanupAsync` 已实现；**定时挂载列入待办**（见 §6），上线前先手工/SQL 清理 |
| notify_bill_modlog | 随 notify_event 级联删除（ON DELETE CASCADE），30 天清理天然生效 | 无需单独处理 |
| dfl_NotifyCursor | 永久（体积恒定） | 无需处理 |
| dfl_NotifyBillFingerprint | 与单据数同阶（每年数千行） | 暂不挂清理（体量极小）；如需重建基线可整表清空（效果等同重新基线化，不产生误报） |
| 中间件日志（journald） | 跟随系统 journald 配置 | 建议限定 eams-notifier 单元配额 |

### 3.2 备份与恢复

| 对象 | 备份方式 | 恢复 |
|---|---|---|
| notify_* 六表 | 并入 EAMS PostgreSQL 日常备份（deploy-lxc137 流程已覆盖同库） | 常规 PG 恢复；事件丢一段时间无碍——ERP 数据是事实源 |
| dfl_NotifyCursor | 脚本备份一行数据即可 | 丢失后重置为 0 会重推已发生告警（幂等键防重复弹窗），**安全** |
| dfl_NotifyBillFingerprint | 无需备份（可重建） | 丢失后所有单据回到"首次见单建基线"，仅跳过一轮基线建立，**安全** |
| 中间件程序 | 重发布即恢复（无状态） | deploy 脚本 |
| 路由配置 | 并入 PG 备份；变更频率低，建议重要变更前 `pg_dump -t notify_route_*` 单独留档 | 单表恢复 |

### 3.3 容量评估

- 单事件正文 <1KB；按每天 500 事件 × 30 天 ≈ 数万行/数十 MB 量级，PG 无压力；
- 轮询 SQL 走 DLID 主键范围（`DLID > @last`），大表下代价恒定；
- WS 连接数 = 装机数 + 1（Api），单机数百连接在 HttpListener 能力内。

## 4. 监控接入建议（后续可做）

- **进程**：systemd 单元状态（现有运维脚本可扩展 `is-active eams-notifier`）；
- **积压告警**：`pending > 阈值` 持续 N 分钟 → 自身机制发一条 alert（自举）或接入 EAMS 仪表盘；
- **失败率**：notify_delivery 近 1h failed 占比；
- 关键日志关键字：`注册被拒绝`（token 错）、`事件未路由`（配置缺失）、`Udp Send Exception`（应为零——新框架无 UDP）。

## 5. 升级与回退

| 场景 | 动作 | 回退 |
|---|---|---|
| 中间件版本升级 | deploy 脚本（自动远端 tar 备份） | 恢复备份目录 + 重启；或回退到上一发布产物重传 |
| 数据库脚本 | 幂等设计，重跑无害 | notify_* 表与 ERP 无外键耦合，可直接 DROP 重建（丢历史事件） |
| 配置错误 | 三端配置相互独立 | 恢复 env/上一版 appsettings + 重启对应端 |
| 整体下线试点 | 交换机报文切回旧 Windows 服务 | 旧链路完整保留至确认切换（03-deployment §4） |

## 6. 待办与已知边界

1. **CleanupAsync 定时挂载**（§3.1）：中间件加 BackgroundService 定时调用，随下次迭代；
2. ~~客户端安装脚本~~ **已完成**（2026-11：`scripts/install-notify-agent.ps1`——员工机管理员执行，参数化 ServerUrl/SharedToken/Extensions/User，支持安装/升级/卸载，自动生成两份配置、注册服务与托盘自启；ps1 带 BOM）；
3. **Web 页面内提醒 UI**（notifyEvent 监听组件）；
4. ~~notify_user_channel 种子与角色→成员解析~~ **已完成**（2026-10：role 路由解析角色成员工号，路由管理页 `/notify/routes` 提供参照选择）；
5. **游标边界**：主游标为保存时间（DLID 仅同秒兜底）；基线化之前的修改不扫描（设计如此，防历史告警风暴）；同秒批量修改超过 TOP 50 时尾部单据可能漏报（概率极低）；
6. **P6+ 渠道**（ntfy/企微/邮件/短信）按 04-operation.md §7 启动。

### 6.1 路由清理（编辑变新增的历史冗余行）

事件路由"编辑"曾按 upsert 键（含接收目标值）保存——编辑改目标值会残留旧行、生成新行（2026-11-23 已修复为按 id 更新原行）。清理历史冗余（同事件类型+单据类型分组，保留最新一条）：

```sql
-- 先查询确认待删行（表无时间列，按 id 排序即可）
SELECT id, event_type, COALESCE(bill_type,'-') AS bill_type, route_target_value
FROM notify_route_event ORDER BY event_type, bill_type, id;
-- 删除同组（事件类型+单据类型）中除最新外的所有行
DELETE FROM notify_route_event a
USING notify_route_event b
WHERE a.event_type = b.event_type
  AND COALESCE(a.bill_type,'') = COALESCE(b.bill_type,'')
  AND a.id < b.id;
```

## 7. 未来拆独立项目路径（触发条件见 README）

当前同仓库但各单元已按独立标准组织，触发拆分时按序执行：

1. **Contracts → NuGet 包**：`EAMS.Notifier.Contracts` 独立打包发布（内网 NuGet 源），三方引用改包引用，锁定版本；
2. **仓库拆分**：`EAMS.Notifier` + `EAMS.NotifyAgent.*` + `Contracts` 迁独立仓库（含各自 CI）；EAMS.Api 侧四个文件（订阅/Hub/通知列表/来电聚合）**留在 EAMS**——它们是 EAMS 的出口与业务页；
3. **数据库归属评估**：notify_* 五表随框架走（新建独立库或留在 EAMS 实例均可行，中间件连接串独立，迁移仅改 PgConnectionString）；
4. **部署交接**：本套文档即交接物，配置/部署/操作/维护四册与仓库同迁；
5. EAMS2026 侧仅余两处引用点：Api 的 NotifierClientService（协议消费方）与前端页面——拆除后 EAMS 退化为普通"事件订阅者"，框架对 EAMS 无反向依赖。

> 拆分成本预估：1~2 人日（无业务逻辑迁移，纯引用方式调整）；因此现阶段**不为拆而拆**。
