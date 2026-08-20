import type { RouteRecordRaw } from 'vue-router'
import { PERM } from '@/permissions'

/**
 * 考勤模块路由：报表、考勤类型、排班类别、计划标准时间、节假日、费用计算、数据导入、员工关联班次
 * R5 修复：meta.permission 挂权限码，路由守卫 beforeEach 校验
 */
export const attendanceRoutes: RouteRecordRaw[] = [
  {
    path: 'attendance/report',
    name: 'AttendanceReport',
    component: () => import('@/views/attendance/AttendanceReport.vue'),
    meta: { title: '考勤报表', icon: 'Calendar', permission: PERM.attendance }
  },
  {
    path: 'attendance/day-type',
    name: 'AttendanceDayType',
    component: () => import('@/views/attendance/DayType.vue'),
    meta: { title: '考勤类型', icon: 'CollectionTag', permission: PERM.attendance }
  },
  {
    path: 'attendance/scheme-class',
    name: 'AttendanceSchemeClass',
    component: () => import('@/views/attendance/SchemeClass.vue'),
    meta: { title: '排班类别', icon: 'Tickets', permission: PERM.attendance }
  },
  {
    path: 'attendance/plan-time',
    name: 'AttendancePlanTime',
    component: () => import('@/views/attendance/PlanTime.vue'),
    meta: { title: '计划标准时间', icon: 'Clock', permission: PERM.attendance }
  },
  {
    path: 'attendance/holiday',
    name: 'AttendanceHoliday',
    component: () => import('@/views/attendance/Holiday.vue'),
    meta: { title: '节假日管理', icon: 'Sunny', permission: PERM.attendance }
  },
  {
    path: 'attendance/fee-calculator',
    name: 'AttendanceFeeCalculator',
    component: () => import('@/views/attendance/FeeCalculator.vue'),
    meta: { title: '费用计算规则', icon: 'Coin', permission: PERM.attendance }
  },
  {
    path: 'attendance/import',
    name: 'AttendanceImport',
    component: () => import('@/views/attendance/Import.vue'),
    meta: { title: '数据导入', icon: 'User', permission: PERM.attendance }
  },
  {
    // 路由 path 与数据库菜单 /attendance/employee-ref-class、API employee-ref-classes 对齐（曾误写 class-ref）
    path: 'attendance/employee-ref-class',
    name: 'AttendanceEmployeeRefClass',
    component: () => import('@/views/attendance/EmployeeClassRef.vue'),
    meta: { title: '员工关联班次', icon: 'Link', permission: PERM.attendance }
  }
]
