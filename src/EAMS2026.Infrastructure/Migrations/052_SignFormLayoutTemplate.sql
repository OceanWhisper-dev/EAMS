-- ============================================
-- 052_SignFormLayoutTemplate.sql
-- 增加 layout_html / layout_css 字段，支持运行时编译的 Vue 模板
-- ============================================

ALTER TABLE oa_sign_form_template
  ADD COLUMN IF NOT EXISTS layout_html TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS layout_css  TEXT DEFAULT NULL;
