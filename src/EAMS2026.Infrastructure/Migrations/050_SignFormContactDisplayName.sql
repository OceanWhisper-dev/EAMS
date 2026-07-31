-- ============================================
-- 050_SignFormContactDisplayName.sql
-- 联系人映射表增加显示名称字段（支持手动输入的非员工条目）
-- ============================================

ALTER TABLE oa_sign_form_contact_mapping ADD COLUMN IF NOT EXISTS display_name VARCHAR(100) NOT NULL DEFAULT '';
ALTER TABLE oa_sign_form_contact_mapping ADD COLUMN IF NOT EXISTS department VARCHAR(100) NOT NULL DEFAULT '';

-- 允许 employee_id=0 表示非员工手动条目
ALTER TABLE oa_sign_form_contact_mapping DROP CONSTRAINT IF EXISTS oa_sign_form_contact_mapping_employee_id_contact_type_key;
CREATE UNIQUE INDEX IF NOT EXISTS idx_oa_sign_contact_map_unique 
    ON oa_sign_form_contact_mapping(COALESCE(NULLIF(employee_id, 0), -1), contact_type);
