-- =============================================================
-- EAMS2026 通知/告警框架 schema（docs/01-developer/16-notify-framework-design.md）
-- 模块：EAMS.Notifier（P1）
-- 约定：幂等可重跑；owner 保持 eams_user
-- =============================================================

-- ---------- 5.2 事件暂存 ----------
CREATE TABLE IF NOT EXISTS notify_event (
    id          BIGSERIAL PRIMARY KEY,
    type        VARCHAR(50)  NOT NULL,
    priority    VARCHAR(10)  NOT NULL DEFAULT 'info',   -- info/warn/alert
    route_key   VARCHAR(100),
    title       VARCHAR(200) NOT NULL,
    body        VARCHAR(1000),
    click_url   VARCHAR(500),
    payload     JSONB,
    source_ref  VARCHAR(100),                            -- 源端引用，幂等键
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT uq_notify_event_ref UNIQUE (type, source_ref)
);
CREATE INDEX IF NOT EXISTS ix_notify_event_created ON notify_event (created_at DESC);
CREATE INDEX IF NOT EXISTS ix_notify_event_type ON notify_event (type);

-- ---------- 5.2 送达回执（事件 × 目标 × 渠道 一行） ----------
CREATE TABLE IF NOT EXISTS notify_delivery (
    id           BIGSERIAL PRIMARY KEY,
    event_id     BIGINT       NOT NULL REFERENCES notify_event(id),
    target_type  VARCHAR(10)  NOT NULL,                  -- machine/user
    target_value VARCHAR(100) NOT NULL,                  -- 机器名 或 工号
    channel      VARCHAR(20)  NOT NULL DEFAULT 'windows',-- windows/web/mobile/wechat/email/sms
    status       VARCHAR(10)  NOT NULL DEFAULT 'pending',-- pending/delivered/acked/failed
    fail_reason  VARCHAR(500),
    retry_count  INT          NOT NULL DEFAULT 0,
    delivered_at TIMESTAMPTZ,
    acked_at     TIMESTAMPTZ,
    CONSTRAINT uq_notify_delivery UNIQUE (event_id, target_type, target_value, channel)
);
CREATE INDEX IF NOT EXISTS ix_notify_delivery_pending
    ON notify_delivery (target_type, target_value) WHERE status = 'pending';

-- ---------- 4.2 路由：分机 → 机器/工号 ----------
CREATE TABLE IF NOT EXISTS notify_route_extension (
    extension    VARCHAR(20)  PRIMARY KEY,
    machine_name VARCHAR(100),
    target_user  VARCHAR(50),
    enabled      BOOLEAN      NOT NULL DEFAULT TRUE
);

-- ---------- 4.2 路由：事件类型(+单据类型) → 接收者 + 渠道 ----------
CREATE TABLE IF NOT EXISTS notify_route_event (
    id                BIGSERIAL PRIMARY KEY,
    event_type        VARCHAR(50)  NOT NULL,
    bill_type         VARCHAR(50),                     -- 可空=全部
    route_target_type VARCHAR(10)  NOT NULL,           -- user/role
    route_target_value VARCHAR(500) NOT NULL,          -- 工号或角色编码，逗号分隔
    channels          VARCHAR(200),                     -- 逗号分隔；空=默认 windows
    min_priority      VARCHAR(10),                      -- 可空=不限
    enabled           BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_notify_route_event UNIQUE (event_type, bill_type, route_target_type, route_target_value)
);

-- ---------- 4.4 用户 → 各渠道投递地址 ----------
CREATE TABLE IF NOT EXISTS notify_user_channel (
    user_code       VARCHAR(50)  NOT NULL,
    channel         VARCHAR(20)  NOT NULL,              -- windows/web/mobile/wechat/email/sms
    channel_address VARCHAR(200) NOT NULL,              -- 机器名/用户标识/设备Token/企微userid/邮箱/手机号
    enabled         BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_notify_user_channel UNIQUE (user_code, channel)
);

-- ---------- 4.5 单据修改记录（功能二：字段级 diff 采集，前端按单据聚合展示） ----------
-- 每次"打印后数据修改"告警产生一组记录（表头三字段 + 明细逐存货比对），
-- 随 notify_event 级联删除（30 天清理规则天然生效）。
CREATE TABLE IF NOT EXISTS notify_bill_modlog (
    id          BIGSERIAL PRIMARY KEY,
    event_id    BIGINT NOT NULL REFERENCES notify_event(id) ON DELETE CASCADE,
    bill_code   VARCHAR(60) NOT NULL,
    dlid        BIGINT NOT NULL,
    mod_time    TIMESTAMP,                              -- U8 dModifySystime（该次修改时间）
    modifier    VARCHAR(60),                            -- U8 cmodifier（修改人）
    field_scope VARCHAR(20) NOT NULL,                   -- detail / header
    field_key   VARCHAR(60) NOT NULL,                   -- inv_qty / inv_price / cus_code / memo / ship_addr / line_count / inv_add / inv_del
    field_label VARCHAR(60) NOT NULL,                   -- 人话（存货 0554018-数量）
    old_value   TEXT NOT NULL DEFAULT '',
    new_value   TEXT NOT NULL DEFAULT '',
    created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 幂等去重（写入端已把 NULL 归一为 ''，表达式唯一索引防同一变更重复记录）
CREATE UNIQUE INDEX IF NOT EXISTS uq_notify_bill_modlog
    ON notify_bill_modlog (event_id, field_scope, field_key, field_label, old_value, new_value);
CREATE INDEX IF NOT EXISTS ix_notify_bill_modlog_code ON notify_bill_modlog(bill_code);
CREATE INDEX IF NOT EXISTS ix_notify_bill_modlog_event ON notify_bill_modlog(event_id);

-- ---------- 4.6 内部来电号码清单（分机互打/同事来电：仅气泡提示，不弹客户信息页） ----------
-- 管理页 /notify/routes「内部来电号码」tab 维护；中间件缓存 60s TTL 自动重读。
-- 判定：来电号码与本表 enabled 号码完整匹配 → 内部来电（Title/Body 用 description，ClickUrl 置空）。
CREATE TABLE IF NOT EXISTS notify_internal_call_rule (
    id           BIGSERIAL PRIMARY KEY,
    number_value VARCHAR(50) NOT NULL,              -- 完整号码：内部分机（91/93…）或同事外线（85518…）
    description  VARCHAR(200),                      -- 气泡提示描述（如"前台"、"张三"）
    enabled      BOOLEAN NOT NULL DEFAULT TRUE,
    created_by   VARCHAR(60),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ix_notify_internal_call_rule_number ON notify_internal_call_rule(number_value);
