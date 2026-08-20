-- ============================================================
-- 041. 推进 sys_data_permission_rules id 序列（P2-DP 修复配套）
-- 背景：历史数据对齐（033/034/035）重排/清理后序列未同步，SaveAsync INSERT
--       不指定 id 会用旧序列值撞主键（实测 id=5/6/7 冲突）。
-- 幂等：setval 到 MAX(id)+1，重复执行结果一致。
-- ============================================================

SELECT setval(pg_get_serial_sequence('sys_data_permission_rules', 'id'),
              COALESCE(MAX(id), 0) + 1, false)
FROM sys_data_permission_rules;
