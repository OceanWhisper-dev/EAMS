-- Attendance 模块 Schema（合并整理，可重复执行）
-- ============================================================
-- 002_AttendanceSchema.sql（合并自 008 + 009 + 010a + 014 + 018）
-- 考勤管理模块 DDL — 含 HWATT 和钉钉同步表
-- 说明：本文件为合并后的最终形态，建表即包含所有列，
--       跳过中间 ALTER TABLE 步骤。废弃表 hwatt_sync_logs、
--       dingtalk_sync_logs 不再创建（已标记 _obsolete_）。
-- 合并来源：008_AttendanceTables + 009_HwattSyncTables
--          + 010_AlterAttendanceEmployees + 014_DingTalkSyncTables
--          + 018_AddFeeToAttendanceRecords
-- ============================================================

-- ============================================================
-- 1. 考勤员工表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_employees (
    id                  BIGSERIAL   PRIMARY KEY,
    employee_id         BIGINT      NOT NULL,
    employee_name       VARCHAR(100) NOT NULL,
    source              VARCHAR(20) DEFAULT 'hwatt',
    hwatt_employee_id   BIGINT,
    system_employee_id  BIGINT,
    is_deleted          BOOLEAN     DEFAULT FALSE,
    created_at          TIMESTAMP   DEFAULT NOW(),
    created_by          BIGINT,
    updated_at          TIMESTAMP   DEFAULT NOW(),
    updated_by          BIGINT
);

CREATE INDEX IF NOT EXISTS idx_attendance_employees_source ON attendance_employees(source);
CREATE INDEX IF NOT EXISTS idx_attendance_employees_system_employee_id ON attendance_employees(system_employee_id);

COMMENT ON TABLE attendance_employees IS '考勤员工表';
COMMENT ON COLUMN attendance_employees.source IS '数据来源: hwatt=考勤机, dingtalk=钉钉';
COMMENT ON COLUMN attendance_employees.hwatt_employee_id IS 'HWATT系统员工ID(仅source=hwatt时有值)';
COMMENT ON COLUMN attendance_employees.system_employee_id IS '关联系统员工表(sys_employees.id)，NULL表示未匹配';

-- ============================================================
-- 2. 考勤日类型表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_day_types (
    id                  BIGSERIAL   PRIMARY KEY,
    day_type_name       VARCHAR(50) NOT NULL,
    day_type_caption    VARCHAR(50),
    is_deleted          BOOLEAN     DEFAULT FALSE,
    created_at          TIMESTAMP   DEFAULT NOW(),
    created_by          BIGINT,
    updated_at          TIMESTAMP   DEFAULT NOW(),
    updated_by          BIGINT
);

COMMENT ON TABLE attendance_day_types IS '考勤日类型表';

-- ============================================================
-- 3. 排班类别表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_scheme_classes (
    id                  BIGSERIAL   PRIMARY KEY,
    class_name          VARCHAR(100) NOT NULL,
    periods             INTEGER,
    class_description   VARCHAR(500),
    class_periods       INTEGER,
    is_deleted          BOOLEAN     DEFAULT FALSE,
    created_at          TIMESTAMP   DEFAULT NOW(),
    created_by          BIGINT,
    updated_at          TIMESTAMP   DEFAULT NOW(),
    updated_by          BIGINT
);

COMMENT ON TABLE attendance_scheme_classes IS '排班类别表';

-- ============================================================
-- 4. 计划标准时间表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_plan_times (
    id              BIGSERIAL       PRIMARY KEY,
    plan_name       VARCHAR(100)    NOT NULL,
    day_type_id     BIGINT          NOT NULL,
    description     VARCHAR(500),
    b_time          TIME            NOT NULL,
    e_time          TIME            NOT NULL,
    is_deleted      BOOLEAN         DEFAULT FALSE,
    created_at      TIMESTAMP       DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP       DEFAULT NOW(),
    updated_by      BIGINT
);

COMMENT ON TABLE attendance_plan_times IS '计划标准时间表';

