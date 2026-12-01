import { api, type ApiResult } from '@/utils/request'

/* ---- 类型定义 ---- */

export interface ReportCategory {
  id: number
  name: string
  parentId: number | null
  sortOrder: number
  children?: ReportCategory[]
}

export interface ReportField {
  id?: number
  reportId?: number
  fieldName: string
  fieldTitle: string
  fieldType: string
  sortOrder: number
  width: number
  align: string
  isDisplay: boolean
  isSortable: boolean
  isFilterable: boolean
  isGroupable: boolean
  summaryType: string
  formatPattern: string
}

export interface ReportFilter {
  id?: number
  reportId?: number
  fieldName: string
  label: string
  operator: string
  defaultValue: string
  controlType: string
  dataUrl: string
  sortOrder: number
}

export interface ReportSort {
  id?: number
  reportId?: number
  fieldName: string
  direction: string
  sortOrder: number
}

export interface ReportChart {
  id?: number
  reportId?: number
  title: string
  chartType: string
  /** 分类字段（X 轴），对应后端 xField */
  xField: string
  /** 数据字段 JSON 数组字符串，如 "["金额"]"，对应后端 yFields */
  yFields: string
  width: number
  height: number
  options: string
}

export interface ReportDto {
  id: number
  name: string
  title: string
  description: string | null
  categoryId: number | null
  categoryName: string | null
  queryType: string
  queryDatasource: string
  isSystem: boolean
  status: string
  defaultTab?: string
  isBookmarked?: boolean
  canManage?: boolean
  createdAt: string
  updatedAt: string
}

export interface ReportDetailDto extends ReportDto {
  queryText: string
  fields: ReportField[]
  filters: ReportFilter[]
  sorts: ReportSort[]
  charts: ReportChart[]
}

export interface ReportColumnDto {
  field: string
  title: string
  type: string
  width?: number
  align?: string
  isSortable: boolean
}

export interface ReportPagination {
  page: number
  pageSize: number
}

export interface ReportExecuteRequest {
  params?: Record<string, unknown>
  pagination?: ReportPagination
  sort?: { field: string; direction: string }[]
}

export interface ReportExecuteResult {
  columns: ReportColumnDto[]
  rows: Record<string, unknown>[]
  /** 本页汇总（分页时基于当前页数据） */
  summary?: Record<string, unknown>
  /** S-TOTAL 修复：本次查询总体汇总（分页时基于全量数据，与 summary 本页汇总并存） */
  totalSummary?: Record<string, unknown>
  pagination?: {
    page: number
    pageSize: number
    total: number
  }
  executionInfo?: {
    durationMs: number
    rowCount: number
  }
}

export interface ReportPreviewRequest {
  queryText: string
  queryDatasource: string
  queryType?: string
  params?: Record<string, unknown>
  filters?: Array<{
    fieldName: string
    label: string
    operator: string
    defaultValue?: string
    controlType: string
  }>
  fields?: Array<{
    fieldName: string
    fieldTitle: string
    width: number
    align: string
    isSortable: boolean
    summaryType?: string
    formatPattern?: string
  }>
  page?: number
  pageSize?: number
}

export interface ReportExportRequest {
  format: string
  params?: Record<string, unknown>
}

/* ---- API 方法 ---- */

