import { api, type ApiResult } from '@/utils/request'

// ==================== 来电聚合页（P2） ====================
// 客户端来电弹窗点击直达 /phone/call?phone=xxx

export interface PhoneCustomer {
  cusCode: string
  cusName: string
  cusAbbName?: string | null
  cusPhone?: string | null
  cusHand?: string | null
  /** 联系人（U8 Customer.cCusPerson；联系人相同视为同一客户） */
  cusPerson?: string | null
  cusAddress?: string | null
  salesPerson?: string | null
}

export interface PhoneOrder {
  soid: number
  soCode?: string | null
  soDate?: string | null
  soCusName?: string | null
  personName?: string | null
  /** 存货代码（明细行） */
  invCode?: string | null
  /** 存货名称（明细行） */
  invName?: string | null
  /** 该行存货数量 */
  quantity?: number | null
  verifier?: string | null
}

export interface PhoneDispatch {
  dlid: number
  dlCode?: string | null
  dlDate?: string | null
  dlCusName?: string | null
  /** 业务员（表头 cPersonCode） */
  personName?: string | null
  /** 存货代码（明细行） */
  invCode?: string | null
  /** 存货名称（明细行） */
  invName?: string | null
  /** 该行存货数量 */
  quantity?: number | null
  /** 金税票号（表头 cDefine12） */
  taxInvoiceNo?: string | null
  verifier?: string | null
}

/** 最近一次来电信息（最近 phone.ring 事件 + 其关联备注） */
export interface PhoneLastCall {
  eventId: number
  type: string
  phone?: string | null
  extid?: string | null
  /** 分机工号 */
  assignee?: string | null
  /** 通话结果（in-call/answered/missed/transferred） */
  result?: string | null
  /** 通话时长（秒） */
  duration?: number | null
  createdAt: string
  /** 关联备注摘要 */
  noteSummary?: string | null
  /** 关联备注 */
  noteText?: string | null
}

/** 以往来电记录（phone.ring 呼入 / phone.outbound 呼出） */
export interface PhoneCallHistory {
  eventId: number
  type: string
  phone?: string | null
  extid?: string | null
  assignee?: string | null
  result?: string | null
  duration?: number | null
  hasRecording: boolean
  createdAt: string
}

/** 号码簿条目（来电号码↔客户） */
export interface PhoneDirectory {
  id: number
  phone: string
  cusCode: string
  cusName?: string | null
  cusAbbName?: string | null
  cusPerson?: string | null
  remark?: string | null
}

/** 来电备注 */
export interface PhoneNote {
  id: number
  phone: string
  cusCode?: string | null
  cusName?: string | null
  callTime?: string | null
  /** 关联 notify_event.id（30 分钟窗口自动关联） */
  eventId?: number | null
  summary?: string | null
  note?: string | null
  createdAt?: string | null
}

export interface PhoneCallResult {
  phone: string
  customer?: PhoneCustomer | null
  /** 关联客户：与主客户联系人相同的其他客户档案 */
  relatedCustomers: PhoneCustomer[]
  orders: PhoneOrder[]
  dispatches: PhoneDispatch[]
  /** 最近一次来电信息（最近 phone.ring + 其备注） */
  lastCall?: PhoneLastCall | null
  /** 该号码近期来电备注 */
  notes: PhoneNote[]
  /** 该号码号码簿绑定条目 */
  directory: PhoneDirectory[]
  /** 匹配方式（号码簿 / 客户档案电话） */
  matchedBy?: string | null
}

/** 按来电号码查询客户、销售信息（订单/发货单行级）与备注 */
export function queryPhoneCall(phone: string) {
  return api.get<ApiResult<PhoneCallResult>>('/notify/phone-call', { params: { phone } })
}

/** 查询该号码以往来电记录（新→旧） */
export function queryCallHistory(phone: string, limit = 30) {
  return api.get<ApiResult<PhoneCallHistory[]>>('/notify/phone-call/history', { params: { phone, limit } })
}

/** 客户搜索（号码簿绑定用：编码/名称/简称） */
export function searchCustomers(keyword: string) {
  return api.get<ApiResult<PhoneCustomer[]>>('/notify/phone-call/customers', { params: { keyword } })
}

/** 号码簿：绑定来电号码↔客户（幂等） */
export function addDirectory(phone: string, cusCode: string, remark?: string) {
  return api.post<ApiResult<number>>('/notify/phone-call/directory', { phone, cusCode, remark })
}

/** 号码簿：解绑 */
export function removeDirectory(id: number) {
  return api.delete<ApiResult<unknown>>(`/notify/phone-call/directory/${id}`)
}

/** 来电备注：新增 */
export function addNote(phone: string, summary?: string, note?: string) {
  return api.post<ApiResult<number>>('/notify/phone-call/notes', { phone, summary, note })
}
