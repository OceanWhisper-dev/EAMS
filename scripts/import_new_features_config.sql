-- =====================================================================
-- 新增功能基础配置数据 → 生产库导入脚本（生成后由用户审阅确认）
-- 来源：本地开发库 eams2026（2026-11-21 导出）
-- 前置：notify_schema.sql / eai_schema.sql / phone_call_schema.sql
--       及 notify_data / eai_data / message_data 已在生产库执行
-- 幂等：全部带 WHERE NOT EXISTS / ON CONFLICT 防重，可重复执行
-- 注意：notify_route_extension 三条为本地测试数据（TEST-PC 分机映射），
--       生产启用前请按实际分机/机器名修改或删除
-- =====================================================================
INSERT INTO notify_route_event (event_type, bill_type, route_target_type, route_target_value, channels, min_priority, enabled) SELECT 'erp.bill.modified-after-print', NULL, 'user', '028', NULL, NULL, true WHERE NOT EXISTS (SELECT 1 FROM notify_route_event t WHERE t.event_type = 'erp.bill.modified-after-print' AND t.route_target_value = '028');

INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled) VALUES ('91', 'TEST-PC', '028', true) ON CONFLICT (extension) DO NOTHING;
INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled) VALUES ('93', 'TEST-PC', '028', true) ON CONFLICT (extension) DO NOTHING;
INSERT INTO notify_route_extension (extension, machine_name, target_user, enabled) VALUES ('99', 'TEST-PC', '028', true) ON CONFLICT (extension) DO NOTHING;

INSERT INTO notify_user_channel (user_code, channel, channel_address, enabled) VALUES ('028', 'windows', 'TEST-PC', true) ON CONFLICT (user_code, channel) DO NOTHING;

INSERT INTO eai_filter (acc_id, vouch_name, filter_field, filter_comp, filter_value, filter_link, filter_where_script, filter_display, is_deleted, created_by) SELECT '008', 'transvouch', NULL, NULL, NULL, NULL, 'dtvdate>=''2026-10-01'' AND cTVMemo not like ''%结账不用动%''', NULL, false, 3 WHERE NOT EXISTS (SELECT 1 FROM eai_filter t WHERE t.acc_id = '008' AND t.vouch_name = 'transvouch' AND t.filter_field IS NOT DISTINCT FROM NULL);

INSERT INTO eai_replace (acc_id, vouch_name, repl_node, repl_src, repl_des, repl_is_regex, repl_from_node, repl_index, is_deleted, created_by) SELECT '008', 'transvouch', 'date', E'\\d+-\\d+-\\d+', '2026-11-01', true, NULL, '1', false, 3 WHERE NOT EXISTS (SELECT 1 FROM eai_replace t WHERE t.acc_id = '008' AND t.vouch_name = 'transvouch' AND t.repl_node = 'date' AND t.repl_src IS NOT DISTINCT FROM E'\\d+-\\d+-\\d+');
