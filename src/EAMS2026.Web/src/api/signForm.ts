import { api, type ApiResult } from '@/utils/request'

// ==================== 通用类型 ====================

export interface PagedResult<T> {
  items: T[]
  total: number
  page: number
  pageSize: number
}

// ==================== 签呈审批系统 ====================

export interface SignFormTemplateDto {
  id: number
  templateCode: string
  templateName: string
  category: string
  fieldsConfig: string
  layoutConfig: string
  layoutHtml: string | null
  layoutCss: string | null
  erpReadConfig: string | null
  erpWriteConfig: string | null
  isSystem: boolean
  version: number
  isEnabled: boolean
  updatedAt: string
}

export interface SignFormListItemDto {
  id: number
  formNo: string
  templateCode: string
  templateName: string
  title: string
  proposerName: string
  companyCode: string
  status: string
  approvedBy: string
  approvedAt: string | null
  createdAt: string
  createdBy: number
  customerInfo: string
  receiver: string
  attender: string
  reasonType: string
  region: string
  formDate: string
}

export interface SignFormDetailDto {
  id: number
  formNo: string
  templateCode: string
  templateName: string
  title: string
  contentData: string
  proposerId: number
  proposerName: string
  companyCode: string
  receiver: string
  attender: string
  ccList: string
  brandContinuation: string | null
  priceContinuation: string | null
  limitOrderNo: string
  shippingAddress: string
  freightPayer: string
  customerInfo: string
  status: string
  approvedBy: string
  approvedAt: string | null
  createdBy: number
  createdAt: string
  updatedBy: number
  updatedAt: string
  flowRecords: SignFormFlowDto[]
  erpLinks: SignFormErpLinkDto[]
}

export interface SignFormFlowDto {
  id: number
  userId: number
  userName: string
  roleType: string
  action: string
  comment: string
  operatedAt: string
}

export interface SignFormErpLinkDto {
  id: number
  linkType: string
  erpTable: string
  erpField: string
  erpKey: string
  erpCode: string
  action: string
  syncStatus: string
  syncResult: string | null
  syncAt: string | null
}

export interface SignFormCreateRequest {
  templateCode: string
  title: string
  contentData: string
  proposerId: number
  proposerName: string
  companyCode: string
  customerInfo?: string
  receiver: string
  attender: string
  ccList: string
  brandContinuation?: string
  priceContinuation?: string
  limitOrderNo: string
  shippingAddress: string
  freightPayer: string
}

export interface SignFormUpdateRequest {
  title: string
  contentData: string
  companyCode: string
  customerInfo?: string
  receiver: string
  attender: string
  ccList: string
  brandContinuation?: string
  priceContinuation?: string
  limitOrderNo: string
  shippingAddress: string
  freightPayer: string
}

export interface SignFormApproveRequest {
  comment: string
  signatory?: string
}

export interface SignFormListQuery {
  status?: string
  templateCode?: string
  proposerId?: number
  keyword?: string
  dateFrom?: string
  dateTo?: string
  page?: number
  pageSize?: number
}