-- ============================================================
-- 5. 排班与计划关联表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_plan_ref_classes (
    id              BIGSERIAL   PRIMARY KEY,
    class_id        BIGINT      NOT NULL,
    plan_id         BIGINT      NOT NULL,
    period_no       INTEGER,
    is_deleted      BOOLEAN     DEFAULT FALSE,
    created_at      TIMESTAMP   DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP   DEFAULT NOW(),
    updated_by      BIGINT
);

COMMENT ON TABLE attendance_plan_ref_classes IS '排班与计划关联表';

-- ============================================================
-- 6. 员工关联排班表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_employee_ref_scheme_classes (
    id              BIGSERIAL   PRIMARY KEY,
    employee_id     BIGINT      NOT NULL,
    class_id        BIGINT      NOT NULL,
    period_no       INTEGER,
    eff_date        DATE        NOT NULL,
    exp_date        DATE,
    is_deleted      BOOLEAN     DEFAULT FALSE,
    created_at      TIMESTAMP   DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP   DEFAULT NOW(),
    updated_by      BIGINT
);

COMMENT ON TABLE attendance_employee_ref_scheme_classes IS '员工关联排班表';

-- ============================================================
-- 7. 考勤记录表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_records (
    id              BIGSERIAL       PRIMARY KEY,
    employee_id     BIGINT          NOT NULL,
    period_no       INTEGER         DEFAULT 0,
    s_date          DATE            NOT NULL,
    b_att_time      TIME,
    e_att_time      TIME,
    b_offset        INTEGER,
    e_offset        INTEGER,
    b_offset_fee    DECIMAL(10, 2),
    e_offset_fee    DECIMAL(10, 2),
    b_time          TIME,
    e_time          TIME,
    day_type_id     BIGINT,
    plan_id         BIGINT,
    class_id        BIGINT,
    fee             DECIMAL(10, 2),
    is_deleted      BOOLEAN         DEFAULT FALSE,
    created_at      TIMESTAMP       DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP       DEFAULT NOW(),
    updated_by      BIGINT
);

-- M10 修复：删除冗余索引 idx_attendance_records_employee_id（被下方 (employee_id, s_date) 复合索引前缀覆盖）
CREATE INDEX IF NOT EXISTS idx_attendance_records_s_date ON attendance_records(s_date);
CREATE INDEX IF NOT EXISTS idx_attendance_records_employee_date ON attendance_records(employee_id, s_date);

COMMENT ON TABLE attendance_records IS '考勤记录表';
COMMENT ON COLUMN attendance_records.fee IS '费用';

-- ============================================================
-- 8. 考勤事件申报表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_event_declareds (
    id                  BIGSERIAL       PRIMARY KEY,
    event_description   VARCHAR(500),
    fee                 DECIMAL(10, 2),
    memo                VARCHAR(500),
    check_man           VARCHAR(50),
    manager             VARCHAR(50),
    record_id           BIGINT          NOT NULL,
    is_begin_time       BOOLEAN         DEFAULT FALSE,
    is_deleted          BOOLEAN         DEFAULT FALSE,
    created_at          TIMESTAMP       DEFAULT NOW(),
    created_by          BIGINT,
    updated_at          TIMESTAMP       DEFAULT NOW(),
    updated_by          BIGINT
);

CREATE INDEX IF NOT EXISTS idx_attendance_event_declareds_record_id ON attendance_event_declareds(record_id);

COMMENT ON TABLE attendance_event_declareds IS '考勤事件申报表';

-- ============================================================
-- 9. 节假日表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_holidays (
    id              BIGSERIAL       PRIMARY KEY,
    i_year          INTEGER         NOT NULL,
    s_date          DATE            NOT NULL,
    s_name          VARCHAR(100),
    b_time          TIME,
    e_time          TIME,
    s_description   VARCHAR(500),
    is_deleted      BOOLEAN         DEFAULT FALSE,
    created_at      TIMESTAMP       DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP       DEFAULT NOW(),
    updated_by      BIGINT
);

