-- ============================================
-- 046_SignFormContactMapping.sql
-- 签呈 TO/ATT/CC 员工映射表
-- 定义哪些员工出现在 TO/ATT/CC 下拉框中
-- ============================================

CREATE TABLE IF NOT EXISTS oa_sign_form_contact_mapping (
    id BIGSERIAL PRIMARY KEY,
    employee_id BIGINT NOT NULL,
    contact_type VARCHAR(30) NOT NULL CHECK (contact_type IN ('receiver', 'attender', 'cc')),
    sort_order INT NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE(employee_id, contact_type)
);

COMMENT ON TABLE oa_sign_form_contact_mapping IS '签呈联系人映射（员工→TO/ATT/CC）';
COMMENT ON COLUMN oa_sign_form_contact_mapping.employee_id IS '员工ID（关联 Employees 表）';
COMMENT ON COLUMN oa_sign_form_contact_mapping.contact_type IS '联系人类型: receiver=TO, attender=ATT, cc=CC';

CREATE INDEX IF NOT EXISTS idx_oa_sign_contact_map_type ON oa_sign_form_contact_mapping(contact_type);
CREATE INDEX IF NOT EXISTS idx_oa_sign_contact_map_employee ON oa_sign_form_contact_mapping(employee_id);
