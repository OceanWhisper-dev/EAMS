-- ============================================
-- 056_SignFormCompanyCodeRegion.sql
-- 签呈编码生成函数增加地区参数，允许前端传递客户地区信息
-- ============================================

-- 先删后建（参数变更需要 DROP）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT, DATE);

-- 重建签呈编码生成函数，增加 p_region 和 p_date 参数
-- p_region 优先级高于 p_customer_info：若有则直接用于判断 J/W
-- p_date 指定签呈日期，默认当天
CREATE FUNCTION generate_oa_company_code(p_attender TEXT, p_customer_info TEXT, p_region TEXT DEFAULT '', p_date DATE DEFAULT CURRENT_DATE)
RETURNS TEXT AS $$
DECLARE
    region_code TEXT;
    today_date TEXT;
    seq_num INT;
    result TEXT;
BEGIN
    -- 根据地区信息判断 J/W，优先使用 p_region
    IF p_region IS NOT NULL AND p_region != '' THEN
        IF p_region LIKE '%济南%' THEN
            region_code := 'J';
        ELSE
            region_code := 'W';
        END IF;
    ELSIF p_customer_info LIKE '%济南%' THEN
        region_code := 'J';
    ELSE
        region_code := 'W';
    END IF;

    today_date := to_char(p_date, 'YYYYMMDD');

    SELECT COALESCE(MAX(CAST(RIGHT(company_code, 2) AS INTEGER)), 0) + 1
    INTO seq_num
    FROM oa_sign_form
    WHERE company_code LIKE COALESCE(p_attender, '未知') || region_code || today_date || '%'
      AND is_deleted = FALSE;

    result := COALESCE(p_attender, '未知') || region_code || today_date || LPAD(seq_num::TEXT, 2, '0');
    RETURN result;
END;
$$ LANGUAGE plpgsql;
