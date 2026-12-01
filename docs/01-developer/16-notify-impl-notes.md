# 16 通知/告警框架实施记录（P1~P5）

> 状态：代码已全部落地并编译通过（2026-10-19 自动实施）。
> 配套设计文档：[16-notify-framework-design.md](16-notify-framework-design.md)
> 本文件 = 实施产出清单 + **问题记录**（用户次日审阅） + 上线前置清单。

## 1. 实施产出

| 阶段 | 产出 | 位置 |
|---|---|---|
| P1 中间件 | EAMS.Notifier（Worker Service）：Core（WebSocket 网关 register/ack/心跳/离线补推、PG 事件仓储、事件路由、分发器）+ Features/Phone + Features/BillAlert | `src/EAMS.Notifier/` |
| P1 契约 | NotifyEvent / WS 帧协议（Api 与 Windows 客户端共享） | `src/EAMS.Notifier.Contracts/` |
| P1 数据库 | notify_schema.sql（notify_event/notify_delivery/notify_route_extension/notify_route_event/notify_user_channel，幂等） | `Migrations/schema/` |
| P2 来电 | PbxTcpAdapter（TCP 8989，交换机报文 Event/Cdr/BYE 解析）+ CallResultStore（通话结果/未接扫描） | `src/EAMS.Notifier/Features/Phone/` |
| P2 客户端 | EAMS.NotifyAgent.Service（服务，WS 客户端+断线重连+命名管道）+ EAMS.NotifyAgent.Tray（托盘，气泡弹窗+点击直达） | `src/EAMS.NotifyAgent.*` |
| P2 聚合页 | GET /api/notify/phone-call + 前端 /phone/call 页（客户+近期订单/发货单）+ 菜单种子 | `PhoneCallController.cs` / `views/phone/CallInfo.vue` / `basedata/notify_data.sql` |
| P3 告警 | DispatchPollAdapter（只读轮询 U8 侧视图 dflview_customReport_FHDPrintimes，复合游标存 ufdata_008.dfl_NotifyCursor，U8 零改动）+ ErpU8Access（数据源实时读取） | `src/EAMS.Notifier/Features/BillAlert/` |
| P4 Web 出口 | /hubs/notify（SignalR）+ NotifierClientService（Api 订阅中间件）+ GET /api/notify/events（通知列表） | `src/EAMS2026.Api/` |
| P5 部署 | deploy-lxc131-notifier.ps1（带 BOM）+ eams-notifier.service（systemd 单元） | `scripts/` |

编译验证：EAMS.Notifier / EAMS.NotifyAgent.Service / EAMS.NotifyAgent.Tray / EAMS2026.Api 全部 0 错误；前端 vue-tsc 通过。

## 2. 实施过程问题记录（已解决）

| # | 问题 | 处理 |
|---|---|---|
| 1 | dotnet sln add 用错路径（sln 在 src/ 下） | 改用 src/EAMS2026.sln |
| 2 | 重写 csproj 丢失 Worker 模板的 OutputType=Exe 与隐式 using，报 CS8805/CS0246 | csproj 补 OutputType；新增 GlobalUsings.cs |
| 3 | Program.cs 顶层语句中用相对命名空间（Gateway.X）无法解析 | 改全限定名 |
| 4 | System.Data.SqlClient（CS0618 过时警告）保留——**刻意为之**，兼容 U8 SQL2005（Microsoft.Data.SqlClient 声明支持 2012+） | 8 条警告属预期，见 DispatchPollAdapter 注释 |
| 5 | ErpPhoneCallRepository 对 Task 返回值用 `??`（CS0019）、缺 using System.Data | 改 await 后合并、补 using |
| 6 | WsClientService `new CancellationTokenSource(ct)` 不存在该构造 | 改 CreateLinkedTokenSource |
| 7 | deploy ps1 无 BOM（项目约定必须 efbbbf） | PowerShell 重存为带 BOM UTF-8 |

## 3. 待用户决策/上线前置（重要）

