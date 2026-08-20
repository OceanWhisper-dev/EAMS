import { api, type ApiResult, type PagedData } from '@/utils/request'

// ==================== 类型定义 ====================

/** 税票查询参数 */
export interface TaxQueryParam {
  sdphm?: string
  fphm?: string
  gfmc?: string
  kprqFrom?: string
  kprqTo?: string
  /** 核销状态: true=已核销, false=未核销, 不传=全部 */
  verified?: boolean
  page: number
  pageSize: number
}

/** 税票查询视图行 */
export interface TaxInvoiceViewRow {
  taxId: number
  sdphm: string
  kprq: string | null
  gfmc: string
  gfsh: string
  total: number | null
  fpzl: string
  lbdm: string
  hjje: number | null
  hjse: number | null
  bz: string
  kpr: string
  fhr: string
  skr: string
  zfbz: boolean
  verified: boolean
  xh: number | null
  spmc: string
  ggxh: string
  jldw: string
  dj: number | null
  sl: number | null
  je: number | null
  slv: number | null
  se: number | null
}

/** 税票核销视图行 */
export interface TaxVerificationViewRow {
  id: number
  sdphm: string
  kprq: string | null
  gfmc: string
  jshj: number | null
  bz: string
  vMid: number | null
  vmTaxVeriDestVouchType: string | null
  vmTaxVeriDestCode: string | null
  vmTaxVeriDestId: number | null
  vmVerificationJe: number | null
  vmTaxVeriSrcJe: number | null
}

/** 未开票发货单查询参数 */
export interface TaxDispatchQueryParam {
  dateFrom?: string
  dateTo?: string
  cusName?: string
  cusContact?: string
  /** true=已开票, false=未开票 */
  taxed: boolean
  page: number
  pageSize: number
}

/** 发货单搜索参数（核销弹窗"发货单搜索"tab） */
export interface TaxDispatchSearchParam {
  /** 发货单号（模糊匹配） */
  cdlCode?: string
  /** 客户信息（名称/编码模糊匹配） */
  cusName?: string
  page: number
  pageSize: number
}

/** 发货单搜索结果行 */
export interface TaxDispatchSearchRowDto {
  dlid: number
  cdlCode: string
  ccusCode: string
  ccusName: string
  ddate: string | null
  erpJe: number | null
  /** 税票号（非空=已开票） */
  cDefine12: string | null
  /** 是否已核销（勾选核销时禁用） */
  verified: boolean
}

/** 未开票发货单视图行 */
export interface DispatchForTaxDto {
  cdlcode: string
  ccuscode: string
  ccusname: string
  cCusRegCode: string | null
  cShipAddress: string | null
  mainMemo: string | null
  ccusperson: string | null
  ddate: string | null
  bReturnFlag: boolean | null
  cPersonName: string | null
  cMaker: string | null
  /** 自定义字段12（税票号，非空=已开票） */
  cDefine12: string | null
  cDefine1: string | null
  detailMemo: string | null
  taxCode: string | null
  cinvcode: string
  cinvname: string
  cinvstd: string | null
  iTaxRate: number | null
  cComUnitName: string | null
  iquantity: number | null
  inum: number | null
  iTaxUnitPrice: number | null
  iSum: number | null
}

/** 税票导入结果 */
export interface TaxImportResult {
  total: number
  savedCount: number
  verifiedCount: number
  unverifiedSdphm: string[]
  /** 备注单据尾号匹配到多条候选、无法唯一确认的税票（需人工核销） */
  ambiguousSdphm: string[]
  notExistErp: string
  /** 导入失败的税票（数电票号码 → 失败原因），单张失败不中断整体导入 */
  failReasons: Record<string, string>
}

/** 税票详情（主表+明细+ERP关联） */
export interface TaxInvoiceDetailDto {
  main: TaxBillMain
  details: TaxBillDetail[]
  taxRefErps: TaxRefErp[]
}

export interface TaxBillMain {
  id: number
  sdphm: string
  fphm: string
  djh: string
  fpzl: string
  lbdm: string
  kprq: string | null
  gfmc: string
  gfsh: string
  hjje: number | null
  hjse: number | null
  jshj: number | null
  bz: string
  kpr: string
  fhr: string
  skr: string
  zfbz: boolean
  zsfp: boolean
  fpzt: string
}

export interface TaxBillDetail {
  id: number
  billId: number
  xh: number | null
  spmc: string
  ggxh: string
  jldw: string
  dj: number | null
  sl: number | null
  je: number | null
  slv: number | null
  se: number | null
  jshj: number | null
  sdphm: string
}

