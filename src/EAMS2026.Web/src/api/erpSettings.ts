import { api, type ApiResult } from '@/utils/request'

/** 数据源配置 DTO（与后端 ReportDataSourceDto 对齐） */
export interface DataSourceDto {
  id: number
  name: string
  displayName: string
  dbType: string
  connectionString: string
  description?: string
  sortOrder: number
  isEnabled: boolean
}

/** 当前登录用户的业务员信息 */
export interface CurrentSalespersonDto {
  isSalesperson: boolean
  salespersonCode?: string
  type?: string
}

/** 业务员映射行（与 SalespersonMap 视图字段一致） */
export interface SalespersonMappingDto {
  employeeId: number
  employeeName: string
  employeeNo: string
  departmentName?: string
  salespersonCode: string
  salespersonName: string
  type: string
  createdAt: string
}

/**
 * ERP 设置 API
 * 提供数据源配置、业务员映射等共享设置
 * 报表模块与单据修改模块共用
 */
export const erpSettingsApi = {
  // ===== 数据源 =====
  getDataSources(): Promise<ApiResult<DataSourceDto[]>> {
    return api.get('/erp/settings/datasources')
  },
  getDataSource(id: number): Promise<ApiResult<DataSourceDto>> {
    return api.get(`/erp/settings/datasources/${id}`)
  },
  addDataSource(data: {
    name: string
    displayName?: string
    dbType: string
    connectionString: string
    description?: string
    sortOrder?: number
    isEnabled?: boolean
  }): Promise<ApiResult<number>> {
    return api.post('/erp/settings/datasources', data)
  },
  updateDataSource(id: number, data: Record<string, any>): Promise<ApiResult> {
    return api.put(`/erp/settings/datasources/${id}`, data)
  },
  deleteDataSource(id: number): Promise<ApiResult> {
    return api.delete(`/erp/settings/datasources/${id}`)
  },
  testDataSource(data: { id?: number; dbType: string; connectionString: string }): Promise<ApiResult<unknown>> {
    return api.post('/erp/settings/datasources/test', data)
  },

  // ===== 业务员映射 =====
  getSalespersonMappings(): Promise<ApiResult<SalespersonMappingDto[]>> {
    return api.get('/erp/settings/salespersons/mappings')
  },
  saveSalespersonMapping(data: {
    employeeId: number
    salespersonCode: string
    salespersonName: string
    type?: string
  }): Promise<ApiResult> {
    return api.post('/erp/settings/salespersons/mappings', data)
  },
  deleteSalespersonMapping(employeeId: number): Promise<ApiResult> {
    return api.delete(`/erp/settings/salespersons/mappings/${employeeId}`)
  },
  getCurrentSalesperson(): Promise<ApiResult<CurrentSalespersonDto>> {
    return api.get('/erp/settings/salespersons/current')
  },

  // ===== 业务员列表（从映射表读取，供下拉框使用）=====
  getSalespersons(): Promise<ApiResult<Array<{ code: string; name: string }>>> {
    return api.get('/erp/settings/salespersons')
  }
}
