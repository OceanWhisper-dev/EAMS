# 考勤管理操作手册

> 目标读者：负责考勤管理的用户 | 最后更新：2026-07-02

---

## 1. 考勤报表

路径：`/attendance/report` | 权限标识：`attendance`

- 选择员工和时间范围 → 查询考勤汇总报表
- 展示：应出勤天数、实际出勤天数、迟到/早退/缺勤统计

## 2. 考勤类型

路径：`/attendance/day-type` | 权限标识：`attendance`

- 管理考勤日类型（工作日、休息日、节假日等）
- 新增/编辑/删除日类型定义

## 3. 排班类别

路径：`/attendance/scheme-class` | 权限标识：`attendance`

- 管理排班方案（班次定义）
- 支持上下班时间、休息时间配置

## 4. 计划标准时间

路径：`/attendance/plan-time` | 权限标识：`attendance`

- 配置各排班类别的标准工作时间
- 作为考勤迟到/早退/加班的计算基准

## 5. 节假日管理

路径：`/attendance/holiday` | 权限标识：`attendance`

- 配置法定节假日和公司自定义假日
- 支持按日期范围批量设置

## 6. 员工关联班次

路径：`/attendance/employee-class-ref` | 权限标识：`attendance`

- 为每个员工指定排班方案
- 支持批量设置

## 7. 费用计算规则

路径：`/attendance/fee-calculator` | 权限标识：`attendance`

- 配置考勤费用计算规则
- 迟到/早退/缺勤的扣款规则
- 加班的补贴规则

## 8. 数据导入

路径：`/attendance/import` | 权限标识：`attendance`

- **HWATT 打卡数据导入**：从考勤机同步打卡记录（通过 SignalR 实时推送进度）
  - 选择员工和时间范围 → 点击导入
  - 导入进度实时显示
- **钉钉同步**：从钉钉同步考勤数据（需配置钉钉 AppKey/AppSecret）
