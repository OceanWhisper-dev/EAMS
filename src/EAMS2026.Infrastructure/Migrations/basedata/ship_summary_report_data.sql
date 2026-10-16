-- ============================================================
-- 当日送货汇总表（报表管理种子数据）
-- 来源: U8 ERP 报表移植（数据源视图 dflview_customReport_baseShipReport）
-- 设计: 走报表管理体系（erp_rpt_*），不新增后端接口——
--   · 过滤条件由 ReportService.BuildFilterConditions 自动拼接（无需 SQL 内写 WHERE）
--   · 分组小计由前端数据表按 is_groupable 字段渲染（上下午+送货人）
--   · 送货日期默认值 'today' 为前端特殊标记（解析为当日 00:00~23:59）
-- 报表 id 取 50001（发货域，避开现有 1~40007）；分类 8=销售-汇总表
-- 权限对齐「销售发货单 列表」(report_id=2)：role 3 view
-- ============================================================

-- 1) 报表主表（幂等：id 已存在则跳过）
INSERT INTO erp_rpt_report (id, name, title, description, category_id, query_type, query_text, query_datasource, default_tab, is_system, status, created_at, created_by, updated_at, updated_by)
SELECT 50001,
       '当日送货汇总表',
       '当日送货汇总表',
       'U8 视图 dflview_customReport_baseShipReport 的当日送货汇总。默认过滤当日数据，按 上下午+送货人 分组显示小计行；地区/存货 过滤可选。',
       8,
       'sql',
       'SELECT apm, sender, cpersonname, cCusAbbName, cdcname, cinvcode, cinvname, cinvstd, cshipaddress, iquantity, sendDate, idlsid
          FROM dflview_customReport_baseShipReport',
       'erp_u871_currentYear',
       'table',
       FALSE,
       'published',
       NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM erp_rpt_report WHERE id = 50001 AND is_deleted = FALSE);

-- 2) 字段配置（幂等：先清后插，保证与种子定义完全一致）
--    列顺序 = U8 报表列序；apm/sender 为分组键（小计行）；iquantity=数量（sum 小计/总汇总）
DELETE FROM erp_rpt_field WHERE report_id = 50001;

INSERT INTO erp_rpt_field (report_id, field_name, field_title, field_type, sort_order, width, align, is_display, is_sortable, is_filterable, is_groupable, is_summary, summary_type, format_pattern, is_deleted, created_at) VALUES
(50001, 'apm',          '上下午',   'string', 1,  80,  'left',  TRUE,  TRUE, FALSE, TRUE,  FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'sender',       '送货人',   'string', 2,  100, 'left',  TRUE,  TRUE, FALSE, TRUE,  FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cinvcode',     '存货编码', 'string', 3,  110, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cCusAbbName',  '客户简称', 'string', 4,  140, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cinvname',     '存货',     'string', 5,  140, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cinvstd',      '型号',     'string', 6,  110, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'iquantity',    '数量',     'number', 7,  90,  'right', TRUE,  TRUE, FALSE, FALSE, TRUE,  'sum',  NULL, FALSE, NOW()),
(50001, 'cshipaddress', '地址',     'string', 8,  160, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cpersonname',  '客户经理', 'string', 9,  100, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'sendDate',     '送货日期', 'date',   10, 110, 'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'cdcname',      '地区',     'string', 11, 90,  'left',  TRUE,  TRUE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW()),
(50001, 'idlsid',       'idlsid',   'string', 12, 0,   'left',  FALSE, FALSE, FALSE, FALSE, FALSE, NULL,   NULL, FALSE, NOW());

-- 3) 默认排序（幂等：先清后插）——保证同组行连续，分组小计正确
DELETE FROM erp_rpt_sort WHERE report_id = 50001;

INSERT INTO erp_rpt_sort (report_id, field_name, direction, sort_order) VALUES
(50001, 'apm',      'asc', 1),
(50001, 'sender',   'asc', 2),
(50001, 'cinvcode', 'asc', 3);

-- 4) 过滤条件（幂等：先清后插）
--    送货日期=daterange 默认 'today'（前端解析为当日 00:00~23:59）
--    存货=包含（like 自动加 %，比 ERP 的"从..到"范围更实用，按业务确认）
DELETE FROM erp_rpt_filter WHERE report_id = 50001;

INSERT INTO erp_rpt_filter (report_id, field_name, label, operator, default_value, control_type, options_query, sort_order, is_required, is_deleted, created_at) VALUES
(50001, 'sendDate', '送货日期', 'between', 'today', 'daterange', NULL, 1, FALSE, FALSE, NOW()),
(50001, 'cdcname',  '地区',     'eq',      NULL,    'input',     NULL, 2, FALSE, FALSE, NOW()),
(50001, 'cinvname', '存货',     'like',    NULL,    'input',     NULL, 3, FALSE, FALSE, NOW());

-- 5) 报表权限（幂等：对齐「销售发货单 列表」report_id=2 的授权——role 3 view；
--    不删已有行，避免覆盖部署后手工调整的授权）
INSERT INTO erp_rpt_permission (report_id, principal_type, principal_id, access_type, created_at)
SELECT 50001, 'role', 3, 'view', NOW()
WHERE NOT EXISTS (SELECT 1 FROM erp_rpt_permission WHERE report_id = 50001 AND principal_type = 'role' AND principal_id = 3 AND access_type = 'view');
