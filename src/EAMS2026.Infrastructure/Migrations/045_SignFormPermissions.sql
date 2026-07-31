-- ============================================================
-- 045_SignFormPermissions.sql
-- OA审批模块权限 + 7套系统模板种子数据
-- ============================================================

-- ============================================================
-- PART 1: 权限点
-- ============================================================

-- 1. OA审批 顶级菜单（独立顶级节点）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'OA审批', 'oa-signform', 'menu', 
       NULL,
       6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE);

-- 2. 签呈创建权限
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '新建签呈', 'oa-signform:create', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:create' AND is_deleted = FALSE);

-- 3. 审批签呈权限（审批按钮）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '审批签呈', 'oa-signform:approve', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:approve' AND is_deleted = FALSE);

-- 4. 模板管理权限
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '模板管理', 'oa-signform:template', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'oa-signform' AND is_deleted = FALSE LIMIT 1),
       3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'oa-signform:template' AND is_deleted = FALSE);

-- 5. 将以上权限授予超级管理员角色（角色ID=1）
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code LIKE 'oa-signform%'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- ============================================================
-- PART 2: 7套系统预置模板
-- ============================================================

-- 辅助函数: 若不存在则插入模板
CREATE OR REPLACE FUNCTION upsert_oa_sign_form_template(
    p_template_code VARCHAR,
    p_template_name VARCHAR,
    p_category VARCHAR,
    p_fields_config JSONB,
    p_erp_read_config JSONB,
    p_erp_write_config JSONB
) RETURNS VOID AS $$
BEGIN
    INSERT INTO oa_sign_form_template (template_code, template_name, category, fields_config, layout_config,
                                    erp_read_config, erp_write_config, is_system, version, is_enabled, created_at, updated_at)
    VALUES (p_template_code, p_template_name, p_category, p_fields_config, '{}'::jsonb,
            p_erp_read_config, p_erp_write_config, TRUE, 1, TRUE, NOW(), NOW())
    ON CONFLICT (template_code) DO UPDATE SET
        template_name = EXCLUDED.template_name,
        fields_config = EXCLUDED.fields_config,
        erp_read_config = EXCLUDED.erp_read_config,
        erp_write_config = EXCLUDED.erp_write_config,
        version = oa_sign_form_template.version + 1,
        updated_at = NOW();
END;
$$ LANGUAGE plpgsql;

-- 模板1: 开票申请 (invoice)
SELECT upsert_oa_sign_form_template(
    'invoice',
    '开票申请',
    'finance',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "required": true, "options": ["开票", "补开发票", "变更开票"], "order": 1},
                    {"key": "reasonDesc", "label": "原因说明", "type": "richtext", "order": 2}
                ]
            },
            {
                "key": "invoiceDetails",
                "label": "开票明细",
                "type": "table",
                "fields": [
                    {"key": "productCode", "label": "商品编码", "type": "erp-product-ref", "order": 1},
                    {"key": "productName", "label": "商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "spec", "label": "规格型号", "type": "text", "erpAutoFill": "productCode → cInvStd", "order": 3},
                    {"key": "quantity", "label": "数量", "type": "number", "required": true, "order": 4},
                    {"key": "unit", "label": "单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 5},
                    {"key": "price", "label": "单价", "type": "number", "order": 6},
                    {"key": "amount", "label": "金额", "type": "number", "order": 7}
                ]
            },
            {
                "key": "changeDetails",
                "label": "变更明细",
                "type": "table",
                "visibleWhen": {"field": "reasonType", "value": "变更开票"},
                "fields": [
                    {"key": "beforeProductCode", "label": "变更前商品编码", "type": "erp-product-ref", "order": 1},
                    {"key": "beforeProductName", "label": "变更前商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "beforeUnit", "label": "变更前单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 3},
                    {"key": "beforeQuantity", "label": "变更前数量", "type": "number", "order": 4},
                    {"key": "beforePrice", "label": "变更前单价", "type": "number", "order": 5},
                    {"key": "afterProductCode", "label": "变更后商品编码", "type": "erp-product-ref", "order": 6},
                    {"key": "afterProductName", "label": "变更后商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 7},
                    {"key": "afterUnit", "label": "变更后单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 8},
                    {"key": "afterQuantity", "label": "变更后数量", "type": "number", "order": 9},
                    {"key": "afterPrice", "label": "变更后单价", "type": "number", "order": 10},
                    {"key": "changeReason", "label": "变更原因", "type": "textarea", "order": 11}
                ]
            },
            {
                "key": "payment",
                "label": "办款方式",
                "type": "form",
                "fields": [
                    {"key": "paymentMethod", "label": "办款方式", "type": "select", "options": ["现款", "月结", "账期", "承兑"], "order": 1},
                    {"key": "invoiceName", "label": "开票名称", "type": "text", "required": true, "order": 2},
                    {"key": "invoiceTaxNo", "label": "税号", "type": "text", "order": 3}
                ]
            }
        ]
    }'::jsonb,
    '{
        "products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}
    }'::jsonb,
    '{
        "order": {
            "targetTable": "SaleBill",
            "fieldMapping": {"productCode": "cInvCode", "quantity": "iQuantity", "price": "iPrice"}
        }
    }'::jsonb
);

