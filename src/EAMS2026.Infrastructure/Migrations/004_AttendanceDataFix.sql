-- ============================================================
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

ALTER TABLE attendance_hwatt_card_records
ADD CONSTRAINT uq_attendance_hwatt_card_records_employee_time
UNIQUE (employee_id, card_time);

COMMENT ON CONSTRAINT uq_attendance_hwatt_card_records_employee_time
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
SELECT SETVAL('sys_employees_id_seq', (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_employees));