import { api, type ApiResult, type PagedData } from '@/utils/request'

/* ---- 考勤模块类型定义 ---- */

export interface DayType {
  id: number
  name: string
  [key: string]: unknown
}

export interface SchemeClass {
  id: number
  className: string
  [key: string]: unknown
}

export interface PlanTime {
  id: number
  planName: string
  description?: string
  bTime: string
  eTime: string
  dayTypeId: number
  [key: string]: unknown
}

export interface PlanRefClass {
  id: number
  planId: number
  classId: number
  [key: string]: unknown
}

export interface EventRecord {
  id: number
  recordId: number
  isBeginTime: boolean
  time: string
  [key: string]: unknown
}

export interface Holiday {
  id: number
  date: string
  name: string
  [key: string]: unknown
}

export interface EmployeeRefClass {
  id: number
  employeeId: number
  employeeName: string
  classId: number
  className: string
  periodNo: number
  effDate: string
  expDate: string
  [key: string]: unknown
}

export interface FeeCalculator {
  id: number
  dayTypeId: number
  rangeA: number
  rangeB: number
  rangePrice: number
  [key: string]: unknown
}

export interface AttendanceRecord {
  id: number
  employeeId: number
  employeeName: string
  [key: string]: unknown
}

export interface CardRecord {
  id: number
  employeeName: string
  [key: string]: unknown
}

export interface AttendanceEmployee {
  id: number
  name: string
  [key: string]: unknown
}

export type AttendanceCreateData = Record<string, unknown>
export type AttendanceUpdateData = Record<string, unknown>

/** 考勤报表行记录 */
export interface AttendanceReportRow {
  sDate: string
  description?: string
  bAttTime?: string
  bOffset?: number | null
  eAttTime?: string
  eOffset?: number | null
  event?: string
  fee?: number | null
  recordId: number
  employeeId?: number
  employeeName?: string
  [key: string]: unknown
}

/** 导入任务启动响应 */
export interface ImportTaskResponse {
  taskId: string
}

/** 单员工导入响应 */
export interface ImportDeviceResponse {
  count: number
}

/** 原始打卡记录分页 */
export interface CardRecordPage {
  items: CardRecord[]
  totalCount: number
}

