-- ============================================
-- 048_SignFormCompanyCode.sql
-- 签呈编码自动生成函数
-- 规则: {attender}J/W YYYYMMDDnn
-- ============================================

CREATE OR REPLACE FUNCTION generate_oa_company_code(p_attender TEXT, p_region TEXT)
RETURNS TEXT AS $$
DECLARE
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    today_date := to_char(NOW(), 'YYYYMMDD');
    SELECT COALESCE(MAX(CAST(SUBSTRING(company_code FROM LENGTH(COALESCE(p_attender, '未知')) + 2 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || p_region || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || p_region || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;
