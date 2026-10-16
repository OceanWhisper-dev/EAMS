import { api, type ApiResult } from '@/utils/request'

// ==================== 发货签回（Web 化迁移自 WinFormsErpDispatchSignback） ====================

/** 签回主表行（U8 视图 dflview_signback_signbackMain） */
export interface DispatchSignbackMain {
  dlid: number
  cdlcode: string
  bReturnFlag: boolean
  cCusCode: string
  ccusname: string
  cCusAbbName?: string | null
  cShipAddress?: string | null
  cMemo?: string | null
  ccusperson?: string | null
  contactPhone?: string | null
  cMaker?: string | null
  dDate?: string | null
  /** 送货人（cdefine8） */
  sender?: string | null
  /** 送货日期（cdefine4） */
  senddate?: string | null
  /** 打印次数（cdefine5） */
  printCount?: number | null
  cPersonName?: string | null
  /** 签回状态：>0 未签回(=dlid)；<0 已签回/已结束(=-dlid)（cDefine15） */
  signback?: string | null
  dmodifysystime?: string | null
}

/** 签回明细行（U8 视图 dflview_signback_signbackDetails） */
export interface DispatchSignbackDetail {
  dlid: number
  cdlcode: string
  sender?: string | null
  senddate?: string | null
  idlsid?: number | null
  cinvcode?: string | null
  cinvname?: string | null
  cinvstd?: string | null
  iquantity?: number | null
  iNum?: number | null
  /** 签回数量 */
  fsumsignquantity?: number | null
  /** 签回件数 */
  fsumsignnum?: number | null
  dlsmemo?: string | null
  signback?: string | null
  cCusAbbName?: string | null
  cShipAddress?: string | null
  dlMemo?: string | null
  ccusperson?: string | null
  cPersonName?: string | null
  dDate?: string | null
}

/** 发货跟踪行（U8 视图 UFDispatchTracking1，中文列名） */
export interface DispatchTracking {
  tracking?: string | null
  退货标志?: boolean | null
  发货单号?: string | null
  发货日期?: string | null
  客户编码?: string | null
  客户名称?: string | null
  客户简称?: string | null
  发货地址?: string | null
  备注?: string | null
  客户经理?: string | null
  联系人?: string | null
  制单人?: string | null
  上级单号?: string | null
  原存货编码?: string | null
  存货编码?: string | null
  存货?: string | null
}

/** 送货人字典行（本库 PG erp_dispatch_operator） */
export interface DispatchOperator {
  id: number
  operatorCode: string
  operatorName: string
  operatorPhone?: string | null
  isSender: boolean
  isWarehouseManager?: boolean
  isPayee?: boolean
  orderIndex?: number | null
  isDeleted?: boolean
}

/** 派工请求 */
export interface DispatchAssignRequest {
  dlids: number[]
  sender?: string | null
  senddate?: string | null
}

/** 签回请求（单条明细） */
export interface DispatchSignbackRequest {
  dlid: number
  idlsid: number
  fsumsignquantity?: number | null
  fsumsignnum?: number | null
}

/** 发货结束请求 */
export interface DispatchOverRequest {
  dlcode: string
  topCode: string
  isOver: boolean
  reason: string
}

/** 签回主列表查询条件（派工/签回/查询三页签共用） */
export interface DispatchSignbackMainQuery {
  /** true=已签回 / false=未签回 */
  isSignback: boolean
  /** 发货单号模糊（可选） */
  cdlcode?: string
  /** 客户信息模糊：名称/简称/编码（可选） */
  cusName?: string
  /** 发货地址模糊（可选） */
  cShipAddress?: string
  /** 发货单日期起 YYYY-MM-DD（可选） */
  dateFrom?: string
  /** 发货单日期止 YYYY-MM-DD（可选） */
  dateTo?: string
  /** 送货状态：true=已送货 / false=未送货 / null=不过滤 */
  delivered?: boolean | null
}

/** 批量整单签回请求 */
export interface DispatchSignbackBatchRequest {
  dlids: number[]
}

/** 批量整单签回结果 */
export interface DispatchSignbackBatchResult {
  succeeded: number
  skipped: number
}

export const dispatchSignbackApi = {
  /** 签回主列表（条件：发货单号/客户信息/发货地址模糊 + 日期范围 + 送货状态） */
  queryMain(query: DispatchSignbackMainQuery): Promise<ApiResult<DispatchSignbackMain[]>> {
    return api.get('/erp/dispatch-signback/main', { params: query })
  },

  /** 签回明细（按发货单 dlid） */
  queryDetails(dlid: number): Promise<ApiResult<DispatchSignbackDetail[]>> {
    return api.get('/erp/dispatch-signback/details', { params: { dlid } })
  },

  /** 发货跟踪（发货结束用，按发货单号） */
  queryTracking(dlcode: string): Promise<ApiResult<DispatchTracking[]>> {
    return api.get('/erp/dispatch-signback/tracking', { params: { dlcode } })
  },

  /** 派工/取消派工 */
  assign(request: DispatchAssignRequest): Promise<ApiResult<number>> {
    return api.post('/erp/dispatch-signback/assign', request)
  },

  /** 签回登记（单条明细） */
  signback(request: DispatchSignbackRequest): Promise<ApiResult<string>> {
    return api.post('/erp/dispatch-signback/signback', request)
  },

  /** 整单签回（简化操作：全部明细按发货数量签回） */
  signbackAll(dlid: number): Promise<ApiResult<string>> {
    return api.post('/erp/dispatch-signback/signback-all', null, { params: { dlid } })
  },

  /** 批量整单签回（勾选的发货单逐单整单签回，已签回/已结束的自动跳过） */
  signbackAllBatch(dlids: number[]): Promise<ApiResult<DispatchSignbackBatchResult>> {
    return api.post('/erp/dispatch-signback/signback-all-batch', { dlids })
  },

  /** 取消签回（整单：明细清零、状态恢复未签回；已发货结束单据拒绝） */
  cancelSignback(dlid: number): Promise<ApiResult<string>> {
    return api.post('/erp/dispatch-signback/signback-cancel', null, { params: { dlid } })
  },

  /** 发货结束/取消结束 */
  over(request: DispatchOverRequest): Promise<ApiResult<string>> {
    return api.post('/erp/dispatch-signback/over', request)
  },

  /** 送货人字典（派工下拉用） */
  queryOperators(): Promise<ApiResult<DispatchOperator[]>> {
    return api.get('/erp/dispatch-signback/operators')
  },

  // ==================== 送货人字典维护（管理页） ====================

  /** 全部送货人（含非送货人/已删除，维护页用） */
  queryAllOperators(): Promise<ApiResult<DispatchOperator[]>> {
    return api.get('/erp/dispatch-signback/operators/all')
  },

  /** 新增送货人 */
  createOperator(op: Omit<DispatchOperator, 'id' | 'isDeleted'>): Promise<ApiResult<number>> {
    return api.post('/erp/dispatch-signback/operators', op)
  },

  /** 更新送货人 */
  updateOperator(op: DispatchOperator): Promise<ApiResult<string>> {
    return api.put('/erp/dispatch-signback/operators', op)
  },

  /** 软删除送货人 */
  deleteOperator(id: number): Promise<ApiResult<string>> {
    return api.delete(`/erp/dispatch-signback/operators/${id}`)
  }
}