1. **共享令牌**：`Notifier:SharedToken`（中间件）/ `Agent:SharedToken`（客户端）/ `NotifierClient:SharedToken`（Api）三处须一致，生产从 env 注入，当前均为 CHANGE_ME。
2. **ufdata_008 游标表**：`dfl_NotifyCursor` 由 DispatchPollAdapter 启动时自动建（需辅助库写权限账号）。
3. **PG schema 执行**：Migrations/schema/notify_schema.sql 需在部署前执行（幂等可重跑）；菜单种子 basedata/notify_data.sql 同理。
4. **端口/防火墙**：lxc131 放行 TCP 8989（仅交换机 IP）+ TCP 5116（办公网段）。
5. **旧系统切换**：交换机报文目标地址从旧 Windows 服务改指 lxc131:8989（或网络转发），确认后旧 AsyncTcpServerOM/WinFormsErpDispatchAlarm 停用。
6. **数据迁移**：旧 AppData 库 Phone2Mac → notify_route_extension、OMLog 历史是否保留（待定）。
7. **未实现/留待后续**：
   - notify_user_channel 全员种子数据（工号→渠道地址，开发库已补 028 渠道行）；~~角色→成员解析~~ 已完成（role 路由解析角色成员工号，路由管理页提供参照选择，见 §6）；
   - 中间件 acked 事件 30 天清理任务（CleanupAsync 已实现，未挂定时）；
   - Web 前端 SignalR notifyEvent 监听组件（铃铛/Toast）——接口已就绪，页面内提醒 UI 未做；
   - 客户端安装脚本（服务注册 sc.exe + HKCU Run 自启）；
   - P6+ 扩展渠道（ntfy/企微/邮件/短信）按设计第 13 节按需启动。

## 4. 联调验证记录（2026-10-23，本机开发环境实测）

- [x] 交换机报文样本验证（实测格式 Event/Cdr/BYE 属性式 XML；PbxTcpAdapter 收包解析、事件落库正常）
- [x] Windows 客户端服务+托盘管道弹窗全链路（注册→事件→气泡→点击直达登录后的 /phone/call）✅
- [x] 离线补推（停服期间来电落 pending → 客户端注册后自动补推，notify_delivery 状态机 pending→delivered→acked 全链路验证）✅
- [ ] U8 告警链路生产联调（只读轮询视图 dflview_customReport_FHDPrintimes，确认判定命中、复合游标推进、托盘告警弹窗）——待 lxc131 部署 + U8 连接
- [ ] Api NotifierClient 连中间件、Web 页面收到 notifyEvent——待 eams-api 联调

## 5. 联调测试期间修复的缺陷（2026-10-23）

| # | 缺陷 | 根因 | 修复 |
|---|---|---|---|
| 1 | eams-api 启动即抛 `服务集合只读` | P4 订阅服务 `AddHostedService` 写在 `builder.Build()` 之后 | 移至 Build 之前（Program.cs），加注释防回归 |
| 2 | 客户端注册被拒（握手 400） | 网关路径校验要求 `AbsolutePath == "/notify"`，客户端请求 `/notify/` 尾斜杠不匹配 | `TrimEnd('/')` 后比较（WebSocketGatewayHostedService） |
| 3 | 事件送达服务但托盘不弹窗 | 命名管道两端均为 ClientStream（服务 `NamedPipeClientStream` 连托盘的 `NamedPipeClientStream`），永远连不上；且服务在托盘不在线时也照常 ack | 服务改为 `NamedPipeServerStream` 等连接 + `WaitForPipeDrain` 保证送达；3s 超时记"托盘未响应" |

> 附带修正：事件路由 upsert 的 `Enabled` 字段默认 false 会在编辑时静默停用路由——已改为 upsert 不触碰 enabled（新增即启用，启停走 toggle 接口）。
> 排障提示：投递状态查 `notify_delivery`（status/delivered_at/acked_at）即可区分断点在中间件侧还是客户端侧；psql 中文乱码为控制台显示问题，库内数据正常。