CREATE INDEX IF NOT EXISTS idx_attendance_holidays_s_date ON attendance_holidays(s_date);
CREATE INDEX IF NOT EXISTS idx_attendance_holidays_year ON attendance_holidays(i_year);

COMMENT ON TABLE attendance_holidays IS '节假日表';

-- ============================================================
-- 10. 费用计算规则表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_fee_calculators (
    id              BIGSERIAL           PRIMARY KEY,
    day_type_id     BIGINT              NOT NULL,
    range_a         INTEGER             NOT NULL,
    range_b         INTEGER             NOT NULL,
    range_price     DECIMAL(10, 2)      NOT NULL,
    is_deleted      BOOLEAN             DEFAULT FALSE,
    created_at      TIMESTAMP           DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMP           DEFAULT NOW(),
    updated_by      BIGINT
);

COMMENT ON TABLE attendance_fee_calculators IS '费用计算规则表';

-- ============================================================
-- 11. HWATT 员工缓存表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_hwatt_employees (
    id              BIGSERIAL       PRIMARY KEY,
    employee_id     BIGINT          NOT NULL UNIQUE,
    employee_name   VARCHAR(100)    NOT NULL,
    status          INTEGER         DEFAULT 1,
    created_at      TIMESTAMP       DEFAULT NOW(),
    synced_at       TIMESTAMP       DEFAULT NOW(),
    is_deleted      BOOLEAN         DEFAULT FALSE,
    created_by      BIGINT,
    updated_at      TIMESTAMP       DEFAULT NOW(),
    updated_by      BIGINT
);

-- M10 修复：删除冗余索引 idx_attendance_hwatt_employees_employee_id（employee_id 已有 UNIQUE 约束覆盖）
COMMENT ON TABLE attendance_hwatt_employees IS 'HWATT员工信息同步表';
COMMENT ON COLUMN attendance_hwatt_employees.employee_id IS 'HWATT系统员工ID';
COMMENT ON COLUMN attendance_hwatt_employees.employee_name IS '员工姓名';
COMMENT ON COLUMN attendance_hwatt_employees.status IS '状态 1=在职 0=离职';
COMMENT ON COLUMN attendance_hwatt_employees.synced_at IS '最后同步时间';

-- ============================================================
-- 12. HWATT 打卡记录缓存表
-- ============================================================
-- M12 修复：employee_id+card_time 唯一约束（仓储 ON CONFLICT 依赖，见下方 M12 兜底块）
CREATE TABLE IF NOT EXISTS attendance_hwatt_card_records (
    id              BIGSERIAL       PRIMARY KEY,
    employee_id     BIGINT          NOT NULL,
    card_time       TIMESTAMP       NOT NULL,
    card_date       DATE            GENERATED ALWAYS AS (CAST(card_time AS DATE)) STORED,
    card_type_id    INTEGER,
    dev_id          BIGINT,
    card_begin      TIME,
    card_end        TIME,
    created_at      TIMESTAMP       DEFAULT NOW(),
    synced_at       TIMESTAMP       DEFAULT NOW(),
    is_deleted      BOOLEAN         DEFAULT FALSE,
    CONSTRAINT uq_attendance_hwatt_card_records_emp_time UNIQUE (employee_id, card_time)
);

CREATE INDEX IF NOT EXISTS idx_attendance_hwatt_card_records_employee_id ON attendance_hwatt_card_records(employee_id);
CREATE INDEX IF NOT EXISTS idx_attendance_hwatt_card_records_card_date ON attendance_hwatt_card_records(card_date);
CREATE INDEX IF NOT EXISTS idx_attendance_hwatt_card_records_sync ON attendance_hwatt_card_records(employee_id, card_date);

