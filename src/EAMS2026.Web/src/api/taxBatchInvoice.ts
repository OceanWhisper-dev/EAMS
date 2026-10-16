import { api, type ApiResult, type PagedData } from '@/utils/request'

// ==================== 未开票发货单查询 ====================

export interface TaxDispatchForBatchQueryParam {
  dateFrom?: string
  dateTo?: string
  cusName?: string
  cdlcode?: string
  page?: number
  pageSize?: number
}

/** 未开票发货单行（勾选粒度=idlsid，含本地开票基础信息补全） */
export interface UninvoicedDispatchRow {
  taxAutoid?: string | null
  cdlcode: string
  ddate?: string | null
  ccuscode: string
  ccusname: string
  cwhName?: string | null
  cinvcode: string
  cinvname: string
  cinvstd?: string | null
  iquantity?: number | null
  cComUnitName?: string | null
  iTaxUnitPrice?: number | null
  iSum?: number | null
  dlsMemo?: string | null
  cVerifier?: string | null
  ccusperson?: string | null
  dlssocode?: string | null
  cMaker?: string | null
  cPersonName?: string | null
  cMemo?: string | null
  cinvccode?: string | null
  itaxrate?: number | null
  idlsid: number
  cinvcname?: string | null
  goodsTaxCode?: string | null
  customerCategoryName?: string | null
  customerName?: string | null
  taxpayerID?: string | null
  shortCode?: number | null
  address?: string | null
  phone?: string | null
  bankName?: string | null
  bankAccountNumber?: string | null
  email?: string | null
  isDefaultAddress?: string | null
  /** 折扣质疑：存货分类=0002 且 金额>0 */
  isZk: boolean
}

// ==================== 批次 ====================

export interface TaxBatchItem {
  idlsid: number
  /** 发票流水号（手工录入；同一流水号的多行归并开具一张税票） */
  taxAutoid: string
  cdlcode: string
  ddate?: string | null
  ccuscode?: string
  ccusname?: string
  cinvcode?: string
  cinvname?: string
  cinvstd?: string | null
  quantity?: number | null
  unitPrice?: number | null
  sum?: number | null
  taxRate?: number | null
  cinvccode?: string | null
  memo?: string | null
}

export interface TaxBatchCreateRequest {
  dateFrom?: string | null
  dateTo?: string | null
  items: TaxBatchItem[]
}

export interface TaxBatchResultSet {
  resultSet: number
  rows: Record<string, unknown>[]
}

export interface TaxBatchDto {
  id: number
  checkTime: string
  batchNo: string
  dateFrom?: string | null
  dateTo?: string | null
  totalCount: number
  resultCount: number
  zkWarnCount: number
  status: string
  createdAt: string
  details: (TaxBatchItem & { id: number; batchId: number; isZk: boolean })[]
  resultSets: TaxBatchResultSet[]
}

export interface TaxBatchGenerateResult {
  batchId: number
  resultCount: number
  zkWarnCount: number
}

// ==================== 模板 ====================

export interface TaxTemplateColumnMap {
  templateId: number
  sheetIndex: number
  templateCol: string
  templateColIdx: number
  resultSet?: number | null
  sourceField?: string | null
  mapStatus: string
}

export interface TaxTemplate {
  id: number
  name: string
  versionNo: string
  fileName: string
  sheetCount: number
  /** 业务 sheet 名列表（如 1-发票基本信息 / 2-发票明细信息，排除下拉字典 sheet） */
  sheetNames: string[]
  active: boolean
  createdAt: string
  columnMaps: TaxTemplateColumnMap[]
}

/** SP 输出列字段字典（模板映射人工核对用） */
export interface TaxFieldDict {
  resultSet: number
  fieldName: string
  label: string
}

// ==================== 基础数据 ====================

export interface TaxGoodsTaxCode {
  cinvccode: string
  cinvcname: string
  goodsTaxCode: string
}