## 6. U8 告警链路改造记录（2026-10-26/27）

| # | 改造 | 说明 |
|---|---|---|
| 1 | 轮询数据源改为 U8 侧视图 `dflview_customReport_FHDPrintimes` | U8 生产库现成视图（行级：DispatchList ⋈ PrintPolicy_VCH ⋈ 部门/业务员/客户），列含 打印/退货标识/打印时间/保存时间/isnull(dModifySystime, dcreatesystime)。触发条件：`打印='是' AND 退货标识='否' AND 保存时间 >= 打印时间`（口径与现有触发器一致）；LEFT JOIN DispatchList 取 cModifier 并以其非空排除"从未修改"单据（视图保存时间对未修改单回落到建单时间，同秒建单+打印会误报）。按 DLID 聚合一单一警 |
| 2 | 游标改"时间主 + DLID 同秒兜底"复合游标 | 实测 DLID 在年度库内**非时间单调**（当日单据 DLID≈51802，而 MAX(DLID)=301821 为老单据），单用 DLID 会漏报/误报。`dfl_NotifyCursor.last_modifysystime`（原设计列，此前未用）作主游标；**首次启用前必须基线化** `last_modifysystime=GETDATE()`（防历史存量告警风暴——实测 1 月批量数据修正会产生 15+ 条历史命中），未基线化时轮询跳过并打 Debug 日志。已知边界：同秒批量修改 >TOP 50 时尾部单丢失（概率极低） |
| 3 | U8 连接复用 `erp_settings_datasource` 机制 | 与 ERP 模块 `ErpConnectionFactory` 同源同行为（保持中间件独立部署，不移植程序集引用）：连接串**每次轮询从 PG 实时读取**（数据源名 `erp_u871_currentYear`，与 ERP 共享）——**跨年在 EAMS"系统设置>数据源配置"改 Database= 即自动跟随新年度库**，无需改中间件配置/重启；辅助库游标（ufdata_008）复用同一连接串的服务器/凭据仅换库名；平台分支 Windows=System.Data.SqlClient（SQL2005）/ Linux=ODBC+FreeTDS（ODBC 兼容层自 Infrastructure 移植至 `EAMS.Notifier/Features/BillAlert/OdbcCompatibleConnection.cs`）。**修复硬缺陷：原代码仅 Windows 驱动，生产 lxc131（Linux）无法连接 U8**。appsettings 删除 `SqlServerConnectionString`/`AuxiliaryConnectionString`/`YearDatabase` 三键，新增 `DataSourceName`/`AuxiliaryDatabase`；部署册 1.1 增 FreeTDS 检查步骤，首次上线清单第 4 步改为 ERP 数据源就绪、第 5 步游标基线化 |
| 4 | 事件路由接收目标参照（角色/工号） | 前端 RouteAdmin 事件路由对话框：目标类型（工号/角色）+ 参照多选（`roleApi.getAll`/`userApi.getAll` 懒加载）；表格按类型标签展示（角色显示名称）。中间件 `EventRouter` 的 role 分支由占位逻辑（当机器名直投）改为真实解析：`NotifyRepository.GetRoleMemberUserCodesAsync`（sys_roles ⋈ sys_user_roles ⋈ sys_users，过滤删除/禁用）展开成员工号后统一走"工号→渠道"链路；空角色打 Warn。后端 DTO/保存/列表链原已支持 `targetType`，无 DB 变更 |
| 5 | BYE 回填 SQL 回归修复 | `type IN @Types` 的数组未被 Dapper 展开（退化为 `IN $2` 语法错误 42601）——改为内联类型字面量列表（内部常量，非用户输入） |

## 7. 键字段指纹比对改造记录（2026-10-29）

