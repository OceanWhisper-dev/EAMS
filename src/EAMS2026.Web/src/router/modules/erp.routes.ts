import type { RouteRecordRaw } from 'vue-router'
import { PERM } from '@/permissions'

/**
 * ERP 辅助模块路由：单据修改（发货日期/订单客户/发货单客户/日志）、报表管理、ERP 设置
 * R5 修复：meta.permission 挂权限码，路由守卫 beforeEach 校验
 */
export const erpRoutes: RouteRecordRaw[] = [
  // ===== ERP辅助 - 单据修改 =====
  {
    path: 'erp/vouch-date',
    name: 'ErpVouchModifyDate',
    component: () => import('@/views/erp/VouchModify/VouchModifyDate.vue'),
    meta: { title: '发货日期修改', icon: 'Calendar', permission: PERM['erp-vouchmodify:date'] }
  },
  {
    path: 'erp/vouch-order',
    name: 'ErpVouchModifyOrder',
    component: () => import('@/views/erp/VouchModify/VouchModifyOrder.vue'),
    meta: { title: '订单客户修改', icon: 'Tickets', permission: PERM['erp-vouchmodify:order'] }
  },
  {
    path: 'erp/vouch-dispatch',
    name: 'ErpVouchModifyDispatch',
    component: () => import('@/views/erp/VouchModify/VouchModifyDispatch.vue'),
    meta: { title: '发货单客户修改', icon: 'Tickets', permission: PERM['erp-vouchmodify:dispatch'] }
  },
  {
    path: 'erp/vouch-log',
    name: 'ErpVouchModifyLog',
    component: () => import('@/views/erp/VouchModify/VouchModifyLog.vue'),
    meta: { title: '修改日志', icon: 'Document', permission: PERM['erp-vouchmodify:log'] }
  },
  // ===== ERP辅助 - 报表管理 =====
  {
    path: 'erp/reports',
    name: 'ReportList',
    component: () => import('@/views/erp/report/ReportList.vue'),
    meta: { title: '报表列表', icon: 'List', permission: PERM['erp-report'] }
  },
  {
    path: 'erp/reports/designer/:id?',
    name: 'ReportDesigner',
    component: () => import('@/views/erp/report/ReportDesigner.vue'),
    meta: { title: '报表设计', icon: 'Edit', permission: PERM['erp-report:designer'] }
  },
  {
    path: 'erp/reports/view/:id',
    name: 'ReportViewer',
    component: () => import('@/views/erp/report/ReportViewer.vue'),
    meta: { title: '报表查看', icon: 'DataAnalysis', permission: PERM['erp-report'] }
  },
  // ===== ERP辅助 - 发货单删除保护 =====
  {
    path: 'erp/del-dispatch',
    name: 'ErpDelDispatch',
    component: () => import('@/views/erp/delDispatch/DelDispatchGuard.vue'),
    meta: { title: '发货单删除保护', icon: 'Lock', permission: PERM['erp-deldispatch'] }
  },
  // ===== ERP辅助 - 税票管理 =====
  {
    path: 'erp/tax-import',
    name: 'ErpTaxImport',
    component: () => import('@/views/erp/taxInvoice/TaxImport.vue'),
    meta: { title: '发票导入', icon: 'Upload', permission: PERM['erp_tax:import'] }
  },
  {
    path: 'erp/tax-query',
    name: 'ErpTaxQuery',
    component: () => import('@/views/erp/taxInvoice/TaxQuery.vue'),
    meta: { title: '发票查询', icon: 'Search', permission: PERM['erp_tax:query'] }
  },
  {
    path: 'erp/tax-verify',
    name: 'ErpTaxVerify',
    component: () => import('@/views/erp/taxInvoice/TaxVerify.vue'),
    meta: { title: '核销处理', icon: 'CircleCheck', permission: PERM['erp_tax:verify'] }
  },
  {
    path: 'erp/tax-dispatch',
    name: 'ErpTaxDispatch',
    component: () => import('@/views/erp/taxInvoice/TaxDispatch.vue'),
    meta: { title: '未开票发货单', icon: 'Tickets', permission: PERM['erp_tax:dispatch'] }
  },
  {
    path: 'erp/tax-template',
    name: 'ErpTaxTemplate',
    component: () => import('@/views/erp/taxInvoice/TaxTemplate.vue'),
    meta: { title: '开票模板管理', icon: 'CollectionTag', permission: PERM['erp_tax:batch-invoice:template'] }
  },
  {
    path: 'erp/tax-base-data',
    name: 'ErpTaxBaseData',
    component: () => import('@/views/erp/taxInvoice/TaxBaseData.vue'),
    meta: { title: '开票基础数据', icon: 'Document', permission: PERM['erp_tax:batch-invoice:base-data'] }
  },
  // ===== ERP辅助 - 发货签回（Web 化迁移自 WinFormsErpDispatchSignback） =====
  // 设计：侧边栏仅 2 个入口，避免与页面内 Tab 重复——发货签回为叶子菜单进入页面（内部 5 Tab 切换）
  {
    path: 'erp/dispatch-signback',
    name: 'ErpDispatchSignback',
    component: () => import('@/views/erp/dispatchSignback/DispatchSignback.vue'),
    meta: { title: '发货签回', icon: 'Van', permission: PERM['erp_dispatch'] }
  },
  {
    path: 'erp/dispatch-operator',
    name: 'ErpDispatchOperator',
    component: () => import('@/views/erp/dispatchSignback/DispatchOperator.vue'),
    meta: { title: '送货人字典', icon: 'Avatar', permission: PERM['erp_dispatch:operator'] }
  },
  // ===== ERP辅助 - 设置 =====
  {
    path: 'erp/settings/datasources',
    name: 'ErpSettingsDatasources',
    component: () => import('@/views/erp/report/DataSourceManage.vue'),
    meta: { title: '数据源配置', icon: 'Coin', permission: PERM['erp-settings:datasource'] }
  },
  {
    path: 'erp/settings/salespersons',
    name: 'ErpSettingsSalespersons',
    component: () => import('@/views/erp/report/SalespersonMap.vue'),
    meta: { title: '业务员对照', icon: 'Avatar', permission: PERM['erp-settings:salesperson'] }
  }
]
