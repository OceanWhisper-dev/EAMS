-- ============================================
-- 053_CleanupContentTemplates.sql
-- 清理已删除的内容模板残留数据
-- 配合前端代码删除内容模板功能后的数据库清理
-- ============================================

-- 1. 清理 oa_print_template.content_html 中的 {{_contentTemplateHtml}} 占位符
UPDATE oa_print_template
SET content_html = REPLACE(content_html, '{{_contentTemplateHtml}}', ''),
    updated_at = NOW()
WHERE content_html LIKE '%{{_contentTemplateHtml}}%';

-- 2. 清理 oa_sign_form.content_data 中的 _activeContentTemplates 字段
UPDATE oa_sign_form
SET content_data = content_data #- '{_activeContentTemplates}',
    updated_at = NOW()
WHERE content_data ? '_activeContentTemplates';

-- 3. 清理 oa_sign_form_template.layout_config 中的 contentTemplates 字段
UPDATE oa_sign_form_template
SET layout_config = layout_config #- '{contentTemplates}',
    updated_at = NOW()
WHERE layout_config ? 'contentTemplates';