背景：实测发现审核/弃审等状态操作会刷新 dModifySystime，现行"保存时间≥打印时间"候选口径无法区分数据修改与状态变更，产生误报。对照原程序（WinFormsErpDispatchAlarm）与其依赖的旧触发器（dflTri_Dispatchlists_Alarm_Update，生产库中触发体已整体注释禁用、原逻辑保留在注释中）后确认：旧系统的防误报判定（inserted/deleted 键字段值比对 `@bKeyFieldModify`）在触发器里，原程序本身零判定（只取 `isnull(cgatheringplan,0)>0` 已打标行）。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 功能二加键字段指纹比对（剔除非数据操作误报） | 只读轮询拿不到 inserted/deleted，改为**指纹快照比对**等效实现：候选查询 SQL 附加**键字段序列化串**列（表头三字段直接取外层已 JOIN 行，明细 FOR XML RAW 确定性序列化），MD5 指纹在 .NET 客户端计算（32 位小写 hex）。SQL2005 实测教训（UFDATA_008_2026 开发库验证）：① `CONVERT(VARCHAR, binary, 2)` 不支持 style 参数、返回原始字节（style 2008 起才支持二进制）→ 不用 HASHBYTES，改客户端 MD5；② 聚合函数参数不能含子查询（错误 130）→ 两层 CTE（内层行级序列化，外层 GROUP BY + MAX）；③ FOR XML RAW 的序列化列必须显式命名（AS s）。表结构实测澄清：**表头 DispatchList（单数）/ 明细 DispatchLists（复数）是两个表**，旧告警触发器 dflTri_Dispatchlists_Alarm_Update 挂在明细表上；键字段范围（用户确认取扩展口径）：明细 cInvCode/iQuantity/iTaxUnitPrice + 表头 cCusCode/cMemo/cShipAddress。快照存辅助库新表 `dfl_NotifyBillFingerprint (dlid BIGINT PK, fingerprint VARCHAR(32), updated_at)`（适配器启动时 IF NOT EXISTS 自动创建）。**三分支判定**：无快照=首次见单建基线不告警；指纹一致=数据未变（审核/弃审等）跳过；指纹不一致=数据变更告警。告警后不更新快照（该单再改仍告警；终态改回基线值不告警——"终态未变=不告警"语义设计）。游标推进与告警解耦：全部候选行推进至最大保存时间（含跳过/基线行，防重复扫描）；任一事件投递失败则游标不推进，整轮下轮重试（SourceRef 幂等）。附带改进：明细行增删也变指纹→告警（旧触发器 `update()` 仅检测列赋值，对行操作不敏感） |
| 2 | 单据告警列表独立列集 + 单据号筛选 | `/notify/events` 列表页列集随功能分段切换（用户确认"全部"用通用列）：全部=#/类型/标题/时间/送达状态/操作；来电=原通话列集不变；单据告警=#/类型/单据号/客户/部门/业务员/修改人/修改时间/打印时间/时间/送达状态/操作（字段全部取自 payload JSONB，后端数据零改动）。后端事件列表新增 `billCode` 筛选参数（`e.payload->>'billCode' ILIKE`，Controller→INotifyEventQueryRepository→实现三处）。前端两个筛选输入框与 feature 互斥（bill 模式不带来电号码、phone 模式不带单据号，隐藏输入框残留值在 onFeatureChange 清空）。顺带修复旧共享列集下单据告警行"通话结果"列显示"振铃中"的问题（列集拆分后自然消除） |

## 8. 修改记录采集 + 列表改造记录（2026-10-30）

