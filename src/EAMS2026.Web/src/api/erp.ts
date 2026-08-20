import { api, type ApiResult } from '@/utils/request'

// ==================== 通用类型 ====================

export interface PagedResult<T> {
  items: T[]
  total: number
  page: number
  pageSize: number
}

// ==================== 类型定义 ====================

export interface VouchQueryParam {
  cusCode?: string
  cusName?: string
  cusAbbName?: string
  cusContact?: string
  cusPPerson?: string
  cusPhone?: string
  cusMobile?: string
  cusAddr?: string
  vouchCode?: string
  vouchDateFrom?: string
  vouchDateTo?: string
  verifierStatus?: string
  page: number
  pageSize: number
}

export interface OrderDto {
  soid: number
  csoCode: string
  soDate: string | null
  soCusCode: string
  soCusName: string
  cPersonName: string | null
  orderDetails: OrderDetailDto[]
  dispatches: DispatchDto[]
}

export interface OrderDetailDto {
  soInvCode: string | null
  soInvName: string | null
  soInvStd: string | null
  soQuantity: number
}

export interface DispatchDto {
  dlid: number
  cdlCode: string
  dlDate: string | null
  dlCusCode: string
  dlCusName: string
  cVerifier: string | null
  dispatchDetails: DispatchDetailDto[]
}

export interface DispatchDetailDto {
  dlInvCode: string | null
  dlInvName: string | null
  dlInvStd: string | null
  dlQuantity: number
}

export interface UnverifiedDispatchRow {
  dlid: number
  cdlCode: string
  cusCode: string
  cusName: string
  dDate: string | null
  cVerifier: string | null
  cPersonName: string | null
}

export interface UpdateCustomerRequest {
  soid?: number
  dlid?: number
  newCusCode: string
  newCusName: string
  oldCusCode?: string
  oldCusName?: string
  syncDispatches: boolean
}

export interface UpdateDateRequest {
  dlCode?: string
  dlid?: number
  newDate: string
}

export interface BatchUpdateCustomerRequest {
  dlids: number[]
  newCusCode: string
  newCusName: string
  oldCusCode?: string
  oldCusName?: string
}

export interface BatchUpdateDateRequest {
  dlids: number[]
  newDate: string
  autoCalculate: boolean
}

export interface BatchUpdateResult {
  totalCount: number
  successCount: number
  failCount: number
  failures: BatchFailItem[]
}

export interface BatchFailItem {
  dlid: number
  dlCode: string
  errorMessage: string
}

export interface CustomerRef {
  cusCode: string
  cusName: string
}

export interface VouchModifyLog {
  id: number
  vouchType: string
  vouchId: number
  vouchCode: string
  fieldName: string
  oldValue: string | null
  newValue: string | null
  operatorId: number
  operatorName: string
  operateAt: string
  status: string
  errorMsg: string | null
}

// ==================== API 方法 ====================

export const vouchModifyApi = {
  // 查询
  queryOrders(params: VouchQueryParam): Promise<ApiResult<PagedResult<OrderDto>>> {
    return api.get('/erp/vouch-modify/orders', { params })
  },
  queryDispatches(params: VouchQueryParam): Promise<ApiResult<PagedResult<DispatchDto>>> {
    return api.get('/erp/vouch-modify/dispatches', { params })
  },
  queryUnverifiedDispatches(params: VouchQueryParam): Promise<ApiResult<PagedResult<UnverifiedDispatchRow>>> {
    return api.get('/erp/vouch-modify/unverified-dispatches', { params })
  },
  getDispatch(dlcode: string): Promise<ApiResult<DispatchDto>> {
    return api.get(`/erp/vouch-modify/dispatch/${dlcode}`)
  },
  hasVerifiedDispatches(soid: number): Promise<ApiResult<{ hasVerified: boolean }>> {
    return api.get(`/erp/vouch-modify/orders/${soid}/has-verified-dispatches`)
  },

  // 修改
  updateOrderCustomer(data: UpdateCustomerRequest): Promise<ApiResult<{ message: string }>> {
    return api.put('/erp/vouch-modify/order/customer', data)
  },
  updateDispatchCustomer(data: UpdateCustomerRequest): Promise<ApiResult<{ message: string }>> {
    return api.put('/erp/vouch-modify/dispatch/customer', data)
  },
  updateDispatchDate(data: UpdateDateRequest): Promise<ApiResult<{ message: string }>> {
    return api.put('/erp/vouch-modify/dispatch/date', data)
  },
  batchUpdateDispatchDate(data: BatchUpdateDateRequest): Promise<ApiResult<BatchUpdateResult>> {
    return api.put('/erp/vouch-modify/dispatch/date/batch', data)
  },
  batchUpdateDispatchCustomer(data: BatchUpdateCustomerRequest): Promise<ApiResult<BatchUpdateResult>> {
    return api.put('/erp/vouch-modify/dispatch/customer/batch', data)
  },

  // 客户参照
  getCustomerRef(code: string): Promise<ApiResult<CustomerRef>> {
    return api.get(`/erp/vouch-modify/customer-ref/${code}`)
  },

  // 日志查询
  queryLogs(params: {
    vouchType?: string
    operatorId?: number
    from?: string
    to?: string
    vouchCode?: string
    fieldName?: string
    newValue?: string
    oldValue?: string
    page?: number
    pageSize?: number
  }): Promise<ApiResult<PagedResult<VouchModifyLog>>> {
    return api.get('/erp/vouch-modify/logs', { params })
  },

  // 业务员
  getSalespersons(): Promise<ApiResult<{ code: string; name: string }[]>> {
    return api.get('/erp/vouch-modify/salespersons')
  }
}

// ==================== 发货单删除保护 ====================

export interface DelDispatchStatus {
  triggerExists: boolean
  isProtectionEnabled: boolean
  database: string
  triggerName: string
  errorMessage?: string | null
}

export interface DelDispatchPreview {
  targetProtectionEnabled: boolean
  currentProtectionEnabled: boolean
  changedCount: number
  changedLines: string[]
  summary: string
}

export const delDispatchApi = {
  /** 获取发货单删除保护状态 */
  getStatus(): Promise<ApiResult<DelDispatchStatus>> {
    return api.get('/erp/del-dispatch/status')
  },
  /** 预览切换（不执行） */
  previewToggle(enableProtection: boolean): Promise<ApiResult<DelDispatchPreview>> {
    return api.post('/erp/del-dispatch/preview-toggle', { enableProtection })
  },
  /** 执行切换 */
  toggle(enableProtection: boolean): Promise<ApiResult<string>> {
    return api.post('/erp/del-dispatch/toggle', { enableProtection })
  },
  /** 一键创建触发器 */
  createTrigger(): Promise<ApiResult<string>> {
    return api.post('/erp/del-dispatch/create-trigger')
  }
}
