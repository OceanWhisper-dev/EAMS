-- ============================================
-- 057_AddSignFormDateColumn.sql
-- 签呈表增加 form_date 列，用于业务日期查询和排序
-- ============================================

-- 1. 增加业务日期列
ALTER TABLE oa_sign_form ADD COLUMN IF NOT EXISTS form_date DATE;

COMMENT ON COLUMN oa_sign_form.form_date IS '业务日期（取自content_data->>date）';

-- 2. 从现有 content_data 回填数据
UPDATE oa_sign_form
SET form_date = (content_data::jsonb->>'date')::DATE
WHERE (content_data::jsonb->>'date') IS NOT NULL
  AND (content_data::jsonb->>'date') != ''
  AND form_date IS NULL;

-- 3. 添加索引
CREATE INDEX IF NOT EXISTS idx_oa_sign_form_form_date ON oa_sign_form(form_date DESC);