需求：单据告警列表去掉部门列、增加修改简述列；点"打开"弹出该单全部修改记录。方案经用户确认：字段级简述粒度、"打开"改弹修改记录（弹窗内保留"查看单据"按钮）。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 机制升级：状态比对 → 变更记录采集 | 指纹表 `dfl_NotifyBillFingerprint` 加 `snapshot NVARCHAR(MAX)` 列存序列化串（EnsureTable 幂等迁移：`IF COL_LENGTH(...) IS NULL ALTER TABLE ADD`，旧版只存 MD5 的基线行按"快照缺失"自动补基线）。**快照每次记录后刷新**（原"告警后不更新快照"语义废弃）——该单后续每一次数据修改都被追踪 |
| 2 | 字段级 diff（BillModDiff，新文件） | 解析序列化串（表头 客户代码/备注/收货地址 + 明细 FOR XML 行）：表头三字段逐个比；明细按存货代码分组比（存货新增/删除含总数量、行数变化、逐行数量/价税变化）；记录上限 50 条防批量爆炸。修改简述 = 前 3 项 + 总变更数（长值截断 30 字符），写入告警 Body 与 payload.modsSummary |
| 3 | 写入链路与幂等 | 事件落库（`ON CONFLICT DO UPDATE … RETURNING id` 幂等返回 eventId——已核实）→ `AddBillModlogsAsync`（新表 `notify_bill_modlog`，唯一索引 uq(event_id, scope, key, label, old, new) + DO NOTHING 去重；old/new 写入端 NULL 归一 ''）→ 快照刷新。任一步失败整轮下轮重试（游标不推进） |
| 4 | PG 新表 notify_bill_modlog | notify_schema.sql 追加 DDL（幂等可重跑）；event_id 级联删除随 30 天清理天然生效；索引 bill_code / event_id |
| 5 | API：GET /api/notify/events/bill-mods?code= | 按单据聚合全部修改记录（时间倒序）；数据权限与列表同一套（仅可见事件下的记录，IsAll 不过滤/空集 DENY） |
| 6 | 前端列表改造 | 单据告警列集：去部门列、加修改简述列（payload.modsSummary）；"打开"按钮对单据行改弹修改记录对话框（修改时间/修改人/字段/旧值→新值），弹窗内保留"查看单据"按钮（原 ClickUrl 跳转）；来电行行为不变 |

## 9. 来电信息页改版：号码簿 + 当月发票 + 来电备注（2026-10-31）

需求：客户档案电话可能未及时更新，来电号码↔客户用独立号码簿维护（多对多，联系人 cCusPerson 相同视为同一客户）；来电页增加当月发票开具明细与来电摘要/备注记录。思路与原 WinForms 工具 AsyncTcpServerOM 一致（Phone_CommNumber/Phone_Contact/Phone_Records），关联目标改为 U8 客户档案。方案经用户确认：应收账款本期不显示（U8 无应收模块明细表）、绑定+同组关联展示、号码簿仅在来电页内维护。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 缺陷修复：cCusContact → cCusPerson | 原匹配 SQL 选了 U8 不存在的列 `cCusContact`（实际字段 `cCusPerson`），SQL 207 被 SafeQueryAsync 吞掉 → 全量"未匹配到客户"（用户实测 88639851 即此因）。修正 ErpPhoneCallRepository.FindCustomersByPhoneAsync，实测命中 0531JLB |
| 2 | PG 新表 2 张（Migrations/schema/phone_call_schema.sql） | `phone_directory`（号码簿：phone↔cus_code 唯一约束多行多对多，phone 归一化存储，cus_person 绑定快照）；`phone_call_note`（来电备注：摘要/备注，event_id 自动关联 30 分钟窗口内 phone.* 事件） |
| 3 | 匹配顺序 | ① 号码簿精确匹配（PG）→ ② 客户档案电话尾 8 位模糊（U8）→ ③ 未命中 → 页面内搜索绑定（GET customers / POST directory / DELETE directory/{id}）。主客户 cCusPerson 非空时列同联系人其他客户档案（GetCustomerGroupAsync） |
| 4 | 当月发票明细 | PG `v_erp_tax_invoice` + `erp_tax_bill_main` + `erp_tax_ref_erp`（按客户简称代码/客户名任一命中；历史参照表客户名有 GBK 乱码，简称代码优先） |
| 5 | 应收账款（本期不做） | U8 开发库（=生产结构）无应收模块明细表（无 AR_Main，仅空账龄参数表 Ar_BadAge）→ 用户确认本期不显示 |
| 6 | API 扩展（PhoneCallController，登录即可） | GET /api/notify/phone-call（返回结构扩展 relatedCustomers/invoices/notes/directory/matchedBy）+ customers/directory/notes 三组新端点；DTO PhoneCallDtos.cs 重写（CusContact→CusPerson + 新 DTO） |
| 7 | 前端来电页改版（CallInfo.vue） | 分区：客户信息（+匹配方式标签）｜关联客户｜号码簿（绑定/解绑+客户搜索）｜近期发货单｜近期销售订单｜当月发票明细｜来电备注（新增+列表） |

