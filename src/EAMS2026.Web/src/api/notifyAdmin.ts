import { api, type ApiResult } from '@/utils/request'

// ==================== 通知事件列表（P4/P5） ====================
// 数据权限过滤在后端：本人看自己，主管按数据权限规则看管辖范围

export interface NotifyEventLogItem {
  id: number
  type: string
  priority: string
  routeKey?: string | null
  title: string
  body?: string | null
  clickUrl?: string | null
  payload?: string | null
  createdAt: string
  /** 送达状态汇总："TEST-PC:acked, 028:acked" */
  deliverySummary?: string | null
  /** 是否有目标尚未确认（pending/delivered/failed） */
  hasUnconfirmed: boolean
}

export function listNotifyEvents(params: {
  type?: string
  status?: string
  phone?: string
  /** 单据号模糊（单据告警 payload.billCode） */
  billCode?: string
  /** 功能维度：phone=来电系列 / bill=单据告警（与 type 二选一，type 优先） */
  feature?: string
  page?: number
  pageSize?: number
}) {
  return api.get<ApiResult<{ items: NotifyEventLogItem[]; total: number; page: number; pageSize: number }>>(
    '/notify/events', { params }
  )
}

// ==================== 单据修改记录（功能二，列表"打开"弹窗） ====================

export interface BillModLogItem {
  eventId: number
  modTime?: string | null
  modifier?: string | null
  scope: string
  key: string
  label: string
  oldValue: string
  newValue: string
  createdAt: string
}

export function listBillMods(code: string) {
  return api.get<ApiResult<{ items: BillModLogItem[]; total: number }>>(
    '/notify/events/bill-mods', { params: { code } }
  )
}

// ==================== 通知路由配置管理（P5 可视化配置） ====================
// 【通知模块独立分割标志】本 API 模块仅对接 /api/notify/admin/routes*（路由配置 CRUD），
// 与来电聚合页（phoneCall.ts）同属 notify 模块，将来随模块整体迁移。

export interface NotifyExtensionRoute {
  extension: string
  machineName?: string | null
  targetUser?: string | null
  enabled: boolean
}

export interface NotifyEventRoute {
  id: number
  eventType: string
  billType?: string | null
  targetType: string
  targetValue: string
  channels?: string | null
  minPriority?: string | null
  enabled: boolean
}

export interface NotifyInternalCallRule {
  id: number
  numberValue: string
  description?: string | null
  enabled: boolean
}

export const notifyAdminApi = {
  // ---------- 分机路由 ----------
  listExtension() {
    return api.get<ApiResult<{ items: NotifyExtensionRoute[] }>>('/notify/admin/routes/extension')
  },
  upsertExtension(data: { extension: string; machineName?: string; targetUser?: string }) {
    return api.post<ApiResult>('/notify/admin/routes/extension', data)
  },
  toggleExtension(extension: string, enabled: boolean) {
    return api.post<ApiResult>('/notify/admin/routes/extension/toggle', { extension, enabled })
  },
  deleteExtension(extension: string) {
    return api.delete<ApiResult>(`/notify/admin/routes/extension/${encodeURIComponent(extension)}`)
  },

  // ---------- 事件路由 ----------
  listEvent() {
    return api.get<ApiResult<{ items: NotifyEventRoute[] }>>('/notify/admin/routes/event')
  },
  upsertEvent(data: {
    id?: number
    eventType: string
    billType?: string
    targetType?: string
    targetValue: string
    channels?: string
    minPriority?: string
    enabled?: boolean
  }) {
    return api.post<ApiResult>('/notify/admin/routes/event', data)
  },
  toggleEvent(id: number, enabled: boolean) {
    return api.post<ApiResult>('/notify/admin/routes/event/toggle', { id, enabled })
  },
  deleteEvent(id: number) {
    return api.delete<ApiResult>(`/notify/admin/routes/event/${id}`)
  },

  // ---------- 内部来电号码（命中规则 → 仅气泡提示，不弹客户信息页） ----------
  listInternal() {
    return api.get<ApiResult<{ items: NotifyInternalCallRule[] }>>('/notify/admin/routes/internal')
  },
  upsertInternal(data: { id?: number; numberValue: string; description?: string }) {
    return api.post<ApiResult>('/notify/admin/routes/internal', data)
  },
  toggleInternal(id: number, enabled: boolean) {
    return api.post<ApiResult>('/notify/admin/routes/internal/toggle', { id, enabled })
  },
  deleteInternal(id: number) {
    return api.delete<ApiResult>(`/notify/admin/routes/internal/${id}`)
  }
}
