# 04 操作册 · EAMS.Notifier 通知/告警框架

> 面向日常运维/实施人员。全部操作无需重启 EAMS 或 ERP；标注"需重启"的操作见对应节的生效方式。

## 1. 服务启停与状态

### 1.1 中间件（lxc131，root）

```bash
systemctl status eams-notifier          # 状态
systemctl restart eams-notifier         # 重启（客户端自动重连，事件不丢）
systemctl stop eams-notifier            # 停止（事件留各自 pending，恢复后补推）
journalctl -u eams-notifier -f          # 实时日志
journalctl -u eams-notifier --since "1 hour ago" --no-pager
```

### 1.2 Windows 客户端（员工机，管理员）

```powershell
Get-Service EAMS.NotifyAgent
Restart-Service EAMS.NotifyAgent
# 托盘进程：被结束后由服务 TrayGuard 10s 内在当前用户会话自动拉起，一般无需手工重开
# 服务日志：事件查看器 → Windows 日志 → 应用程序 → 筛选来源 EAMS.NotifyAgent
```

### 1.3 编辑服务配置（托盘菜单，日常首选）

右键托盘图标 → **编辑服务配置**：

1. 修改六项：中间件地址 / 连接令牌 / 机器名 / 分机号 / 工号 / 管道名；
2. **测试连接**：真实注册握手（验证地址可达 + 令牌一致，不占用真实会话索引，失败不弹框）；
3. **保存并重启服务**：写安装目录 `appsettings.json`，弹出 UAC 确认（重启服务需管理员权限）；服务重启后管道自动重连，其余无需操作。

UAC 提示被取消时：配置已保存，但需手工重启服务（`Restart-Service EAMS.NotifyAgent`）才生效。

### 1.4 连接状态速查（PG）

```sql
-- 当前在线客户端（近 60s 有注册 = 粗略在线；精确以中间件内存为准，看日志）
SELECT target_type, target_value, count(*), max(delivered_at) AS last_push
FROM notify_delivery WHERE status IN ('delivered','acked')
GROUP BY 1,2 ORDER BY 3 DESC;
```

## 2. 事件查询与追溯（PG，只读）

```sql
-- 1) 最近事件流水
SELECT id, type, priority, route_key, title, created_at
FROM notify_event ORDER BY id DESC LIMIT 50;

-- 2) 某事件的送达明细（谁收到/谁已读/谁失败）
SELECT e.title, d.target_type, d.target_value, d.channel, d.status, d.fail_reason,
       d.delivered_at, d.acked_at
FROM notify_delivery d JOIN notify_event e ON e.id = d.event_id
WHERE e.id = 123;

-- 3) 投递失败清单（补推排查入口）
SELECT * FROM notify_delivery WHERE status = 'failed' ORDER BY id DESC LIMIT 50;

-- 4) 仍 pending 的积压（目标长期不在线）
SELECT d.*, e.title FROM notify_delivery d JOIN notify_event e ON e.id = d.event_id
WHERE d.status = 'pending' ORDER BY d.id;

-- 5) 幂等核验：同一单据是否重复触发
SELECT type, source_ref, count(*) FROM notify_event
WHERE type = 'erp.bill.modified-after-print'
GROUP BY 1,2 HAVING count(*) > 1;   -- 期望恒为空
```

## 3. 路由配置日常操作（改表即生效，无需重启）

```sql
-- 新员工分机绑定（功能一·来电弹窗）
INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled)
VALUES ('95', 'PC-010', '1010', TRUE);

-- 分机换人/换机
UPDATE notify_route_extension SET machine_name='PC-011', target_user='1011' WHERE extension='95';

-- 停用某分机（不再弹屏，保留配置）
UPDATE notify_route_extension SET enabled = FALSE WHERE extension='95';

-- 调整告警接收人（功能二·单据告警；直接改工号串，或 route_target_type='role' 配角色）
UPDATE notify_route_event SET route_target_value='1001,1003,1007'
WHERE event_type='erp.bill.modified-after-print' AND bill_type IS NULL;

-- 给工号补渠道地址（未来接邮件/微信时使用）
INSERT INTO notify_user_channel (user_code, channel, channel_address, enabled)
VALUES ('1001', 'email', 'zhang@xxx.com', TRUE);
```

排错助手——事件"未路由"：

```sql
-- 事件落库了但没人收到 → 大概率无路由命中；核对 route_key 与配置表
SELECT * FROM notify_event WHERE id = 123;          -- 看 type / route_key
SELECT * FROM notify_route_extension WHERE extension = '<route_key>';
SELECT * FROM notify_route_event  WHERE event_type = '<type>';
```

## 4. 告警标记与忽略

- 框架层无"忽略"功能（旧工具的本地 SQLite 忽略机制不沿用）；
- 收到误报/已知告警的处理路径：**改路由**（把不相关人移出 notify_route_event）或**修源**（确认该单据是否真的打印后修改）；
- 事件保留期默认 30 天（RetentionDays），到期自动清理（见 05-maintenance.md 4.1），无需手工删除。

## 5. 来电查询页操作（功能一·来电）

- 入口：员工机弹窗点击 → EAMS `/phone/call?phone=<号码>`；也可登录 EAMS 后从菜单"来电信息"手动输入号码查询；
- 匹配规则：U8 Customer 的 cCusPhone / cCusHand **尾 8 位**匹配（区号/连字符自动兼容）；未匹配时页面提示；
- 接口：`GET /api/notify/phone-call?phone=xxx`（登录即可，无需权限点）。

## 6. 新增事件源操作手册（以"采购入库超时未审核"为例）

1. **定义常量**：`EAMS.Notifier.Contracts` 新增该功能的事件类型常量类（参照 `PhoneEventTypes` / `BillAlertEventTypes`），如 `BillPendingTooLong = "erp.bill.pending-too-long"`；
2. **写适配器**：新建功能目录 `src/EAMS.Notifier/Features/<功能名>/`，其中放 `XXXAdapter : BackgroundService`（参照 DispatchPollAdapter：只读轮询 → 产出 NotifyEvent → `_dispatcher.DispatchAsync`）；同批次多条时用游标模式（若源表有自增主键）或时间窗模式；
3. **注册**：`EAMS.Notifier/Program.cs` 按功能分组注册（Configure<Options> + AddHostedService）+ appsettings.example.json 同步配置节；
4. **路由配置**：`notify_route_event` 插入该 Type 的接收人与渠道；
5. **发布**：deploy-lxc131-notifier.ps1；
6. **验收**：制造一条测试数据 → `notify_event` 有记录 → 目标端弹窗。

不动的东西：核心组件（网关/路由器/分发器/暂存）、契约、客户端、EAMS 侧。

## 7. 渠道扩展操作（P6+，按需）

以 ntfy 移动推送为例（设计 13.3）：

1. lxc131 部署 ntfy 二进制（独立端口）；
2. 实现 `MobilePushSink`（HTTP POST 到 ntfy 发布 API，priority 映射 info→3/warn→4/alert→5，ClickUrl 透传 click）；
3. `notify_user_channel` 给员工补 `mobile` 渠道地址（ntfy topic）；
4. `notify_route_event.channels` 加 `mobile`（可配 `min_priority='alert'` 只推重要告警）。

企微/邮件/短信同理，各自 Sink 一次实现，之后全部由配置表驱动。