## 10. 转接/代接路由：通知实际接听工位（2026-11-19）

需求：来电由其它工位的同事代接（未接转接）或通话中人工转接时，来电相关信息要投到**实际接听工位**的电脑弹窗（原机制只通知被叫分机工位，人不在就丢单）。

报文实测（2026-11-19 现场复现，外线 13306408796 → 93 接听 → 转 99）：
- 交换机两台（192.168.101.41 事件流 / 192.168.102.43 话单流）在转接场景**上报不一致**：
  - 方式二：转接目标 99 的 RING 直接携带原始主叫（`<visitor from="13306408796"/>`）→ 普通链路天然正确
  - 方式一：RING 仅双分机（`ext=99 + ext=93`）无外线；DIVERT 报文（`<divert from="93" to="99" reason="no-answer"/>`）**时发时不发**（11:25 未接代接复现发了，13:32 通话中转接复现未发）
  - 录音文件记在实际接听分机名下（`99_93_…wav`）；CDR 按转接拆多张（LO 未接 / IN 实际通话 / FI 转接记录），CDPN 均为实际接听分机

| # | 变更 | 说明 |
|---|---|---|
| 1 | DIVERT 处理（PbxTcpAdapter 分支 + `CallResultStore.RecordDivertAsync`） | from=原叫分机，to=转接目标：① from 未终结振铃标 `transferred`（防未接扫描误标）② 同窗口未终结振铃（同振逻辑给主叫侧生成的"呼入"事件）标终结（堵住 ANSWER 误投主叫工位）③ 以 to 身份生成振铃事件（继承 from 的原始主叫号码 + transferred 标记）→ 后续 ANSWER(to) 自动在 to 工位弹屏并打开客户页，BYE/CDR 把录音/时长回填到 to 名下 |
| 2 | 通话中去重（RING 分发循环，`GetInCallInfoAsync`） | 生成振铃事件前，若该分机 30 分钟内有未终结 `in-call` 振铃事件（通话中/转接中）→ 跳过生成（转接重振噪声，如转接方 93 被误弹"呼入:99"）。in-call 状态由 ANSWER 写入、通话结束被 BYE/CDR 覆盖为 answered 而自然失效 |
| 3 | 对端通话继承（RING 分发循环） | 内线同振时若对端分机通话中（in-call）→ 继承对端的原始主叫号码（phone/isInternal）并标记 transferred/transferredFrom → 转接目标工位拿到正确号码，接通可弹客户页（**交换机不发 DIVERT / RING 不带原始主叫时的兜底**，不依赖 DIVERT 报文） |
| 4 | `RecordAnsweredAsync` 放宽 | transferred=true 的接通事件豁免"内线同振不弹客户页"限制（转接方必须看到主叫）；Title 加"（分机 X 转接）"提示；payload 增 transferred/transferredFrom |
| 5 | 分机路由表 | 开发验证补 99 → TEST-PC/028（与 91/93 同机）；生产需为每个会接转接的分机配置路由 |

验证（2026-11-19）：
- 方式二（RING 带原始主叫）✅ 全链路实测：99 工位弹正确号码 → 接通自动打开客户页（查 13306408796 真实客户）→ 录音/时长回填（事件 5796/5797）
- 方式一（双分机、无 DIVERT）：新机制已对照上一轮真实报文时序离线推演成立（93 侧去重 + 99 侧号码继承 + 接通弹页），待真实来电时机会性验证
- 未接代接（11:25 复现）：DIVERT 有发送实证、处理链路已实现，待真实代接时机会性验证