export interface TaxRefErp {
  id: number
  taxId: number
  erpCode: string
  erpJe: number | null
  erpCusName: string
  erpDate: string | null
  erpVouchType: string
  taxErpCode: string
  erpMainId: number
  verified: boolean
  taxDate: string | null
  fphm: string
}

/** 全连通聚合组（多票×多单） */
export interface TaxVerifyGroupDto {
  taxes: TaxVerifyGroupTaxDto[]
  dispatches: TaxVerifyGroupDispatchDto[]
}

export interface TaxVerifyGroupTaxDto {
  taxId: number
  sdphm: string
  fphm: string
  kprq: string | null
  gfmc: string
  jshj: number | null
  bz: string
}

export interface TaxVerifyGroupDispatchDto {
  erpMainId: number
  erpCode: string
  erpVouchType: string
  erpCusName: string
  erpJe: number | null
  erpDate: string | null
  verifiedJe: number | null
  relations: TaxVerifyGroupRelationDto[]
  details: ErpDispatchDetailDto[]
}

/** ERP发货单明细（含存货型号） */
export interface ErpDispatchDetailDto {
  idLsId: number
  dlid: number
  cInvCode: string
  cInvName: string
  cInvStd: string | null
  iQuantity: number | null
  iSum: number | null
  cDefine26: string | null
  cDefine27: string | null
}

export interface TaxVerifyGroupRelationDto {
  taxId: number
  taxSdphm: string
  taxJshj: number | null
  verified: boolean
}

export interface TaxVerifyBatchItem {
  taxId: number
  erpMainId: number
  vouchType: string
  verification: boolean
}

export interface TaxVerifyBatchResult {
  total: number
  success: number
  fail: number
  errors: string[]
}

// ==================== API 方法 ====================

export const taxInvoiceApi = {
  /** 导入数电票平台导出的 xlsx */
  importFile(file: File): Promise<ApiResult<TaxImportResult>> {
    const formData = new FormData()
    formData.append('file', file)
    return api.post('/erp/tax-invoice/import', formData, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },

  /** 条件查询税票 */
  queryInvoices(params: TaxQueryParam): Promise<ApiResult<PagedData<TaxInvoiceViewRow>>> {
    return api.get('/erp/tax-invoice/invoices', { params })
  },

  /** 条件查询税票核销视图 */
  queryVerifications(params: TaxQueryParam): Promise<ApiResult<PagedData<TaxVerificationViewRow>>> {
    return api.get('/erp/tax-invoice/verifications', { params })
  },

  /** 按ID查询税票详情 */
  getTaxInvoice(id: number): Promise<ApiResult<TaxInvoiceDetailDto>> {
    return api.get(`/erp/tax-invoice/${id}`)
  },

  /** 查询未开票发货单 */
  queryDispatchForTax(params: TaxDispatchQueryParam): Promise<ApiResult<PagedData<DispatchForTaxDto>>> {
    return api.get('/erp/tax-invoice/dispatch-for-tax', { params })
  },

  /** 按发货单号/客户信息搜索发货单（核销弹窗发货单搜索） */
  searchDispatches(params: TaxDispatchSearchParam): Promise<ApiResult<PagedData<TaxDispatchSearchRowDto>>> {
    return api.get('/erp/tax-invoice/dispatch-search', { params })
  },

  /** 获取税票的ERP关联列表 */
  getTaxRefErps(id: number): Promise<ApiResult<TaxRefErp[]>> {
    return api.get(`/erp/tax-invoice/${id}/ref-erps`)
  },

  /** 全连通聚合查询（多票×多单，批量核对/核销） */
  getVerifyGroup(taxId: number): Promise<ApiResult<TaxVerifyGroupDto>> {
    return api.get(`/erp/tax-invoice/verify-group/${taxId}`)
  },

  /** 批量核销/取消核销 */
  batchVerify(items: TaxVerifyBatchItem[]): Promise<ApiResult<TaxVerifyBatchResult>> {
    return api.post('/erp/tax-invoice/verify/batch', { items })
  },

  /** 手工核销/取消核销 */
  updateVerification(id: number, data: {
    erpMainId: number
    vouchType: string
    verification: boolean
  }): Promise<ApiResult<string>> {
    return api.put(`/erp/tax-invoice/${id}/ref-erps/verification`, data)
  },

  /** 删除税票-ERP关联 */
  deleteTaxRefErp(id: number, erpMainId: number): Promise<ApiResult<string>> {
    return api.delete(`/erp/tax-invoice/${id}/ref-erps/${erpMainId}`)
  }
}