export const attendanceApi = {
  searchReport: (data: { employeeId?: number; startDate: string; endDate: string }) =>
    api.post<ApiResult<AttendanceReportRow[]>>('/attendance/report/search', data),

  getEmployees: () => api.get<ApiResult<AttendanceEmployee[]>>('/attendance/employees'),
  updateEmployee: (id: number, data: Partial<AttendanceEmployee>) => api.put(`/attendance/employees/${id}`, data),
  updateEmployeeMapping: (id: number, systemEmployeeId: number | null) =>
    api.put(`/attendance/employees/${id}/mapping`, { systemEmployeeId }),
  deleteEmployee: (id: number) => api.delete(`/attendance/employees/${id}`),
  exportEmployees: () => api.get('/attendance/employees/export'),

  searchRecords: (data: { employeeId?: number; startDate?: string; endDate?: string; page: number; pageSize: number }) =>
    api.post<ApiResult<PagedData<AttendanceRecord>>>( '/attendance/records/search', data),

  getRecord: (id: number) => api.get<ApiResult<AttendanceRecord>>(`/attendance/records/${id}`),
  createRecord: (data: AttendanceCreateData) => api.post('/attendance/records', data),
  updateRecord: (id: number, data: AttendanceUpdateData) => api.put(`/attendance/records/${id}`, data),
  deleteRecord: (id: number) => api.delete(`/attendance/records/${id}`),

  getDayTypes: () => api.get<ApiResult<DayType[]>>('/attendance/day-types'),
  createDayType: (data: Partial<DayType>) => api.post('/attendance/day-types', data),
  updateDayType: (id: number, data: Partial<DayType>) => api.put(`/attendance/day-types/${id}`, data),
  deleteDayType: (id: number) => api.delete(`/attendance/day-types/${id}`),

  getSchemeClasses: () => api.get<ApiResult<SchemeClass[]>>('/attendance/scheme-classes'),
  createSchemeClass: (data: Partial<SchemeClass>) => api.post('/attendance/scheme-classes', data),
  updateSchemeClass: (id: number, data: Partial<SchemeClass>) => api.put(`/attendance/scheme-classes/${id}`, data),
  deleteSchemeClass: (id: number) => api.delete(`/attendance/scheme-classes/${id}`),

  getPlanTimes: () => api.get<ApiResult<PlanTime[]>>('/attendance/plan-times'),
  createPlanTime: (data: Partial<PlanTime>) => api.post('/attendance/plan-times', data),
  updatePlanTime: (id: number, data: Partial<PlanTime>) => api.put(`/attendance/plan-times/${id}`, data),
  deletePlanTime: (id: number) => api.delete(`/attendance/plan-times/${id}`),

  getPlanRefClasses: (planId: number) => api.get<ApiResult<PlanRefClass[]>>(`/attendance/plan-times/${planId}/ref-classes`),
  addPlanRefClass: (data: Partial<PlanRefClass>) => api.post('/attendance/plan-ref-classes', data),
  deletePlanRefClass: (id: number) => api.delete(`/attendance/plan-ref-classes/${id}`),

  getEvents: (recordId: number) => api.get<ApiResult<EventRecord[]>>(`/attendance/records/${recordId}/events`),
  createEvent: (data: Partial<EventRecord>) => api.post('/attendance/events', data),
  updateEvent: (id: number, data: Partial<EventRecord>) => api.put(`/attendance/events/${id}`, data),
  deleteEvent: (id: number) => api.delete(`/attendance/events/${id}`),

  getHolidays: (year?: number) => api.get<ApiResult<Holiday[]>>('/attendance/holidays', { params: { year } }),
  createHoliday: (data: Partial<Holiday>) => api.post('/attendance/holidays', data),
  updateHoliday: (id: number, data: Partial<Holiday>) => api.put(`/attendance/holidays/${id}`, data),
  deleteHoliday: (id: number) => api.delete(`/attendance/holidays/${id}`),

  getEmployeeRefClasses: (employeeId?: number) =>
    api.get<ApiResult<EmployeeRefClass[]>>('/attendance/employee-ref-classes', { params: { employeeId } }),
  addEmployeeRefClass: (data: Partial<EmployeeRefClass>) => api.post('/attendance/employee-ref-classes', data),
  updateEmployeeRefClass: (id: number, data: Partial<EmployeeRefClass>) => api.put(`/attendance/employee-ref-classes/${id}`, data),
  deleteEmployeeRefClass: (id: number) => api.delete(`/attendance/employee-ref-classes/${id}`),

  getFeeCalculators: (dayTypeId?: number) =>
    api.get<ApiResult<FeeCalculator[]>>('/attendance/fee-calculators', { params: { dayTypeId } }),
  createFeeCalculator: (data: Partial<FeeCalculator>) => api.post('/attendance/fee-calculators', data),
  updateFeeCalculator: (id: number, data: Partial<FeeCalculator>) => api.put(`/attendance/fee-calculators/${id}`, data),
  deleteFeeCalculator: (id: number) => api.delete(`/attendance/fee-calculators/${id}`),

  syncEmployees: () => api.post('/attendance/hwatt/sync-employees'),

  syncCardRecords: (data: { startDate: string; endDate: string }) =>
    api.post('/attendance/hwatt/sync-card-records', data),

  importDevice: (data: { employeeId?: number; beginDate: string; endDate: string }) =>
    api.post<ApiResult<ImportDeviceResponse>>('/attendance/hwatt/import-records', data),

  importAllStart: (data: { doDate: string; endDate?: string }) =>
    api.post<ApiResult<ImportTaskResponse>>('/attendance/hwatt/import-all-records', data),

  getImportStatus: (taskId: string) =>
    api.get<ApiResult<{ taskId: string; status: string; progress: number; message?: string }>>(`/attendance/hwatt/import-tasks/${taskId}`),

  // 钉钉数据导入
  dingtalkSyncEmployees: () => api.post('/attendance/dingtalk/sync-employees'),

  dingtalkSyncCardRecords: (data: { startDate: string; endDate: string }) =>
    api.post('/attendance/dingtalk/sync-card-records', data),

  // 查询原始打卡记录
  getCardRecords: (data: { employeeName?: string; startDate?: string; endDate?: string; page: number; pageSize: number }) =>
    api.post<ApiResult<CardRecordPage>>('/attendance/card-records', data),

  // 数据权限配置
  getDataPermissionRoles: () => api.get('/data-permission/roles'),
  getDataPermissionModules: () => api.get('/data-permission/modules'),
  getDataPermissionRules: (module: string) => api.get(`/data-permission/rules/${module}`),
  getAllDataPermissionRules: () => api.get('/data-permission/rules'),
  saveDataPermissionRule: (module: string, data: { roleId: number; dataScope: string; departmentId?: number; targetType?: string; targetIds?: string[] }) =>
    api.post(`/data-permission/rules/${module}/save`, data),
  deleteDataPermissionRule: (id: number) =>
    api.delete(`/data-permission/rules/${id}`)
}