export const signFormApi = {
  // 模板管理
  getTemplates(): Promise<ApiResult<SignFormTemplateDto[]>> {
    return api.get('/oa/sign-templates')
  },
  getAllTemplates(): Promise<ApiResult<SignFormTemplateDto[]>> {
    return api.get('/oa/sign-templates?all=true')
  },
  getTemplate(typeCode: string): Promise<ApiResult<SignFormTemplateDto>> {
    return api.get(`/oa/sign-templates/${typeCode}`)
  },
  createTemplate(data: Record<string, any>): Promise<ApiResult<SignFormTemplateDto>> {
    return api.post('/oa/sign-templates', data)
  },
  updateTemplate(typeCode: string, data: Record<string, any>): Promise<ApiResult<SignFormTemplateDto>> {
    return api.put(`/oa/sign-templates/${typeCode}`, data)
  },
  deleteTemplate(typeCode: string): Promise<ApiResult<void>> {
    return api.delete(`/oa/sign-templates/${typeCode}`)
  },

  // 签呈CRUD
  queryList(params: SignFormListQuery): Promise<ApiResult<PagedResult<SignFormListItemDto>>> {
    return api.get('/oa/sign-forms', { params })
  },
  getDetail(id: number): Promise<ApiResult<SignFormDetailDto>> {
    return api.get(`/oa/sign-forms/${id}`)
  },
  create(data: SignFormCreateRequest): Promise<ApiResult<SignFormDetailDto>> {
    return api.post('/oa/sign-forms', data)
  },
  update(id: number, data: SignFormUpdateRequest): Promise<ApiResult<void>> {
    return api.put(`/oa/sign-forms/${id}`, data)
  },
  delete(id: number): Promise<ApiResult<void>> {
    return api.delete(`/oa/sign-forms/${id}`)
  },

  // 审批流程
  submit(id: number): Promise<ApiResult<void>> {
    return api.post(`/oa/sign-forms/${id}/submit`)
  },
  approve(id: number, data: SignFormApproveRequest): Promise<ApiResult<void>> {
    return api.post(`/oa/sign-forms/${id}/approve`, data)
  },
  reject(id: number, data: SignFormApproveRequest): Promise<ApiResult<void>> {
    return api.post(`/oa/sign-forms/${id}/reject`, data)
  },
  withdraw(id: number): Promise<ApiResult<void>> {
    return api.post(`/oa/sign-forms/${id}/withdraw`)
  },
  enterPaperResult(id: number, data: SignFormApproveRequest): Promise<ApiResult<void>> {
    return api.post(`/oa/sign-forms/${id}/paper-result`, data)
  },

  // ERP参照
  queryProducts(keyword?: string, page?: number, pageSize?: number): Promise<ApiResult<any[]>> {
    return api.get('/oa/sign-forms/erp/products', { params: { keyword, page, pageSize } })
  },
  queryCustomers(keyword?: string): Promise<ApiResult<any[]>> {
    return api.get('/oa/sign-forms/erp/customers', { params: { keyword } })
  },
  getOrder(code: string): Promise<ApiResult<any>> {
    return api.get(`/oa/sign-forms/erp/orders/${code}`)
  },
  getOrderQuota(code: string): Promise<ApiResult<any>> {
    return api.get(`/oa/sign-forms/erp/orders/${code}/quota`)
  },
  getPricePolicy(productCode: string, cusCode?: string): Promise<ApiResult<any>> {
    return api.get('/oa/sign-forms/erp/price-policy', { params: { productCode, cusCode } })
  },

  // 联系人映射管理
  getContactMappings(type?: string): Promise<ApiResult<any[]>> {
    return api.get('/oa/sign-contact-mappings', { params: { type } })
  },
  getAvailableEmployees(): Promise<ApiResult<any[]>> {
    return api.get('/oa/sign-contact-mappings/available-employees')
  },
  addContactMapping(data: { employeeId: number; contactType: string; sortOrder?: number; manualName?: string; manualDept?: string }): Promise<ApiResult<void>> {
    return api.post('/oa/sign-contact-mappings', data)
  },
  removeContactMapping(id: number): Promise<ApiResult<void>> {
    return api.delete(`/oa/sign-contact-mappings/${id}`)
  },

  // 打印模板
  getPrintTemplates(typeCode: string): Promise<ApiResult<any[]>> {
    return api.get('/oa/print-templates', { params: { typeCode } })
  },
  getDefaultPrintTemplate(typeCode: string): Promise<ApiResult<any>> {
    return api.get('/oa/print-templates/default', { params: { typeCode } })
  },
  createPrintTemplate(data: Record<string, any>): Promise<ApiResult<void>> {
    return api.post('/oa/print-templates', data)
  },
  updatePrintTemplate(id: number, data: Record<string, any>): Promise<ApiResult<void>> {
    return api.put(`/oa/print-templates/${id}`, data)
  },
  deletePrintTemplate(id: number): Promise<ApiResult<void>> {
    return api.delete(`/oa/print-templates/${id}`)
  },
  renderPrintPreview(tplId: number, signFormId: number): Promise<ApiResult<string>> {
    return api.get(`/oa/print-templates/${tplId}/preview/${signFormId}`)
  },
  logPrint(tplId: number, signFormId: number): Promise<ApiResult<void>> {
    return api.post(`/oa/print-templates/${tplId}/print/${signFormId}`)
  },
  getPrintLogs(signFormId: number): Promise<ApiResult<any[]>> {
    return api.get(`/oa/print-logs/${signFormId}`)
  }
}

// ==================== 签呈系统配置 ====================

export interface SysConfigItem {
  id: number
  configKey: string
  configValue: string
  description: string
}

export const sysConfigApi = {
  /** 获取所有系统配置 */
  getAll(): Promise<ApiResult<SysConfigItem[]>> {
    return api.get('/system/config')
  },
  /** 更新指定配置项 */
  update(key: string, value: string): Promise<ApiResult<void>> {
    return api.put(`/system/config/${key}`, { configValue: value })
  }
}

// ==================== 模板导入导出 ====================

export interface TemplateExportDto {
  layoutHtml: string
  layoutCss: string
  printHtml: string
}

export const templateApi = {
  /** 导出 basic 模板 */
  export(): Promise<ApiResult<TemplateExportDto>> {
    return api.get('/oa/sign-forms/templates/export')
  },
  /** 导入预览（返回数据供前端渲染） */
  importPreview(data: TemplateExportDto): Promise<ApiResult<TemplateExportDto>> {
    return api.post('/oa/sign-forms/templates/import-preview', data)
  },
  /** 导入应用（写入数据库） */
  importApply(data: TemplateExportDto): Promise<ApiResult<void>> {
    return api.post('/oa/sign-forms/templates/import-apply', data)
  }
}

// ==================== 审批附件 ====================

export interface AttachmentItem {
  id: number
  signFormId: number
  fileName: string
  fileType: string
  fileSize: number
  uploadedBy: number
  uploadedAt: string
}

export const attachmentApi = {
  /** 上传审批附件 */
  upload(signFormId: number, file: File): Promise<ApiResult<{ id: number }>> {
    const formData = new FormData()
    formData.append('file', file)
    return api.post(`/oa/sign-forms/${signFormId}/attachments`, formData, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },
  /** 获取附件列表 */
  list(signFormId: number): Promise<ApiResult<AttachmentItem[]>> {
    return api.get(`/oa/sign-forms/${signFormId}/attachments`)
  },
  /** 下载附件 */
  downloadUrl(attachmentId: number): string {
    return `/api/oa/sign-form-attachments/${attachmentId}/download`
  },
  /** 通过 AJAX 下载附件（携带 JWT Token） */
  async downloadBlob(attachmentId: number): Promise<Blob> {
    const resp = await api.get(`/oa/sign-form-attachments/${attachmentId}/download`, {
      responseType: 'blob'
    })
    return resp as unknown as Blob
  },
  /** 删除附件 */
  remove(attachmentId: number): Promise<ApiResult<void>> {
    return api.delete(`/oa/sign-form-attachments/${attachmentId}`)
  }
}
