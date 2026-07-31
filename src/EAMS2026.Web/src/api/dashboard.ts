import { api } from '@/utils/request'

/* ---- 仪表盘模块类型定义 ---- */

/** 仪表盘配置项（角色配置中用到的字段） */
export interface WidgetConfig {
  widgetKey: string
  widgetName: string
  widgetType: string
  description?: string
  icon?: string
  isEnabled: boolean
  config?: unknown
  sortOrder: number
  [key: string]: unknown
}

/** 仪表盘组件定义（新增/编辑时用到的字段） */
export interface WidgetData {
  widgetKey?: string
  widgetName?: string
  widgetType?: string
  description?: string
  icon?: string
  dataSourceType?: string
  dataSourceConfig?: string
  layoutConfig?: string
  defaultConfig?: string
  refreshInterval?: number
  sortOrder?: number
  [key: string]: unknown
}

export const dashboardApi = {
  getStats() {
    return api.get('/dashboard/stats')
  },
  getWidgets() {
    return api.get('/dashboard/widgets')
  },
  getRoleConfig(roleId: number) {
    return api.get('/dashboard/config', { params: { roleId } })
  },
  saveRoleConfig(roleId: number, configs: WidgetConfig[]) {
    return api.post('/dashboard/config', { roleId, configs })
  },
  getMyDashboard() {
    return api.get('/dashboard/my-dashboard')
  },
  addWidget(data: WidgetData) {
    return api.post('/dashboard/widget', data)
  },
  updateWidget(id: number, data: Partial<WidgetData>) {
    return api.put(`/dashboard/widget/${id}`, data)
  },
  deleteWidget(id: number) {
    return api.delete(`/dashboard/widget/${id}`)
  },
  previewWidgetData(data: WidgetData) {
    return api.post('/dashboard/widget/preview', data)
  }
}