-- 模板2: 订购申请 (order)
SELECT upsert_oa_sign_form_template(
    'order',
    '订购申请',
    'purchase',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "required": true, "options": ["订购", "补货", "新客户首单"], "order": 1},
                    {"key": "reasonDesc", "label": "原因说明", "type": "richtext", "order": 2}
                ]
            },
            {
                "key": "orderDetails",
                "label": "订购明细",
                "type": "table",
                "fields": [
                    {"key": "productCode", "label": "存货编码", "type": "erp-product-ref", "order": 1},
                    {"key": "productName", "label": "存货名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "spec", "label": "规格型号", "type": "text", "erpAutoFill": "productCode → cInvStd", "order": 3},
                    {"key": "quantity", "label": "数量", "type": "number", "required": true, "order": 4},
                    {"key": "unit", "label": "单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 5},
                    {"key": "price", "label": "执行价格", "type": "number", "order": 6}
                ]
            },
            {
                "key": "storage",
                "label": "储运信息",
                "type": "form",
                "fields": [
                    {"key": "storageAddress", "label": "储运地址", "type": "text", "order": 1}
                ]
            }
        ]
    }'::jsonb,
    '{
        "products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}
    }'::jsonb,
    '{
        "order": {
            "targetTable": "Dispatch",
            "fieldMapping": {"productCode": "cInvCode", "quantity": "iQuantity"}
        }
    }'::jsonb
);

-- 模板3: 返款申请 (rebate)
SELECT upsert_oa_sign_form_template(
    'rebate',
    '返款申请',
    'finance',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "options": ["次月返款", "季度返款", "年度返款", "促销返款"], "order": 1},
                    {"key": "reasonDesc", "label": "返款说明", "type": "textarea", "required": true, "order": 2}
                ]
            },
            {
                "key": "rebateInfo",
                "label": "返款信息",
                "type": "form",
                "fields": [
                    {"key": "rebateAmount", "label": "返款金额", "type": "number", "required": true, "order": 1},
                    {"key": "rebatePeriod", "label": "返款期间", "type": "text", "required": true, "placeholder": "如 2026年1月-3月", "order": 2},
                    {"key": "sourceOrderNo", "label": "折出订单编号", "type": "text", "order": 3}
                ]
            }
        ]
    }'::jsonb,
    '{}'::jsonb,
    '{}'::jsonb
);

-- 模板4: 工程品订购 (engineering)
SELECT upsert_oa_sign_form_template(
    'engineering',
    '工程品订购',
    'purchase',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "options": ["工程项目", "投标", "样品"], "order": 1},
                    {"key": "reasonDesc", "label": "项目说明", "type": "textarea", "order": 2}
                ]
            },
            {
                "key": "engDetails",
                "label": "工程品明细",
                "type": "table",
                "fields": [
                    {"key": "productCode", "label": "商品编码", "type": "erp-product-ref", "order": 1},
                    {"key": "productName", "label": "商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "spec", "label": "规格", "type": "text", "erpAutoFill": "productCode → cInvStd", "order": 3},
                    {"key": "quantity", "label": "数量", "type": "number", "required": true, "order": 4},
                    {"key": "unit", "label": "单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 5}
                ]
            },
            {
                "key": "freight",
                "label": "运费",
                "type": "form",
                "fields": [
                    {"key": "freightPayer", "label": "运费方", "type": "select", "options": ["供方付", "需方付", "各付一半"], "order": 1}
                ]
            }
        ]
    }'::jsonb,
    '{
        "products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}
    }'::jsonb,
    '{}'::jsonb
);

