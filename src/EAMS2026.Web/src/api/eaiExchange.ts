import { api, type ApiResult } from '@/utils/request'

// ==================== 类型（对齐后端 EaiExchangeDto） ====================

/** EAI 单据目录项 */
export interface EaiVouchInfo {
  vouchName: string
  vouchFamily: string
  vouchDisplay: string
}

/** EAI 单据节点字段映射 */
export interface EaiVouchNodeInfo {
  name: string
  title: string
  field: string
}

/** 查询条件行 */
export interface EaiFilterRow {
  id: number
  accId?: string
  vouchName?: string
  filterField?: string | null
  filterComp?: string | null
  filterValue?: string | null
  filterLink?: string | null
  filterWhereScript?: string | null
  filterDisplay?: string | null
}

/** 值替换规则行 */
export interface EaiReplaceRow {
  id: number
  accId?: string
  vouchName?: string
  replNode: string
  replSrc?: string | null
  replDes?: string | null
  replIsRegex?: boolean | null
  replFromNode?: string | null
  replIndex?: number | null
}

/** 交换日志行 */
export interface EaiLogRow {
  id: number
  logDate: string
  logProc: string
  logVouch: string
  logImport: string
  logResult?: string | null
}

/** 查询测试结果 */
export interface EaiQueryTestResult {
  requestXml: string
  resultXml: string
  logId: number
}

/** 导入测试结果（结构化执行结果 + 响应原文） */
export interface EaiImportTestResult {
  success: boolean
  total: number
  succeedCount: number
  failCount: number
  message?: string | null
  resultXml: string
  logId: number
}

/** 比较运算符（对齐旧 Opertation.CompOperation） */
export const EAI_COMP_OPTIONS = ['=', '>', '<', '>=', '<=', '<>'] as const
/** 连接符（对齐旧 Opertation.LinkOperation） */
export const EAI_LINK_OPTIONS = ['', 'and', 'or'] as const
/** 导入操作类型 */
export const EAI_IMPORT_PROCS = ['Add', 'Edit', 'Delete'] as const

// ==================== API ====================

export const eaiExchangeApi = {
  /** EAI 外部账套列表（账套与导入目标账套下拉数据源；从当前配置 ERP 年度库读取） */
  getSenderAccounts(): Promise<ApiResult<string[]>> {
    return api.get('/erp/eai/sender-accounts')
  },

  /** 单据目录（UFMeta 元数据驱动） */
  getVouchs(accId: string): Promise<ApiResult<EaiVouchInfo[]>> {
    return api.get('/erp/eai/vouchs', { params: { accId } })
  },

  /** 节点字段映射（条件字段/替换节点下拉数据源） */
  getNodes(accId: string, vouchName: string): Promise<ApiResult<EaiVouchNodeInfo[]>> {
    return api.get('/erp/eai/nodes', { params: { accId, vouchName } })
  },

  /** 逐条查询条件 */
  getFilters(accId: string, vouchName: string): Promise<ApiResult<EaiFilterRow[]>> {
    return api.get('/erp/eai/filters', { params: { accId, vouchName } })
  },

  /** 查询条件整表保存（更新带 id、新增 id=0、删除未提交行） */
  saveFilters(accId: string, vouchName: string, filters: EaiFilterRow[]): Promise<ApiResult<null>> {
    return api.post('/erp/eai/filters', { accId, vouchName, filters })
  },

  /** SQL 脚本条件（单条，无则 null） */
  getWhereScript(accId: string, vouchName: string): Promise<ApiResult<EaiFilterRow | null>> {
    return api.get('/erp/eai/where-script', { params: { accId, vouchName } })
  },

  /** SQL 脚本条件保存（换行折叠为空格；空脚本=清除） */
  saveWhereScript(accId: string, vouchName: string, script: string | null): Promise<ApiResult<null>> {
    return api.post('/erp/eai/where-script', { accId, vouchName, script })
  },

  /** 值替换规则 */
  getReplaces(accId: string, vouchName: string): Promise<ApiResult<EaiReplaceRow[]>> {
    return api.get('/erp/eai/replaces', { params: { accId, vouchName } })
  },

  /** 值替换规则整表保存 */
  saveReplaces(accId: string, vouchName: string, replaces: EaiReplaceRow[]): Promise<ApiResult<null>> {
    return api.post('/erp/eai/replaces', { accId, vouchName, replaces })
  },

  /** 查询测试（mode: conditions=逐条条件 / script=SQL脚本） */
  queryTest(accId: string, vouchName: string, mode: 'conditions' | 'script'): Promise<ApiResult<EaiQueryTestResult>> {
    return api.post('/erp/eai/query-test', { accId, vouchName, mode })
  },

  /** 导入测试（Add/Edit/Delete 直接写 U8 单据） */
  importTest(request: { accId: string; vouchName: string; proc: string; senderAccId: string; xml: string }): Promise<ApiResult<EaiImportTestResult>> {
    return api.post('/erp/eai/import-test', request)
  },

  /** 日志分页 */
  getLogs(params: {
    dateFrom?: string
    dateTo?: string
    vouchName?: string
    proc?: string
    keyword?: string
    page?: number
    pageSize?: number
  }): Promise<ApiResult<{ rows: EaiLogRow[]; total: number }>> {
    return api.get('/erp/eai/logs', { params })
  },

  /** 日志详情（请求/响应全文，回放用） */
  getLog(id: number): Promise<ApiResult<EaiLogRow | null>> {
    return api.get(`/erp/eai/logs/${id}`)
  }
}
