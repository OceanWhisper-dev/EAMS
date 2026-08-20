import type { RouteRecordRaw } from 'vue-router'
import { PERM } from '@/permissions'

/**
 * 基础框架模块路由：仪表盘、组织/系统管理、消息、测试页
 * R5 修复：meta.permission 挂权限码，路由守卫 beforeEach 校验（防直接改 URL 越权进入页面）
 */
export const systemRoutes: RouteRecordRaw[] = [
  {
    path: 'dashboard',
    name: 'Dashboard',
    component: () => import('@/views/Dashboard.vue'),
    // 仪表盘所有登录用户可见，无需权限码
    meta: { title: '仪表盘', icon: 'Odometer' }
  },
  {
    path: 'system/department',
    name: 'Department',
    component: () => import('@/views/system/Department.vue'),
    meta: { title: '部门管理', icon: 'OfficeBuilding', permission: PERM.department }
  },
  {
    path: 'system/employee',
    name: 'Employee',
    component: () => import('@/views/system/Employee.vue'),
    meta: { title: '员工管理', icon: 'User', permission: PERM.employee }
  },
  {
    path: 'system/user',
    name: 'User',
    component: () => import('@/views/system/User.vue'),
    meta: { title: '用户管理', icon: 'Avatar', permission: PERM.user }
  },
  {
    path: 'system/role',
    name: 'Role',
    component: () => import('@/views/system/Role.vue'),
    meta: { title: '角色管理', icon: 'Key', permission: PERM.role }
  },
  {
    path: 'system/permission',
    name: 'Permission',
    component: () => import('@/views/system/Permission.vue'),
    meta: { title: '权限管理', icon: 'Lock', permission: PERM.permission }
  },
  {
    path: 'system/dict',
    name: 'Dict',
    component: () => import('@/views/system/Dict.vue'),
    meta: { title: '字典管理', icon: 'Notebook', permission: PERM.dict }
  },
  {
    path: 'system/operation-log',
    name: 'OperationLog',
    component: () => import('@/views/system/OperationLog.vue'),
    meta: { title: '操作日志', icon: 'Document', permission: PERM['operation-log'] }
  },
  {
    path: 'system/dashboard-config',
    name: 'DashboardConfig',
    component: () => import('@/views/system/DashboardConfig.vue'),
    meta: { title: '仪表盘配置', icon: 'Monitor', permission: PERM['dashboard-config'] }
  },
  {
    path: 'system/db-backup',
    name: 'DbBackup',
    component: () => import('@/views/system/DbBackup.vue'),
    meta: { title: '数据库备份', icon: 'FolderOpened', permission: PERM['system-config'] }
  },
  {
    path: 'system/data-permission',
    name: 'DataPermission',
    component: () => import('@/views/system/DataPermission.vue'),
    meta: { title: '数据权限配置', icon: 'Setting', permission: PERM['data-permission'] }
  },
  {
    path: 'message/inbox',
    name: 'MessageInbox',
    component: () => import('@/views/message/Inbox.vue'),
    meta: { title: '收件箱', icon: 'Message', permission: PERM.message }
  },
  {
    path: 'message/sent',
    name: 'MessageSent',
    component: () => import('@/views/message/Sent.vue'),
    meta: { title: '已发送', icon: 'Promotion', permission: PERM.message }
  },
  {
    path: 'message/compose',
    name: 'MessageCompose',
    component: () => import('@/views/message/Compose.vue'),
    meta: { title: '写消息', icon: 'Edit', permission: PERM.message }
  },
  {
    path: 'profile',
    name: 'Profile',
    component: () => import('@/views/Profile.vue'),
    // 个人信息所有登录用户可见，无需权限码
    meta: { title: '个人信息', icon: 'Avatar' }
  }
]
