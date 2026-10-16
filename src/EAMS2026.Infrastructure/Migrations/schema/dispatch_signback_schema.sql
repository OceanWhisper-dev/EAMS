-- ============================================================
-- 发货签回模块 schema：送货人字典表（本库 PostgreSQL）
-- 迁移自原 WinForms appdata.LogisticsOperator（appdata 不纳入，本地维护）
-- 说明: is_sender=TRUE 的成员供派工下拉选择；由管理员在系统维护
-- ============================================================

CREATE TABLE IF NOT EXISTS erp_dispatch_operator (
    id              SERIAL PRIMARY KEY,
    operator_code   VARCHAR(50)  NOT NULL UNIQUE,
    operator_name   VARCHAR(100) NOT NULL,
    operator_phone  VARCHAR(50),
    is_sender       BOOLEAN      NOT NULL DEFAULT TRUE,
    is_warehouse_manager BOOLEAN NOT NULL DEFAULT FALSE,
    is_payee        BOOLEAN      NOT NULL DEFAULT FALSE,
    order_index     SMALLINT,
    is_deleted      BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE erp_dispatch_operator IS '发货签回送货人字典（替代原 WinForms appdata.LogisticsOperator）';
COMMENT ON COLUMN erp_dispatch_operator.operator_code IS '操作员编码';
COMMENT ON COLUMN erp_dispatch_operator.operator_name IS '操作员姓名（送货人）';
COMMENT ON COLUMN erp_dispatch_operator.is_sender IS '是否送货人（TRUE 时出现在派工下拉）';
COMMENT ON COLUMN erp_dispatch_operator.order_index IS '显示排序';