已知边界：
- DIVERT 缺失且对端原始号码为空（同振无号码的罕见形态）：转接目标仅收到"呼入（分机 X 转接）"提示、无号码
- 转接目标分机未在 `notify_route_extension` 配置时事件无处投递（既有机制，日志有"事件未路由到任何目标"提示）

## 11. 来电页二期：发货单/订单行级 + 取消当月发票（2026-11-19）

需求（用户）：近期发货单增加存货信息、业务员、金税票号（cdefine12）列，总数量改为对应存货的数量；近期订单增加存货信息列，总数量改为对应存货的数量；取消当月发票开具明细分区。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 发货单行级（`GetRecentDispatchesAsync`） | DispatchList×DispatchLists join，每个存货一行：存货代码/名称（cInvCode/cInvName）、行级数量（iQuantity，替代整单 SUM 总数量）；业务员=表头 cPersonCode（与订单同口径，LEFT JOIN Person）；金税票号=表头 cDefine12（整单一张，行级重复显示） |
| 2 | 订单行级（`GetRecentOrdersAsync`） | SO_SOMain×SO_SODetails join，每个存货一行：存货代码/名称、行级数量；TOP 20 语义由"20 张单"变为"20 行" |
| 3 | 取消当月发票开具明细 | 删前端分区 + 服务调用 + `IPhoneBookRepository.GetCurrentMonthInvoicesAsync`（接口+实现）+ `PhoneInvoiceDto`；PG 侧关联表（v_erp_tax_invoice/erp_tax_ref_erp）保留不动（税票模块仍用） |
| 4 | U8 字段核实（开发库实测） | cDefine12 在**表头** DispatchList（cDefine1-16）；明细 DispatchLists 只有 cDefine22-31（cdefine26/27=核销字段）；表头 cPersonCode（业务员，有值）与 ccusperson（客户主管）并存，业务员口径用 cPersonCode |

前端列集：发货单=单号/日期/存货/数量/业务员/金税票号/审核人；订单=单号/日期/存货/数量/业务员/审核人；发票分区删除。编译 0 警告 0 错误 + vue-tsc 通过，eams-api 重启生效。

## 12. 来电号码搜索多号码匹配（2026-11-19）

问题：U8 客户档案 cCusPhone/cCusHand 单字段常混合格式存多个号码（开发库实测形态：`02985518320,85513788,85518799`、`13333815827;037160952026`、`0530 3788988`、`0530-4660555/4711123`、`186 6080 9759`（手机分组空格）、`87312036韩静静`（号码+姓名）等），原 `RIGHT(字段, 8)` 只能匹配字段**整串**尾 8 位 → 字段内前面的号码、带分组空格的号码、带姓名后缀的号码全部搜不到（用户报"数据库有但程序搜不到"）。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 全量拉取 + C# 匹配（`FindCustomersByPhoneAsync`） | SQL 全量拉档案电话字段（Customer 共 5398 行、4444 有电话，量级数 MB），C# 侧**提取字段数字串后"包含来电尾 8 位"即命中**（任一号码命中）。统一语义覆盖所有混合格式：逗号/斜杠/空格/分号/全角/顿号分隔、号码+姓名后缀、手机分组空格（空格是号码格式不是分隔符，SQL 逐分隔符处理必漏或误配）、连字符区号 |
| 2 | 业务员批量取 | 命中客户 cCusPPerson 去重后 IN 批量查 Person.cPersonName（替代原 LEFT JOIN） |
| 3 | 短号码防 500 | 服务层：<8 位来电（内部分机 91/99 等）跳过档案匹配（内部分机不存在于客户档案）；仓储层防御：短号码用全号匹配，避免 `phone[^8..]` 切片越界（代接/转接场景点内部号弹屏直达页面原会 500） |

