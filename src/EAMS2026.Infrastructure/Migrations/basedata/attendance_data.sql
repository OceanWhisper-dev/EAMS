-- Attendance 模块 Data（合并整理，可重复执行）
-- ============================================================
-- 002_Attendance_Data.sql（合并生成，勿手改）
-- 来源: 003_AttendancePermissions.sql + 004_AttendanceDataFix.sql
-- ============================================================
-- ============================================================
-- 003_AttendancePermissions.sql（合并自 010b + 011 + 015）
-- 考勤管理模块权限（菜单 + 子页面 + 按钮）
-- 说明：本文件为合并后的最终版本，使用 WHERE NOT EXISTS
--       确保幂等执行。
-- 合并来源：010_AttendancePermissions + 011_AddSyncCardRecordsPermission
--          + 015_AttendanceFullPermissions
-- ============================================================

-- ============================================================
-- 1. 创建考勤管理顶级菜单（不存在则创建）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '考勤管理', 'attendance', 'menu', NULL, NULL, 'Calendar', 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance' AND is_deleted = FALSE);

-- ============================================================
-- 2. 子页面菜单权限
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '考勤报表', 'attendance:report', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/report', 'Calendar', 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:report' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '考勤类型', 'attendance:day-type', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/day-type', 'CollectionTag', 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:day-type' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '排班类别', 'attendance:scheme-class', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/scheme-class', 'Tickets', 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:scheme-class' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '计划标准时间', 'attendance:plan-time', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/plan-time', 'Clock', 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:plan-time' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '节假日管理', 'attendance:holiday', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/holiday', 'Sunny', 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:holiday' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '费用计算规则', 'attendance:fee-calculator', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/fee-calculator', 'Coin', 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:fee-calculator' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '考勤员工', 'attendance:employee-list', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/attendance-employees', 'User', 7, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:employee-list' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '员工关联班次', 'attendance:employee-ref-class', 'menu', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), '/attendance/employee-ref-class', 'Link', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:employee-ref-class' AND is_deleted = FALSE);

-- ============================================================
-- 3. 按钮权限
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '导入所有员工考勤', 'attendance:import-all', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:import-all' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '导入考勤', 'attendance:import', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:import' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '打印报表', 'attendance:print', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:print' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '导出报表', 'attendance:export', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:export' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '同步考勤员工', 'attendance:sync-employees', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 5, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:sync-employees' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '同步打卡记录', 'attendance:sync-card-records', 'button', (SELECT id FROM sys_permissions WHERE code = 'attendance' LIMIT 1), 6, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'attendance:sync-card-records' AND is_deleted = FALSE);

-- ============================================================
-- 4. 将考勤权限授予超级管理员角色
-- ============================================================
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code LIKE 'attendance:%'
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );-- ============================================================
-- 004_AttendanceDataFix.sql（合并自 016 + 017 + 019 + 020 + 021）
-- 考勤模块数据修复脚本
-- 说明：本文件合并了考勤数据层面的修复和映射操作，
--       包括去重、自动映射、序列修复等。表名已更新为最终命名。
-- 合并来源：016_FixCardRecordsDuplicates + 017_FixAttendanceRecordsDuplicate
--          + 019_EmployeeResignationAndMapping
--          + 020_AutoMapAttendanceEmployees + 021_ResetEmployeeSequence
-- ============================================================

-- ============================================================
-- 1. 修复 HWATT 打卡记录重复
-- ============================================================
DELETE FROM attendance_hwatt_card_records
WHERE id NOT IN (
    SELECT MIN(id)
    FROM attendance_hwatt_card_records
    GROUP BY employee_id, card_time
);

-- 幂等：先 DROP IF EXISTS 再 ADD（PostgreSQL 不支持 ADD CONSTRAINT IF NOT EXISTS）
-- 命名统一（②修复）：历史脚本用 uq_attendance_hwatt_card_records_employee_time，
-- 与 schema/attendance_schema.sql（含并入的 M12 兜底块）的
-- uq_attendance_hwatt_card_records_emp_time 不一致，已统一为 _emp_time；
-- 两个旧名均清理，避免已部署库残留旧约束产生重复唯一索引。
ALTER TABLE attendance_hwatt_card_records
DROP CONSTRAINT IF EXISTS uq_attendance_hwatt_card_records_employee_time;

ALTER TABLE attendance_hwatt_card_records
DROP CONSTRAINT IF EXISTS uq_attendance_hwatt_card_records_emp_time;

