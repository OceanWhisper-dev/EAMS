-- ============================================
-- 051_SignFormBasicTemplate.sql
-- 唯一启用模板：基础模板（禁用其他模板和打印模板）
-- 字段配置改为 form-create 规则格式，匹配签呈 DEMO HTML 布局
-- ============================================

-- 禁用所有打印模板
UPDATE oa_print_template SET is_enabled = FALSE, updated_at = NOW();

-- 禁用其他签呈模板，只启用基础模板
UPDATE oa_sign_form_template SET is_enabled = FALSE, is_system = FALSE, updated_at = NOW()
WHERE template_code != 'basic';

-- 确保基础模板存在并启用
INSERT INTO oa_sign_form_template (template_code, template_name, category, fields_config, layout_config,
                                    erp_read_config, erp_write_config, is_system, version, is_enabled, created_at, updated_at)
SELECT 'basic', '基础模板', 'other',
    '[
        {"type":"input","field":"receiver","title":"TO","props":{"placeholder":"收件人"}},
        {"type":"input","field":"attender","title":"ATT","props":{"placeholder":"经办人"}},
        {"type":"input","field":"ccList","title":"CC","props":{"placeholder":"抄送人"}},
        {"type":"input","field":"tel","title":"Tel","props":{"disabled":true,"placeholder":"0531-88888888"}},
        {"type":"input","field":"date","title":"Date","props":{"disabled":true}},
        {"type":"input","field":"page","title":"Page","props":{"disabled":true}},
        {"type":"input","field":"customerInfo","title":"客户信息","props":{"placeholder":"请填写客户信息"}},
        {"type":"input","field":"reasonType","title":"提案原因","props":{"placeholder":"输入提案原因"}},
        {"type":"textarea","field":"reasonDesc","title":"提案内容","props":{"placeholder":"输入提案内容"}},
        {"type":"select","field":"brandContinued","title":"品牌是否延续","options":[{"label":"是","value":"是"},{"label":"否","value":"否"}]},
        {"type":"input","field":"brandLastDate","title":"上次进货时间(品牌)","props":{"placeholder":"YYYY.M.D"}},
        {"type":"input","field":"brandDiff","title":"品牌差异","props":{"placeholder":"输入差异说明"}},
        {"type":"select","field":"priceContinued","title":"价格是否延续","options":[{"label":"是","value":"是"},{"label":"否","value":"否"}]},
        {"type":"input","field":"priceLastDate","title":"上次进货时间(价格)","props":{"placeholder":"YYYY.M.D"}},
        {"type":"input","field":"priceDiff","title":"价格差异","props":{"placeholder":"输入差异说明"}}
    ]'::jsonb,
    '{}'::jsonb,
    '{}'::jsonb,
    '{}'::jsonb,
    TRUE, 2, TRUE, NOW(), NOW()
ON CONFLICT (template_code) DO UPDATE SET
    template_name = EXCLUDED.template_name,
    fields_config = EXCLUDED.fields_config,
    is_enabled = TRUE,
    version = oa_sign_form_template.version + 1,
    updated_at = NOW();
