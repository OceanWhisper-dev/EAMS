import { api } from '@/utils/request'

/* ---- 系统管理模块类型定义 ---- */

export interface MessageSendData {
  title: string
  content: string
  receiverId?: number | null
  receiverIds?: number[]
  priority?: string
  [key: string]: unknown
}

export interface DepartmentData {
  id?: number
  name: string
  parentId?: number | null
  children?: DepartmentData[]
  [key: string]: unknown
}

export interface EmployeeData {
  id?: number
  name: string
  departmentId?: number | null
  [key: string]: unknown
}

export interface UserData {
  id?: number
  username: string
  employeeId?: number | null
  [key: string]: unknown
}

export interface RoleData {
  id?: number
  name: string
  code?: string
  description?: string
  [key: string]: unknown
}

export interface PermissionData {
  id?: number
  name: string
  code?: string
  parentId?: number | null
  children?: PermissionData[]
  [key: string]: unknown
}

export interface DictTypeData {
  id?: number
  name: string
  code: string
  [key: string]: unknown
}

export interface DictItemData {
  id?: number
  typeId: number
  label: string
  value: string
  [key: string]: unknown
}

export function downloadBlob(data: Blob, fileName: string) {
  const url = window.URL.createObjectURL(data)
  const link = document.createElement('a')
  link.href = url
  link.download = fileName
  link.click()
  window.URL.revokeObjectURL(url)
}

export const messageApi = {
  getReceived: (page = 1, pageSize = 20) => api.get('/message/received', { params: { page, pageSize } }),
  getSent: (page = 1, pageSize = 20) => api.get('/message/sent', { params: { page, pageSize } }),
  getUnreadCount: () => api.get('/message/unread-count'),
  getById: (id: number) => api.get(`/message/${id}`),
  getConversation: (id: number) => api.get(`/message/${id}/conversation`),
  send: (data: MessageSendData) => api.post('/message', data),
  reply: (id: number, content: string) => api.post(`/message/${id}/reply`, { content }),
  markAsRead: (id: number) => api.put(`/message/${id}/read`),
  markAllAsRead: () => api.put('/message/read-all'),
  delete: (id: number) => api.delete(`/message/${id}`)
}

export const importExportApi = {
  exportData: (module: string) => api.get(`/import-export/export/${module}`, { responseType: 'blob' }),
  downloadTemplate: (module: string) => api.get(`/import-export/template/${module}`, { responseType: 'blob' }),
  importData: (module: string, file: File, overwrite = false) => {
    const formData = new FormData()
    formData.append('file', file)
    return api.post(`/import-export/import/${module}${overwrite ? '?overwrite=true' : ''}`, formData)
  }
}

export const printApi = {
  print: (module: string) => api.get(`/print/${module}`, { responseType: 'blob' })
}

export const departmentApi = {
  getTree: () => api.get('/department/tree'),
  getById: (id: number) => api.get(`/department/${id}`),
  create: (data: DepartmentData) => api.post('/department', data),
  update: (data: DepartmentData) => api.put('/department', data),
  delete: (id: number) => api.delete(`/department/${id}`)
}

export const employeeApi = {
  getAll: () => api.get('/employee'),
  getById: (id: number) => api.get(`/employee/${id}`),
  getByDepartmentId: (deptId: number) => api.get(`/employee/by-department/${deptId}`),
  create: (data: EmployeeData) => api.post('/employee', data),
  update: (data: EmployeeData) => api.put('/employee', data),
  delete: (id: number) => api.delete(`/employee/${id}`),
  getDeleted: () => api.get('/employee/deleted'),
  hardDelete: (id: number) => api.delete(`/employee/${id}/hard`)
}

export const userApi = {
  getAll: () => api.get('/user'),
  getById: (id: number) => api.get(`/user/${id}`),
  create: (data: any) => api.post('/user', data),
  update: (data: any) => api.put('/user', data),
  delete: (id: number) => api.delete(`/user/${id}`),
  assignRoles: (userId: number, roleIds: number[]) => api.post(`/user/${userId}/roles`, roleIds),
  resetPassword: (userId: number) => api.post(`/user/${userId}/reset-password`),
  getDeleted: () => api.get('/user/deleted'),
  hardDelete: (id: number) => api.delete(`/user/${id}/hard`)
}

export const roleApi = {
  getAll: () => api.get('/role'),
  getById: (id: number) => api.get(`/role/${id}`),
  create: (data: RoleData) => api.post('/role', data),
  update: (data: RoleData) => api.put('/role', data),
  delete: (id: number) => api.delete(`/role/${id}`),
  getPermissions: (roleId: number) => api.get(`/role/${roleId}/permissions`),
  assignPermissions: (roleId: number, permissionIds: number[]) => api.post(`/role/${roleId}/permissions`, permissionIds),
  getUsers: (roleId: number) => api.get(`/role/${roleId}/users`),
  assignUsers: (roleId: number, userIds: number[]) => api.post(`/role/${roleId}/users`, userIds),
  getDeleted: () => api.get('/role/deleted'),
  hardDelete: (id: number) => api.delete(`/role/${id}/hard`)
}

export const permissionApi = {
  getTree: () => api.get('/permission/tree'),
  getMyMenu: () => api.get('/my-menu'),
  getById: (id: number) => api.get(`/permission/${id}`),
  create: (data: any) => api.post('/permission', data),
  update: (data: any) => api.put('/permission', data),
  delete: (id: number) => api.delete(`/permission/${id}`)
}

export const dictApi = {
  getTypes: () => api.get('/dict/types'),
  getTypeById: (id: number) => api.get(`/dict/types/${id}`),
  createType: (data: DictTypeData) => api.post('/dict/types', data),
  updateType: (data: DictTypeData) => api.put('/dict/types', data),
  deleteType: (id: number) => api.delete(`/dict/types/${id}`),
  getItems: (typeId: number) => api.get(`/dict/types/${typeId}/items`),
  getItemsByCode: (code: string) => api.get(`/dict/items/${code}`),
  createItem: (data: DictItemData) => api.post('/dict/items', data),
  updateItem: (data: DictItemData) => api.put('/dict/items', data),
  deleteItem: (id: number) => api.delete(`/dict/items/${id}`)
}

export const authApi = {
  getProfile: () => api.get('/auth/profile'),
  updateProfile: (data: { phone?: string; email?: string; position?: string }) => api.put('/auth/profile', data),
  changePassword: (data: { oldPassword: string; newPassword: string }) => api.post('/auth/change-password', data)
}

export const operationLogApi = {
  getPaged: (params: { page: number; pageSize: number; module?: string; startDate?: string; endDate?: string }) =>
    api.get('/operation-log', { params }),
  getMine: (params: { page: number; pageSize: number }) =>
    api.get('/operation-log/mine', { params }),
  clear: (params: { beforeDate?: string; userId?: number }) =>
    api.delete('/operation-log/clear', { params })
}