-- ============================================================
-- M12 修复（并入 schema）：HWATT 打卡表唯一约束兜底
-- 仓储 ON CONFLICT (employee_id, card_time) 依赖唯一约束，缺约束时保存报 42P10。
-- 新库建表已内联约束；已部署库表已存在时 CREATE TABLE 不生效，
-- 此处用「去重 + DO $$ 判重补约束」幂等兜底（限定表名，避免同名约束误判）。
-- 原独立迁移 m12_card_records_unique.sql 已并入本文件（方案C 整合）。
-- ============================================================
DELETE FROM attendance_hwatt_card_records
WHERE id NOT IN (
    SELECT MIN(id)
    FROM attendance_hwatt_card_records
    GROUP BY employee_id, card_time
);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'uq_attendance_hwatt_card_records_emp_time'
          AND conrelid = 'attendance_hwatt_card_records'::regclass
    ) THEN
        ALTER TABLE attendance_hwatt_card_records
            ADD CONSTRAINT uq_attendance_hwatt_card_records_emp_time
            UNIQUE (employee_id, card_time);
    END IF;
END $$;

COMMENT ON TABLE attendance_hwatt_card_records IS 'HWATT考勤打卡记录同步表';
COMMENT ON COLUMN attendance_hwatt_card_records.employee_id IS 'HWATT系统员工ID';
COMMENT ON COLUMN attendance_hwatt_card_records.card_time IS '打卡时间';
COMMENT ON COLUMN attendance_hwatt_card_records.card_date IS '打卡日期(计算列)';
COMMENT ON COLUMN attendance_hwatt_card_records.card_type_id IS '打卡类型ID';
COMMENT ON COLUMN attendance_hwatt_card_records.dev_id IS '设备ID';

-- ============================================================
-- 13. 钉钉员工缓存表
-- ============================================================
CREATE TABLE IF NOT EXISTS attendance_dingtalk_employees (
    id                  BIGSERIAL       PRIMARY KEY,
    user_id             VARCHAR(100)    NOT NULL UNIQUE,
    user_name           VARCHAR(100)    NOT NULL,
    department_id       BIGINT,
    department_name     VARCHAR(200),
    status              INTEGER         DEFAULT 1,
    created_at          TIMESTAMP       DEFAULT NOW(),
    synced_at           TIMESTAMP       DEFAULT NOW(),
    is_deleted          BOOLEAN         DEFAULT FALSE,
    created_by          BIGINT,
    updated_at          TIMESTAMP       DEFAULT NOW(),
    updated_by          BIGINT
);

-- M10 修复：删除冗余索引 idx_attendance_dingtalk_employees_user_id（user_id 已有 UNIQUE 约束覆盖）
CREATE INDEX IF NOT EXISTS idx_attendance_dingtalk_employees_dept ON attendance_dingtalk_employees(department_id);

COMMENT ON TABLE attendance_dingtalk_employees IS '钉钉员工信息同步缓存表';
COMMENT ON COLUMN attendance_dingtalk_employees.user_id IS '钉钉用户ID';
COMMENT ON COLUMN attendance_dingtalk_employees.user_name IS '用户姓名';
COMMENT ON COLUMN attendance_dingtalk_employees.department_id IS '钉钉部门ID';
COMMENT ON COLUMN attendance_dingtalk_employees.department_name IS '部门名称';
COMMENT ON COLUMN attendance_dingtalk_employees.status IS '状态 1=在职 0=离职';
COMMENT ON COLUMN attendance_dingtalk_employees.synced_at IS '最后同步时间';

-- ============================================================
-- 14. 钉钉打卡记录缓存表
-- ============================================================
-- M12 修复：user_id+check_time 唯一约束（仓储 ON CONFLICT 依赖，见下方 M12 兜底块）
CREATE TABLE IF NOT EXISTS attendance_dingtalk_card_records (
    id                  BIGSERIAL       PRIMARY KEY,
    user_id             VARCHAR(100)    NOT NULL,
    user_name           VARCHAR(100),
    work_date           DATE            NOT NULL,
    check_time          TIMESTAMP       NOT NULL,
    check_type          VARCHAR(20),
    time_result         VARCHAR(20),
    base_check_time     TIMESTAMP,
    source_type         VARCHAR(10)     DEFAULT 'dingtalk',
    created_at          TIMESTAMP       DEFAULT NOW(),
    synced_at           TIMESTAMP       DEFAULT NOW(),
    is_deleted          BOOLEAN         DEFAULT FALSE,
    CONSTRAINT uq_attendance_dingtalk_card_records_user_time UNIQUE (user_id, check_time)
);