ALTER TABLE attendance_hwatt_card_records
ADD CONSTRAINT uq_attendance_hwatt_card_records_emp_time
UNIQUE (employee_id, card_time);

COMMENT ON CONSTRAINT uq_attendance_hwatt_card_records_emp_time
ON attendance_hwatt_card_records IS '同一员工同一时间只能有一条打卡记录';

-- ============================================================
-- 2. 修复钉钉打卡记录重复
-- ============================================================
DELETE FROM attendance_dingtalk_card_records
WHERE id NOT IN (
    SELECT MIN(id)
    FROM attendance_dingtalk_card_records
    GROUP BY user_id, check_time
);

-- 幂等：先 DROP IF EXISTS 再 ADD（PostgreSQL 不支持 ADD CONSTRAINT IF NOT EXISTS）
ALTER TABLE attendance_dingtalk_card_records
DROP CONSTRAINT IF EXISTS uq_attendance_dingtalk_card_records_user_time;

ALTER TABLE attendance_dingtalk_card_records
ADD CONSTRAINT uq_attendance_dingtalk_card_records_user_time
UNIQUE (user_id, check_time);

COMMENT ON CONSTRAINT uq_attendance_dingtalk_card_records_user_time
ON attendance_dingtalk_card_records IS '同一用户同一时间只能有一条打卡记录';

-- ============================================================
-- 3. 修复考勤记录重复
-- ============================================================
DELETE FROM attendance_records
WHERE id NOT IN (
    SELECT MAX(id)
    FROM attendance_records
    WHERE is_deleted = FALSE
    GROUP BY employee_id, s_date
);

-- 幂等：先 DROP IF EXISTS 再 ADD（PostgreSQL 不支持 ADD CONSTRAINT IF NOT EXISTS）
ALTER TABLE attendance_records
DROP CONSTRAINT IF EXISTS uq_attendance_records_employee_date;

ALTER TABLE attendance_records
ADD CONSTRAINT uq_attendance_records_employee_date
UNIQUE (employee_id, s_date);

-- ============================================================
-- 4. 自动映射考勤员工到系统员工
--    HWATT 来源：employee_name → sys_employees.name
--    钉钉 来源：employee_name → sys_employees.name
--    仅对 system_employee_id IS NULL 的考勤员工执行
-- ============================================================

-- 4a. 映射 HWATT 考勤员工（按姓名匹配）
UPDATE attendance_employees ae
SET system_employee_id = e.id,
    updated_at = NOW(),
    updated_by = 1
FROM sys_employees e
WHERE ae.source = 'hwatt'
  AND ae.system_employee_id IS NULL
  AND e.is_deleted = FALSE
  AND e.status = TRUE
  AND (e.resignation_date IS NULL OR e.resignation_date > CURRENT_DATE)
  AND ae.employee_name::varchar = e.name;

-- 4b. 映射钉钉考勤员工（按姓名匹配）
UPDATE attendance_employees ae
SET system_employee_id = e.id,
    updated_at = NOW(),
    updated_by = 1
FROM sys_employees e
WHERE ae.source = 'dingtalk'
  AND ae.system_employee_id IS NULL
  AND e.is_deleted = FALSE
  AND e.status = TRUE
  AND (e.resignation_date IS NULL OR e.resignation_date > CURRENT_DATE)
  AND ae.employee_name = e.name;

-- 4c. 输出映射统计
DO $$
DECLARE
    hwatt_count INT;
    dingtalk_count INT;
BEGIN
    SELECT COUNT(*) INTO hwatt_count FROM attendance_employees
    WHERE source = 'hwatt' AND system_employee_id IS NOT NULL;

    SELECT COUNT(*) INTO dingtalk_count FROM attendance_employees
    WHERE source = 'dingtalk' AND system_employee_id IS NOT NULL;

    RAISE NOTICE 'HWATT 已映射: % 人', hwatt_count;
    RAISE NOTICE '钉钉 已映射: % 人', dingtalk_count;
    RAISE NOTICE '未映射 HWATT: % 人', (SELECT COUNT(*) FROM attendance_employees WHERE source = 'hwatt' AND system_employee_id IS NULL);
    RAISE NOTICE '未映射 钉钉: % 人', (SELECT COUNT(*) FROM attendance_employees WHERE source = 'dingtalk' AND system_employee_id IS NULL);
END $$;

-- ============================================================
-- 5. 修复员工表序列
--    因迁移脚本显式指定 id 值 INSERT，序列可能未同步
-- ============================================================
SELECT SETVAL(pg_get_serial_sequence('sys_employees', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_employees));