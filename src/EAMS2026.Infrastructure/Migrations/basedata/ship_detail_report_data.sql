-- ============================================================
-- 当日送货明细表（报表管理种子数据）
-- 来源: U8 ERP 报表移植（数据源视图 dflview_customReport_sendDetails）
-- 设计: 走报表管理体系（erp_rpt_*），不新增后端接口——
--   · 过滤条件由 ReportService.BuildFilterConditions 自动拼接（无需 SQL 内写 WHERE）
--   · 纯明细、无分组、无小计（与 ERP 报表.png 一致；数量可为负数=退货/冲红）
--   · 日期默认值 'today' 为前端特殊标记（解析为当日 00:00~23:59:59）
--   · 存货/地区 为“包含”过滤（like，前端自动补 %）
-- 报表 id 取 50002（发货域，紧邻 50001 当日送货汇总）；分类 8=销售-汇总表（与汇总同分类）
-- 权限对齐「销售发货单 列表」(report_id=2)：role 3 view
-- 注意: 地区列名以 数据源.sql 的 cdcname 为准；若 U8 视图该列真实名不同，仅改本文件
--       SQL 与 filter 的 field_name 即可，引擎无感。
-- 注意: query_text 不得写 ORDER BY——SQL Server 分页时引擎把本 SQL 作子查询取 COUNT，
--       ORDER BY 在子查询/派生表中非法(除非带 TOP/FOR XML)会报 "ORDER BY 子句在…无效"。
--       排序交由下方 erp_rpt_sort 配置，由引擎 BuildOrderByClause 在外层正确追加(与报表1同模式)。
-- ============================================================

-- ============================================================
-- 以下整体包在事务内：任何一步失败即整体回滚，保证「重跑后必然收敛到本种子定义」且无残留。
BEGIN;
-- 1) 报表主表（幂等 UPSERT：id=50002 不存在则插入，已存在则更新 name/query_text/status 等）
--    用 ON CONFLICT (id) 基于主键 erp_rpt_report_pkey；对已存在行也会刷新 SQL/状态/标题，
--    保证重跑本脚本即可把此前的旧配置（如 query_text 带 ORDER BY 的版本）平滑修正。
INSERT INTO erp_rpt_report (id, name, title, description, category_id, query_type, query_text, query_datasource, default_tab, is_system, status, is_deleted, created_at, created_by, updated_at, updated_by)
VALUES (50002,
        '当日送货明细',
        '当日送货明细',
        'U8 视图 dflview_customReport_sendDetails 的当日送货明细。纯明细无小计；日期默认过滤当日，存货/地区 按需过滤。',
        8,
        'sql',
        'SELECT stats, sender, cinvcode, senddate, cCusAbbName,
       cinvname, cinvstd, iquantity, cPersonName, cshipaddress,
       cmemo, ddate, cdcname
  FROM dflview_customReport_sendDetails
 WHERE 1 = 1',
        'erp_u871_currentYear',
        'table',
        FALSE,
        'published',
        FALSE,
        NOW(), 1, NOW(), 1)
ON CONFLICT (id) DO UPDATE SET
    name           = EXCLUDED.name,
    title          = EXCLUDED.title,
    description    = EXCLUDED.description,
    category_id    = EXCLUDED.category_id,
    query_type     = EXCLUDED.query_type,
    query_text     = EXCLUDED.query_text,
    query_datasource = EXCLUDED.query_datasource,
    default_tab    = EXCLUDED.default_tab,
    is_system      = EXCLUDED.is_system,
    status         = EXCLUDED.status,
    is_deleted     = FALSE,
    updated_at     = NOW(),
    updated_by     = EXCLUDED.updated_by;

-- 2) 字段配置（幂等：先清后插，保证与种子定义完全一致）
--    列顺序 = ERP 表头.png/报表.png 实测 13 列；iquantity 为数量（纯明细，不开汇总，对齐报表无合计）
DELETE FROM erp_rpt_field WHERE report_id = 50002;

INSERT INTO erp_rpt_field (report_id, field_name, field_title, field_type, sort_order, width, align, is_display, is_sortable, is_filterable, is_groupable, is_summary, summary_type, format_pattern, is_deleted, created_at) VALUES
(50002, 'stats',          '状态',     'string', 1,  80,  'center', TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'sender',         '送货人',   'string', 2,  90,  'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cinvcode',       '存货编码', 'string', 3,  110, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'senddate',       '送货日期', 'date',   4,  120, 'center', TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cCusAbbName',    '客户简称', 'string', 5,  160, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cinvname',       '存货',     'string', 6,  200, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cinvstd',        '型号',     'string', 7,  150, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'iquantity',      '数量',     'number', 8,  90,  'right',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cPersonName',    '客户经理', 'string', 9,  90,  'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cshipaddress',   '地址',     'string', 10, 220, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cmemo',          '备注',     'string', 11, 200, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'ddate',          '发货日期', 'date',   12, 120, 'center', TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50002, 'cdcname',        '地区',     'string', 13, 120, 'left',   TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW());

-- 3) 默认排序（幂等：先清后插）——与 ERP 数据源 order by 一致
DELETE FROM erp_rpt_sort WHERE report_id = 50002;

INSERT INTO erp_rpt_sort (report_id, field_name, direction, sort_order) VALUES
(50002, 'stats',       'asc', 1),
(50002, 'cPersonName', 'asc', 2),
(50002, 'sender',      'asc', 3);

-- 4) 过滤条件（幂等：先清后插）
--    日期=daterange 默认 'today'（前端解析为当日 00:00~23:59:59）
--    存货(编码)/地区=包含（like，前端自动补 %，比 ERP 的"从..到"范围更实用）
DELETE FROM erp_rpt_filter WHERE report_id = 50002;

INSERT INTO erp_rpt_filter (report_id, field_name, label, operator, default_value, control_type, options_query, sort_order, is_required, is_deleted, created_at) VALUES
(50002, 'senddate', '日期', 'between', 'today', 'daterange', NULL, 1, FALSE, FALSE, NOW()),
(50002, 'cinvcode', '存货', 'like',    NULL,    'input',     NULL, 2, FALSE, FALSE, NOW()),
(50002, 'cdcname',  '地区', 'like',    NULL,    'input',     NULL, 3, FALSE, FALSE, NOW());

-- 5) 报表权限（幂等：对齐「销售发货单 列表」report_id=2 的授权——role 3 view；
--    不删已有行，避免覆盖部署后手工调整的授权）
INSERT INTO erp_rpt_permission (report_id, principal_type, principal_id, access_type, created_at)
SELECT 50002, 'role', 3, 'view', NOW()
WHERE NOT EXISTS (SELECT 1 FROM erp_rpt_permission WHERE report_id = 50002 AND principal_type = 'role' AND principal_id = 3 AND access_type = 'view');
COMMIT;