-- 模板5: 低于政策价申请 (below_policy)
SELECT upsert_oa_sign_form_template(
    'below_policy',
    '低于政策价申请',
    'price',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "options": ["竞争报价", "老客户优惠", "批量折扣", "清仓处理"], "order": 1},
                    {"key": "reasonDesc", "label": "低价原因说明", "type": "textarea", "required": true, "order": 2}
                ]
            },
            {
                "key": "priceInfo",
                "label": "价格信息",
                "type": "form",
                "fields": [
                    {"key": "productCode", "label": "商品编码", "type": "erp-product-ref", "order": 1},
                    {"key": "productName", "label": "商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "policyPrice", "label": "政策价", "type": "number", "required": true, "order": 3},
                    {"key": "execPrice", "label": "执行价", "type": "number", "required": true, "order": 4},
                    {"key": "priceDiff", "label": "差额说明", "type": "text", "required": true, "order": 5}
                ]
            }
        ]
    }'::jsonb,
    '{
        "products": {"querySql": "SELECT cInvCode, cInvName, cInvStd FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}
    }'::jsonb,
    '{}'::jsonb
);

-- 模板6: 跨月配购 (cross_month)
SELECT upsert_oa_sign_form_template(
    'cross_month',
    '跨月配购',
    'purchase',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonDesc", "label": "配购说明", "type": "textarea", "required": true, "order": 1}
                ]
            },
            {
                "key": "quotaInfo",
                "label": "配额信息",
                "type": "form",
                "fields": [
                    {"key": "originalOrderNo", "label": "原订单编号", "type": "text", "required": true, "order": 1},
                    {"key": "originalQuota", "label": "原订单配额", "type": "number", "required": true, "order": 2},
                    {"key": "purchaseRatio", "label": "配购比例", "type": "text", "placeholder": "如 30%", "order": 3},
                    {"key": "remainingQuota", "label": "剩余配额", "type": "number", "order": 4}
                ]
            }
        ]
    }'::jsonb,
    '{
        "orders": {"querySql": "SELECT cSOCode, cCusCode, cCusName, iMoney FROM SO_SOMain WHERE cSOCode = @orderCode"}
    }'::jsonb,
    '{}'::jsonb
);

-- 模板7: 备货申请 (stock_prep)
SELECT upsert_oa_sign_form_template(
    'stock_prep',
    '备货申请',
    'logistics',
    '{
        "sections": [
            {
                "key": "reason",
                "label": "提案原因",
                "type": "system",
                "fields": [
                    {"key": "reasonType", "label": "原因分类", "type": "select", "options": ["常规备货", "促销备货", "不加备货费备货"], "order": 1},
                    {"key": "reasonDesc", "label": "备货说明", "type": "textarea", "order": 2}
                ]
            },
            {
                "key": "stockDetails",
                "label": "备货明细",
                "type": "table",
                "fields": [
                    {"key": "productCode", "label": "商品编码", "type": "erp-product-ref", "order": 1},
                    {"key": "productName", "label": "商品名称", "type": "text", "erpAutoFill": "productCode → cInvName", "order": 2},
                    {"key": "quantity", "label": "备货数量", "type": "number", "required": true, "order": 3},
                    {"key": "unit", "label": "单位", "type": "text", "erpAutoFill": "productCode → cComUnitName", "order": 4}
                ]
            },
            {
                "key": "stockInfo",
                "label": "备货信息",
                "type": "form",
                "fields": [
                    {"key": "stockAddress", "label": "备货地址", "type": "text", "order": 1},
                    {"key": "withFee", "label": "是否加备货费", "type": "select", "options": ["是", "否"], "order": 2}
                ]
            }
        ]
    }'::jsonb,
    '{
        "products": {"querySql": "SELECT cInvCode, cInvName, cInvStd, cComUnitName FROM Inventory WHERE cInvCode LIKE @keyword OR cInvName LIKE @keyword"}
    }'::jsonb,
    '{}'::jsonb
);

-- 清理辅助函数
DROP FUNCTION IF EXISTS upsert_oa_sign_form_template;