CREATE INDEX IF NOT EXISTS idx_attendance_dingtalk_card_records_user_id ON attendance_dingtalk_card_records(user_id);
CREATE INDEX IF NOT EXISTS idx_attendance_dingtalk_card_records_work_date ON attendance_dingtalk_card_records(work_date);
CREATE INDEX IF NOT EXISTS idx_attendance_dingtalk_card_records_sync ON attendance_dingtalk_card_records(user_id, work_date);

-- ============================================================
-- M12 修复（并入 schema）：钉钉打卡表唯一约束兜底
-- 仓储 ON CONFLICT (user_id, check_time) 依赖唯一约束，缺约束时保存报 42P10。
-- 新库建表已内联约束；已部署库表已存在时 CREATE TABLE 不生效，
-- 此处用「去重 + DO $$ 判重补约束」幂等兜底（限定表名）。
-- 原独立迁移 m12_card_records_unique.sql 已并入本文件（方案C 整合）。
-- ============================================================
DELETE FROM attendance_dingtalk_card_records
WHERE id NOT IN (
    SELECT MIN(id)
    FROM attendance_dingtalk_card_records
    GROUP BY user_id, check_time
);

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'uq_attendance_dingtalk_card_records_user_time'
          AND conrelid = 'attendance_dingtalk_card_records'::regclass
    ) THEN
        ALTER TABLE attendance_dingtalk_card_records
            ADD CONSTRAINT uq_attendance_dingtalk_card_records_user_time
            UNIQUE (user_id, check_time);
    END IF;
END $$;

COMMENT ON TABLE attendance_dingtalk_card_records IS '钉钉考勤打卡记录缓存表';
COMMENT ON COLUMN attendance_dingtalk_card_records.user_id IS '钉钉用户ID';
COMMENT ON COLUMN attendance_dingtalk_card_records.user_name IS '用户姓名';
COMMENT ON COLUMN attendance_dingtalk_card_records.work_date IS '考勤日期';
COMMENT ON COLUMN attendance_dingtalk_card_records.check_time IS '实际打卡时间';
COMMENT ON COLUMN attendance_dingtalk_card_records.check_type IS '打卡类型: OnDuty=上班 OffDuty=下班';
COMMENT ON COLUMN attendance_dingtalk_card_records.time_result IS '打卡结果: Normal=正常 Early=早退 Late=迟到 NotSigned=未打卡';
COMMENT ON COLUMN attendance_dingtalk_card_records.base_check_time IS '基线打卡时间(应打卡时间)';
COMMENT ON COLUMN attendance_dingtalk_card_records.source_type IS '数据来源';

-- ============================================================
-- 15. 考勤报表视图
-- ============================================================
CREATE OR REPLACE VIEW v_attendance_report AS
SELECT 
    r.id AS record_id,
    r.employee_id,
    ae.employee_name,
    r.s_date,
    pt.description,
    r.b_att_time,
    r.b_offset,
    r.e_att_time,
    r.e_offset,
    r.b_offset_fee,
    r.e_offset_fee,
    (SELECT string_agg(
        CASE WHEN ed.is_begin_time THEN '早:' || ed.event_description ELSE '晚:' || ed.event_description END,
        ';' ORDER BY ed.is_begin_time
    ) FROM attendance_event_declareds ed WHERE ed.record_id = r.id AND ed.is_deleted = FALSE) AS event,
    (SELECT MAX(ed.fee) FROM attendance_event_declareds ed WHERE ed.record_id = r.id AND ed.fee > 0 AND ed.is_deleted = FALSE) AS fee
FROM attendance_records r
LEFT JOIN attendance_plan_times pt ON r.plan_id = pt.id
LEFT JOIN attendance_employees ae ON r.employee_id = ae.employee_id
WHERE r.is_deleted = FALSE;