export const reportApi = {
  // ===== 分类 =====
  getCategories(): Promise<ApiResult<ReportCategory[]>> {
    return api.get('/erp/reports/categories')
  },
  addCategory(data: { name: string; parentId?: number | null; sortOrder: number }): Promise<ApiResult> {
    return api.post('/erp/reports/categories', data)
  },
  updateCategory(id: number, data: { name: string; parentId?: number | null; sortOrder: number }): Promise<ApiResult> {
    return api.put(`/erp/reports/categories/${id}`, data)
  },
  deleteCategory(id: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/categories/${id}`)
  },

  // ===== 报表CRUD =====
  getReports(categoryId?: number): Promise<ApiResult<ReportDto[]>> {
    return api.get('/erp/reports', { params: { categoryId } })
  },
  getReportDetail(id: number): Promise<ApiResult<ReportDetailDto>> {
    return api.get(`/erp/reports/${id}`)
  },
  addReport(data: ReportDetailDto): Promise<ApiResult> {
    return api.post('/erp/reports', data)
  },
  updateReport(id: number, data: ReportDetailDto): Promise<ApiResult> {
    return api.put(`/erp/reports/${id}`, data)
  },
  deleteReport(id: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/${id}`)
  },
  updateStatus(id: number, status: string): Promise<ApiResult> {
    return api.patch(`/erp/reports/${id}/status`, { status })
  },

  // ===== 执行 =====
  executeReport(id: number, data: ReportExecuteRequest): Promise<ApiResult<ReportExecuteResult>> {
    return api.post(`/erp/reports/${id}/execute`, data)
  },
  previewReport(data: ReportPreviewRequest): Promise<ApiResult> {
    return api.post('/erp/reports/preview', data)
  },

  // ===== 导出 =====
  exportReport(id: number, format: string, params?: Record<string, unknown>) {
    return api.post(`/erp/reports/${id}/export`, { format, params } satisfies ReportExportRequest, {
      responseType: 'blob'
    })
  },

  // ===== 收藏 =====
  getBookmarks() {
    return api.get('/erp/reports/bookmarks')
  },
  toggleBookmark(reportId: number): Promise<ApiResult<{ bookmarked: boolean }>> {
    return api.post(`/erp/reports/bookmarks/${reportId}`)
  },

  // ===== 数据源配置 =====
  getDataSources(): Promise<ApiResult> {
    return api.get('/erp/reports/datasources')
  },
  getDataSource(id: number): Promise<ApiResult> {
    return api.get(`/erp/reports/datasources/${id}`)
  },
  addDataSource(data: {
    name: string; displayName: string; dbType: string; connectionString: string;
    description?: string; sortOrder: number; isEnabled: boolean
  }): Promise<ApiResult> {
    return api.post('/erp/reports/datasources', data)
  },
  updateDataSource(id: number, data: {
    displayName: string; dbType: string; connectionString: string;
    description?: string; sortOrder: number; isEnabled: boolean
  }): Promise<ApiResult> {
    return api.put(`/erp/reports/datasources/${id}`, data)
  },
  deleteDataSource(id: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/datasources/${id}`)
  },
  testDataSource(data: { dbType: string; connectionString: string }): Promise<ApiResult> {
    return api.post('/erp/reports/datasources/test', data)
  },

  // ===== 业务员 =====
  getSalespersons(datasource?: string): Promise<ApiResult> {
    return api.get('/erp/reports/salespersons', { params: { datasource } })
  },
  getCurrentSalesperson(): Promise<ApiResult> {
    return api.get('/erp/reports/salespersons/current')
  },

  // ===== 业务员映射管理 =====
  getSalespersonMappings(): Promise<ApiResult> {
    return api.get('/erp/reports/salespersons/mappings')
  },
  saveSalespersonMapping(data: { employeeId: number; salespersonCode: string; salespersonName: string; type?: string }): Promise<ApiResult> {
    return api.post('/erp/reports/salespersons/mappings', data)
  },
  deleteSalespersonMapping(employeeId: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/salespersons/mappings/${employeeId}`)
  },

  // ===== 报表权限管理 =====
  /** 获取报表权限列表 */
  getReportPermissions(reportId: number): Promise<ApiResult<ReportPermission[]>> {
    return api.get(`/erp/reports/${reportId}/permissions`)
  },
  /** 检查当前用户是否有指定权限 */
  checkPermission(reportId: number, accessType = 'manage'): Promise<ApiResult> {
    return api.get(`/erp/reports/${reportId}/check-permission`, { params: { accessType } })
  },
  /** 获取可选用户/角色列表 */
  getPrincipalOptions(): Promise<ApiResult<PrincipalOption[]>> {
    return api.get('/erp/reports/permissions/principals')
  },
  /** 添加报表权限 */
  setReportPermission(reportId: number, data: { principalType: string; principalId: number; accessType: string }): Promise<ApiResult> {
    return api.post(`/erp/reports/${reportId}/permissions`, data)
  },
  /** 删除报表权限（层级：{id}/permissions/{permissionId}） */
  deleteReportPermission(reportId: number, permissionId: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/${reportId}/permissions/${permissionId}`)
  },

  // ===== 透视表配置 =====
  /** 获取透视表配置列表 */
  getPivotViews(reportId: number) {
    return api.get(`/erp/reports/${reportId}/pivots`)
  },
  /** 保存透视表配置（层级：{reportId}/pivots） */
  savePivotView(data: SavePivotViewRequest) {
    return api.post(`/erp/reports/${data.reportId}/pivots`, data)
  },
  /** 删除透视表配置（层级：{reportId}/pivots/{pivotViewId}） */
  deletePivotView(reportId: number, pivotViewId: number) {
    return api.delete(`/erp/reports/${reportId}/pivots/${pivotViewId}`)
  },

  // ===== 透视表共享管理 =====
  /** 获取共享目标列表 */
  getShares(pivotViewId: number): Promise<ApiResult<PivotViewShareDto[]>> {
    return api.get(`/erp/reports/pivots/${pivotViewId}/shares`)
  },
  /** 添加共享目标（指定用户或角色） */
  addShare(pivotViewId: number, data: PivotViewShareTargetRequest): Promise<ApiResult> {
    return api.post(`/erp/reports/pivots/${pivotViewId}/shares`, data)
  },
  /** 移除共享目标 */
  removeShare(pivotViewId: number, shareId: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/pivots/${pivotViewId}/shares/${shareId}`)
  },

  // ===== 报表配置导入导出（仅管理员） =====
  /** 导出全部报表配置为 JSON 文件 */
  exportReportsConfig() {
    return api.get('/erp/reports/export-config', { responseType: 'blob' })
  },
  /** 导入报表配置 JSON 文件 */
  importReportsConfig(file: File): Promise<ApiResult> {
    const formData = new FormData()
    formData.append('file', file)
    return api.post('/erp/reports/import-config', formData, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },

  // ===== 数据表视图格式配置（类似透视表样式保存/分享） =====
  /** 获取数据表视图列表 */
  getTableViews(reportId: number): Promise<ApiResult<ReportTableViewDto[]>> {
    return api.get(`/erp/reports/${reportId}/table-views`)
  },
  /** 保存数据表视图（层级：{reportId}/table-views） */
  saveTableView(data: SaveTableViewRequest): Promise<ApiResult> {
    return api.post(`/erp/reports/${data.reportId}/table-views`, data)
  },
  /** 删除数据表视图（层级：{reportId}/table-views/{viewId}） */
  deleteTableView(reportId: number, viewId: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/${reportId}/table-views/${viewId}`)
  },
  /** 获取数据表视图共享列表 */
  getTableViewShares(viewId: number): Promise<ApiResult<TableViewShareDto[]>> {
    return api.get(`/erp/reports/table-views/${viewId}/shares`)
  },
  /** 添加共享目标 */
  addTableViewShare(viewId: number, data: PivotViewShareTargetRequest): Promise<ApiResult> {
    return api.post(`/erp/reports/table-views/${viewId}/shares`, data)
  },
  /** 移除共享目标 */
  removeTableViewShare(viewId: number, shareId: number): Promise<ApiResult> {
    return api.delete(`/erp/reports/table-views/${viewId}/shares/${shareId}`)
  },

  // ===== 视图所有权转移（仅管理员） =====
  /** 查询报表下全部保存视图（表格+透视，转移管理用） */
  getAllViewsForTransfer(reportId: number): Promise<ApiResult<ReportAllViewsDto>> {
    return api.get(`/erp/reports/${reportId}/all-views`)
  },
  /** 转移单个表格视图所有权（原所有者自动获得共享访问） */
  transferTableView(viewId: number, targetUserId: number): Promise<ApiResult> {
    return api.put(`/erp/reports/table-views/${viewId}/transfer`, { targetUserId })
  },
  /** 转移单个透视表视图所有权 */
  transferPivotView(pivotViewId: number, targetUserId: number): Promise<ApiResult> {
    return api.put(`/erp/reports/pivots/${pivotViewId}/transfer`, { targetUserId })
  },
  /** 按报表批量转移表格视图所有权（来源用户 → 目标用户） */
  transferTableViewsBatch(reportId: number, data: { fromUserId: number; targetUserId: number }): Promise<ApiResult> {
    return api.put(`/erp/reports/${reportId}/table-views-transfer`, data)
  },
  /** 按报表批量转移透视表视图所有权（来源用户 → 目标用户） */
  transferPivotViewsBatch(reportId: number, data: { fromUserId: number; targetUserId: number }): Promise<ApiResult> {
    return api.put(`/erp/reports/${reportId}/pivot-views-transfer`, data)
  }
}

export interface ReportPivotDto {
  id: number
  reportId: number
  userId: number
  pivotName: string
  pivotParams: string
  isLast: boolean
  isDefault: boolean
  isShared: boolean
  creatorName?: string
  createdAt: string
  updatedAt: string
}

export interface SavePivotViewRequest {
  id?: number
  reportId: number
  pivotName: string
  pivotParams: string
  isDefault: boolean
  isLast: boolean
  creatorName?: string
}

export interface PivotViewShareDto {
  id: number
  pivotViewId: number
  targetType: string
  targetId: number
  targetName: string
  createdAt: string
}

export interface PivotViewShareTargetRequest {
  targetType: string
  targetId: number
}

// ===== 视图所有权转移 =====

export interface ReportViewTransferItem {
  autoid: number
  viewName: string
  userId: number
  creatorName: string
  isLast: boolean
  isShared: boolean
}

export interface ReportAllViewsDto {
  tableViews: ReportViewTransferItem[]
  pivotViews: ReportViewTransferItem[]
}

// ===== 数据表视图配置 =====

export interface ReportTableViewDto {
  id: number
  reportId: number
  userId: number
  viewName: string
  viewParams: string
  isLast: boolean
  isDefault: boolean
  isShared: boolean
  creatorName?: string
  createdAt: string
  updatedAt: string
}

export interface SaveTableViewRequest {
  id?: number
  reportId: number
  viewName: string
  viewParams: string
  isDefault: boolean
  isLast: boolean
  creatorName?: string
}

export interface TableViewShareDto {
  id: number
  viewId: number
  targetType: string
  targetId: number
  targetName: string
  createdAt: string
}

/** 报表权限项 */
export interface ReportPermission {
  id: number
  reportId: number
  principalType: string
  principalId: number
  principalName: string
  accessType: string
  createdAt: string
}

/** 可授权的主体选项（角色/用户） */
export interface PrincipalOption {
  id: number
  type: 'role' | 'user'
  name: string
}