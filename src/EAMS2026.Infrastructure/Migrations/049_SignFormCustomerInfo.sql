-- ============================================
-- 049_SignFormCustomerInfo.sql
-- 签呈表增加客户信息字段 + 更新编号生成函数
-- ============================================

ALTER TABLE oa_sign_form ADD COLUMN IF NOT EXISTS customer_info VARCHAR(200) NOT NULL DEFAULT '';
COMMENT ON COLUMN oa_sign_form.customer_info IS '客户信息（用于J/W地区判断）';

-- 先删后重建（参数名变更需要 DROP）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);

-- 更新编号生成函数: 规则 {ATT值}{J/W}{YYYYMMDD}{nn}
CREATE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT)
RETURNS TEXT AS $$
DECLARE
    region_code TEXT;
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    -- 根据客户信息判断地区
    IF p_customer_info LIKE '%济南%' THEN
        region_code := 'J';
    ELSE
        region_code := 'W';
    END IF;

    today_date := to_char(NOW(), 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(SUBSTRING(company_code FROM LENGTH(COALESCE(p_attender, '未知')) + 2 + 8 + 2 FOR 4) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || region_code || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;
