import type { RouteRecordRaw } from 'vue-router'
import { PERM } from '@/permissions'

/**
 * OA 模块路由：签呈列表/新建/编辑/详情、显示模板、模板设计器、打印模板、联系人映射、默认值设置
 * R5 修复：meta.permission 挂权限码，路由守卫 beforeEach 校验
 */
export const oaRoutes: RouteRecordRaw[] = [
  // ===== 签呈审批系统 =====
  {
    path: 'oa/sign-forms',
    name: 'SignFormList',
    component: () => import('@/views/oa/SignForm/SignFormList.vue'),
    meta: { title: '签呈列表', icon: 'Document', permission: PERM['oa-signform:view'] }
  },
  {
    path: 'oa/sign-forms/create',
    name: 'SignFormCreate',
    component: () => import('@/views/oa/SignForm/SignFormEdit.vue'),
    meta: { title: '新建签呈', icon: 'Edit', permission: PERM['oa-signform:create'] }
  },
  {
    path: 'oa/sign-forms/:id/edit',
    name: 'SignFormEdit',
    component: () => import('@/views/oa/SignForm/SignFormEdit.vue'),
    meta: { title: '编辑签呈', icon: 'Edit', permission: PERM['oa-signform:create'] }
  },
  {
    path: 'oa/sign-forms/:id',
    name: 'SignFormDetail',
    component: () => import('@/views/oa/SignForm/SignFormDetail.vue'),
    meta: { title: '签呈详情', icon: 'DataAnalysis', permission: PERM['oa-signform:view'] }
  },
  // ===== 签呈模板 =====
  {
    path: 'oa/sign-templates',
    name: 'SignFormTemplateList',
    component: () => import('@/views/oa/SignForm/SignFormTemplateList.vue'),
    meta: { title: '显示模板', icon: 'Setting', permission: PERM['oa-signform:template'] }
  },
  {
    path: 'oa/sign-templates/designer/:templateCode?',
    name: 'TemplateDesigner',
    component: () => import('@/views/oa/SignForm/TemplateDesigner.vue'),
    meta: { title: '模板设计器', icon: 'Edit', permission: PERM['oa-signform:template'] }
  },
  {
    path: 'oa/print-templates',
    name: 'PrintTemplateList',
    component: () => import('@/views/oa/SignForm/PrintTemplateManage.vue'),
    meta: { title: '打印模板', icon: 'Printer', permission: PERM['oa-signform:print-templates'] }
  },
  // ===== 签呈联系人管理 =====
  {
    path: 'oa/sign-contacts',
    name: 'SignFormContactManage',
    component: () => import('@/views/oa/SignForm/SignFormContactMappingManage.vue'),
    meta: { title: '联系人映射', icon: 'Avatar', permission: PERM['oa-signform:contact'] }
  },
  // ===== 签呈默认值设置 =====
  {
    path: 'oa/sign-settings',
    name: 'SignFormSettings',
    component: () => import('@/views/oa/SignForm/SignFormSettings.vue'),
    meta: { title: '默认值设置', icon: 'Setting', permission: PERM['oa-signform:settings'] }
  }
]
