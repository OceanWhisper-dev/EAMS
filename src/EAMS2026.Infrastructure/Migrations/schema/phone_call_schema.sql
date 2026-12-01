-- =============================================================
-- phone_call_schema.sql — 来电聚合页扩展：号码簿 + 来电备注
-- DB: eams2026 (PG 主库)；幂等，可重复执行
-- 背景：客户档案电话可能未及时更新，来电号码↔客户 用独立号码簿维护（多对多）；
--       来电页需记录本次来电的摘要/备注。
-- =============================================================

-- 号码簿：来电号码 ↔ U8 客户档案（多行 = 多对多；phone 存归一化号码）
CREATE TABLE IF NOT EXISTS phone_directory (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    phone         VARCHAR(32)  NOT NULL,
    cus_code      VARCHAR(30)  NOT NULL,
    cus_name      VARCHAR(200),
    cus_abb_name  VARCHAR(30),
    cus_person    VARCHAR(50),
    remark        VARCHAR(500),
    created_by    BIGINT,
    created_at    TIMESTAMP NOT NULL DEFAULT now(),
    updated_at    TIMESTAMP NOT NULL DEFAULT now(),
    CONSTRAINT uk_phone_directory UNIQUE (phone, cus_code)
);
CREATE INDEX IF NOT EXISTS idx_phone_directory_phone ON phone_directory (phone);

COMMENT ON TABLE  phone_directory IS '来电号码簿：来电号码↔U8客户档案（多行多对多，phone 归一化存储）';
COMMENT ON COLUMN phone_directory.cus_person IS '绑定时的客户联系人快照（Customer.cCusPerson，空=独立客户）';

-- 来电备注：本次来电的摘要/备注
CREATE TABLE IF NOT EXISTS phone_call_note (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    phone         VARCHAR(32)  NOT NULL,
    cus_code      VARCHAR(30),
    cus_name      VARCHAR(200),
    call_time     TIMESTAMP,
    event_id      BIGINT,
    summary       VARCHAR(1000),
    note          VARCHAR(1000),
    created_by    BIGINT,
    created_at    TIMESTAMP NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_phone_call_note_phone ON phone_call_note (phone);

COMMENT ON TABLE  phone_call_note IS '来电备注：来电摘要/备注（event_id 自动关联 30 分钟窗口内来电事件）';
COMMENT ON COLUMN phone_call_note.event_id IS 'notify_event.id（phone.* 事件，30 分钟窗口自动关联，可空）';