export interface TaxCustomerInfo {
  autoid: number
  customerName: string
  taxpayerId: string
  shortCode?: number | null
  address: string
  phone: string
  bankName: string
  bankAccountNumber: string
  email: string
  isDefaultAddress: string
  customerCategoryName: string
}

export interface TaxBaseDataImportResult {
  total: number
  success: number
  errors: string[]
}

/** 检查修复 U8 未修复项明细 */
export interface TaxU8RepairItem {
  /** 主键标识：商品=存货分类编码 cinvccode；客户=客户名称 */
  key: string
  /** 本地期望值（商品=税收分类编码；客户=本地开票信息摘要） */
  expected: string
  /** U8 当前值（预留：当前实现未回读 U8 原值，恒为空） */
  u8Current?: string | null
  /** 未修复原因：U8 中未找到 / 更新影响 0 行 */
  reasonText: string
}

/** 检查修复 U8 结果（回填数 + 未修复数 + 未修复明细列表） */
export interface TaxU8RepairResult {
  repaired: number
  mismatch: number
  unrepaired: TaxU8RepairItem[]
}

// ==================== API 方法 ====================

export const taxBatchInvoiceApi = {
  /** 查询未开票发货单（日期参数化，补全本地开票基础信息） */
  queryDispatch(params: TaxDispatchForBatchQueryParam): Promise<ApiResult<PagedData<UninvoicedDispatchRow>>> {
    return api.get('/erp/tax-invoice/batch/dispatch', { params })
  },

  /** 查询已生成批次的 idlsid 集合（前端颜色警示） */
  getGeneratedIdlsids(dateFrom?: string, dateTo?: string): Promise<ApiResult<number[]>> {
    return api.get('/erp/tax-invoice/batch/generated-idlsids', { params: { dateFrom, dateTo } })
  },

  /** 创建批次（勾选明细） */
  createBatch(request: TaxBatchCreateRequest): Promise<ApiResult<{ batchId: number }>> {
    return api.post('/erp/tax-invoice/batch', request)
  },

  /** 执行生成（写 U8 中间表 → 调 SP → 结果落库） */
  generate(id: number): Promise<ApiResult<TaxBatchGenerateResult>> {
    return api.post(`/erp/tax-invoice/batch/${id}/generate`)
  },

  /** 批次详情 */
  getBatch(id: number): Promise<ApiResult<TaxBatchDto>> {
    return api.get(`/erp/tax-invoice/batch/${id}`)
  },

  /** 批次历史 */
  listBatches(page: number, pageSize: number): Promise<ApiResult<PagedData<TaxBatchDto>>> {
    return api.get('/erp/tax-invoice/batch', { params: { page, pageSize } })
  },

  /** 按模板版本导出开票 xlsx（返回文件流） */
  exportBatch(id: number, templateId: number): Promise<Blob> {
    return api.post(`/erp/tax-invoice/batch/${id}/export`, null, {
      params: { templateId },
      responseType: 'blob'
    })
  },

  /** 上传模板 xlsx（解析表头+自动映射，返回待人工核对草案） */
  uploadTemplate(file: File): Promise<ApiResult<TaxTemplate>> {
    const formData = new FormData()
    formData.append('file', file)
    return api.post('/erp/tax-invoice/batch/template/upload', formData, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },

  /** 保存人工核对后的列映射 */
  saveMapping(templateId: number, mappings: TaxTemplateColumnMap[]): Promise<ApiResult<string>> {
    return api.post(`/erp/tax-invoice/batch/template/${templateId}/mapping`, mappings)
  },

  /** 模板列表 */
  listTemplates(): Promise<ApiResult<TaxTemplate[]>> {
    return api.get('/erp/tax-invoice/batch/template/list')
  },

  /** 删除模板（含列映射） */
  deleteTemplate(templateId: number): Promise<ApiResult<string>> {
    return api.delete(`/erp/tax-invoice/batch/template/${templateId}`)
  },

  /** 切换生效模板版本 */
  activateTemplate(templateId: number): Promise<ApiResult<string>> {
    return api.post(`/erp/tax-invoice/batch/template/${templateId}/activate`)
  },

  /** 字段字典列表（模板映射人工核对用） */
  listFieldDict(): Promise<ApiResult<TaxFieldDict[]>> {
    return api.get('/erp/tax-invoice/batch/template/field-dict')
  },

  /** 商品税收编码列表 */
  listGoods(keyword?: string, page = 1, pageSize = 20): Promise<ApiResult<PagedData<TaxGoodsTaxCode>>> {
    return api.get('/erp/tax-invoice/batch/base-data/goods', { params: { keyword, page, pageSize } })
  },

  /** 单个保存商品税收编码（新增或按 cinvccode 更新） */
  saveGoods(item: TaxGoodsTaxCode): Promise<ApiResult<string>> {
    return api.post('/erp/tax-invoice/batch/base-data/goods', item)
  },

  /** 删除商品税收编码 */
  deleteGoods(cinvccode: string): Promise<ApiResult<string>> {
    return api.delete(`/erp/tax-invoice/batch/base-data/goods/${encodeURIComponent(cinvccode)}`)
  },

  /** 检查修复 U8 存货档案 cinvdefine5（以本地为准覆盖写；U8 中未找到的仅统计） */
  repairGoodsU8(): Promise<ApiResult<TaxU8RepairResult>> {
    return api.post('/erp/tax-invoice/batch/base-data/goods/repair-u8')
  },

  /** 客户开票信息列表 */
  listCustomers(keyword?: string, page = 1, pageSize = 20): Promise<ApiResult<PagedData<TaxCustomerInfo>>> {
    return api.get('/erp/tax-invoice/batch/base-data/customer', { params: { keyword, page, pageSize } })
  },

  /** 单个保存客户开票信息（新增或按 autoid 更新） */
  saveCustomer(item: TaxCustomerInfo): Promise<ApiResult<string>> {
    return api.post('/erp/tax-invoice/batch/base-data/customer', item)
  },

  /** 删除客户开票信息 */
  deleteCustomer(autoid: number): Promise<ApiResult<string>> {
    return api.delete(`/erp/tax-invoice/batch/base-data/customer/${autoid}`)
  },

  /** 检查修复 U8 客户档案 Customer（以本地为准覆盖写，同名多行全部更新；匹配 0 行仅统计） */
  repairCustomerU8(): Promise<ApiResult<TaxU8RepairResult>> {
    return api.post('/erp/tax-invoice/batch/base-data/customer/repair-u8')
  },

  /** Excel 批量导入基础数据（type=goods|customer） */
  importBaseData(file: File, type: string): Promise<ApiResult<TaxBaseDataImportResult>> {
    const formData = new FormData()
    formData.append('file', file)
    return api.post('/erp/tax-invoice/batch/base-data/import', formData, {
      params: { type },
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },

  /** 读取基础数据导入列名映射（type=goods|customer，未配置时返回默认官方列名） */
  getBaseDataColumnMap(type: string): Promise<ApiResult<Record<string, string>>> {
    return api.get('/erp/tax-invoice/batch/base-data/column-map', { params: { type } })
  },

  /** 保存基础数据导入列名映射（Excel 列名 → 目标字段） */
  saveBaseDataColumnMap(type: string, map: Record<string, string>): Promise<ApiResult<boolean>> {
    return api.put('/erp/tax-invoice/batch/base-data/column-map', map, { params: { type } })
  },

  /** 清空基础数据（type=goods|customer；仅税票管理员，需确认标记） */
  clearBaseData(type: string, confirmToken: string): Promise<ApiResult<number>> {
    return api.delete('/erp/tax-invoice/batch/base-data/clear', { params: { type, confirmToken } })
  }
}