设计权衡：由"字段尾 8 位精确相等"（严格无误报但大量漏配）改为"数字串包含"（漏配归零；极小概率误报——来电尾 8 位恰现于档案号码串中部，代价=页面候选列表多一条、用户自行选择）。号码簿精确匹配仍第一优先，不变。

验证：PS 模拟 C# 匹配逻辑 6 种格式全命中（纯 8 位/多号码首个/多号码末个/手机分组空格/号码+姓名/区号空格）；编译 0 警告 0 错误；eams-api 重启生效。

## 13. 来电页三期：客户组单据 + 本月全量/补足 10 张（2026-11-19）

需求（用户）：近期发货单和销售订单取**所有关联客户**的单据、按日期降序显示；**本月所有单据，单据数量小于 10 条的按日期降序显示最后 10 条**。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 单据范围扩为客户组（服务层） | codes = 主客户 + 全部关联客户（同联系人 cCusPerson，去重）；联系人空=仅主客户 |
| 2 | 仓储 `GetRecentOrdersAsync` / `GetRecentDispatchesAsync` 重写 | SQL：`cCusCode IN @Codes`（Dapper 展开）+ CTE `ROW_NUMBER() OVER (ORDER BY 日期 DESC)`（**按单计数**，行级展开明细不影响）+ `WHERE 日期 >= @MonthStart OR Rn <= 10`——"本月全量；本月不足 10 张按日期降序补足至 10 张"（本月日期必然最新，两条件等价于本月全量 ∪ 全量日期前 10）；TOP 500 安全上限；整体日期降序 |
| 3 | 前端加客户名称列 | 多客户单据后发货单/订单表加"客户"列（dlCusName/soCusName，SQL 本已选出，仅前端展示） |

接口签名：`GetRecent*Async(string cusCode, int limit)` → `GetRecent*Async(IEnumerable<string> cusCodes)`（"最多 20 条"上限废弃，改"本月全量/补足 10 张"）。编译 0 警告 0 错误 + vue-tsc 通过，eams-api 重启生效。

## 14. 来电页四期：列表可折叠 + 以往来电信息 + 最近来电默认显示（2026-11-20）

需求（用户）：① 近期发货单/销售订单列表可折叠 ② 来电备注区增加"查询以往来电信息"且整区可折叠 ③ 来电备注默认显示最后一次来电信息（来电时间、来电号码、接听人）及备注。

| # | 变更 | 说明 |
|---|---|---|
| 1 | 前端可折叠 | 发货单/订单 → `el-collapse`（两个 item，**默认展开**，标题带行数）；来电备注区 → `el-collapse`（**默认收起**） |
| 2 | 最近来电默认显示（主端点返回） | `PhoneCallResult` 加 `LastCall`：该号码最近一条 `phone.ring` 事件（来电时间/号码/分机/**工号**/结果/时长）+ `phone_call_note.event_id` 关联的最近一条备注；来电备注区顶部 `el-descriptions` 显示 |
| 3 | 以往来电端点 | `GET /api/notify/phone-call/history?phone=&limit=`（默认 30、上限 100）：`phone.ring` + `phone.outbound` 事件新→旧，含方向/号码/接听人（分机+工号）/结果/时长/是否有录音 |
| 4 | 号码匹配规则 | 外线号（≥8 位）= 号码数字串**包含**尾 8 位（PG `regexp_replace` 提数字 + `position`）；内部号（<8 位）= `extid` **精确**匹配（查该分机相关来电，避免 "91" 误命中手机号中间位）；工号 = LEFT JOIN `notify_route_extension.target_user` |
| 5 | 前端以往来电子区 | "查询"按钮触发（不自动加载、换号查询时清空），最多 30 条；事件时间 TIMESTAMPTZ → `new Date(v).toLocaleString('zh-CN')` 本地时间显示 |

备注与事件关联沿用现有 `phone_call_note.event_id`（30 分钟窗口自动关联，历史数据为空的显示"未找到来电记录"不报错）。编译 0 警告 0 错误 + vue-tsc 通过，eams-api 重启生效。
