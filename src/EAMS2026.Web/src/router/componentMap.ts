import { PERM } from '@/permissions'

/**
 * 组件注册表：path → 路由记录片段（半数据驱动路由的核心映射）。
 *
 * 菜单/权限的「结构」存于 sys_permissions（数据驱动，改库即生效）；
 * 前端组件必须打包进 bundle（代码驱动），本表即两者的接合点：
 * 数据库菜单 path 在此映射到路由名与组件。
 *
 * 新增页面流程：
 *   1) views 下新建组件
 *   2) 本表加一行映射
 *   3) DB 插入菜单行（sys_permissions，type=menu，path 与本表 key 一致）
 *   → 上线，无需改路由文件。
 *
 * ⚠️ 约束：
 * - name 禁止变更：多标签页（tabs store）、keep-alive include（按组件名匹配，见 MainLayout R6）、
 *   多处 router.push({ name }) 依赖既有命名。
 * - permission 使用 PERM 常量：权限码是前后端接口契约（前端 v-permission / 后端 Authorize），
 *   不随 DB 变更；DB 侧仅负责菜单挂载与角色授权。
 */
export interface ComponentEntry {
  /** 路由名（唯一；tabs/keep-alive/命名跳转依赖，禁止变更） */
  name: string
  // Vite 的 .vue 动态导入返回模块命名空间（Router 取 .default），用 Promise<any> 对齐
  // vue-router 惰性加载类型；仅此字段放宽，name/title/permission 仍严格类型
  component: () => Promise<any>
  /** 页面标题（多标签页标题来源，route.meta.title） */
  title: string
  /** 页面级权限码（路由守卫校验；登录即可访问的页面不设） */
  permission?: string
}

export const componentMap: Record<string, ComponentEntry> = {
  // PDF 工具箱（XCPDF 内嵌静态工具）：入口页含工具箱打开按钮 + 版本管理
  '/system/pdf-tool': {
    name: 'PdfTool',
    component: () => import('@/views/system/PdfTool.vue'),
    title: 'PDF 工具箱',
    permission: PERM['pdf-tool']
  },
  // ===== 基础框架（system.routes 原表） =====
  '/dashboard': {
    name: 'Dashboard',
    component: () => import('@/views/Dashboard.vue'),
    title: '仪表盘'
    // 仪表盘所有登录用户可见，无需权限码
  },
  '/phone/call': {
    name: 'PhoneCall',
    component: () => import('@/views/phone/CallInfo.vue'),
    title: '来电信息'
    // 来电弹窗点击直达（Windows 客户端），登录即可访问，无需权限码
  },
  // 统一消息中心（Tab1 系统通知 + Tab2 站内消息；展示层整合，零新增后端接口）
  '/message-center': {
    name: 'MessageCenter',
    component: () => import('@/views/message/MessageCenter.vue'),
    title: '消息中心'
    // 登录即可见菜单；系统通知数据内容由数据权限逐用户过滤
  },
  // 通知路由配置（【通知模块独立分割标志】views/notify/ 与 api/notifyAdmin.ts 随模块整体迁移）
  '/notify/routes': {
    name: 'NotifyRouteAdmin',
    component: () => import('@/views/notify/RouteAdmin.vue'),
    title: '通知路由配置',
    permission: PERM['notify:route:view']
  },
  // 通知列表（登录即可见菜单；数据内容由数据权限逐用户过滤：本人/管辖范围）
  '/notify/events': {
    name: 'NotifyEventLog',
    component: () => import('@/views/notify/EventLog.vue'),
    title: '通知列表'
  },
  '/system/department': {
    name: 'Department',
    component: () => import('@/views/system/Department.vue'),
    title: '部门管理',
    permission: PERM.department
  },
  '/system/employee': {
    name: 'Employee',
    component: () => import('@/views/system/Employee.vue'),
    title: '员工管理',
    permission: PERM.employee
  },
  '/system/user': {
    name: 'User',
    component: () => import('@/views/system/User.vue'),
    title: '用户管理',
    permission: PERM.user
  },
  '/system/role': {
    name: 'Role',
    component: () => import('@/views/system/Role.vue'),
    title: '角色管理',
    permission: PERM.role
  },
  '/system/permission': {
    name: 'Permission',
    component: () => import('@/views/system/Permission.vue'),
    title: '权限管理',
    permission: PERM.permission
  },
  '/system/dict': {
    name: 'Dict',
    component: () => import('@/views/system/Dict.vue'),
    title: '字典管理',
    permission: PERM.dict
  },
  '/system/operation-log': {
    name: 'OperationLog',
    component: () => import('@/views/system/OperationLog.vue'),
    title: '操作日志',
    permission: PERM['operation-log']
  },
  '/system/dashboard-config': {
    name: 'DashboardConfig',
    component: () => import('@/views/system/DashboardConfig.vue'),
    title: '仪表盘配置',
    permission: PERM['dashboard-config']
  },
  '/system/db-backup': {
    name: 'DbBackup',
    component: () => import('@/views/system/DbBackup.vue'),
    title: '数据库备份',
    permission: PERM['system-config']
  },
  '/system/data-permission': {
    name: 'DataPermission',
    component: () => import('@/views/system/DataPermission.vue'),
    title: '数据权限配置',
    permission: PERM['data-permission']
  },
  '/message/inbox': {
    name: 'MessageInbox',
    component: () => import('@/views/message/Inbox.vue'),
    title: '收件箱',
    permission: PERM.message
  },
  '/message/sent': {
    name: 'MessageSent',
    component: () => import('@/views/message/Sent.vue'),
    title: '已发送',
    permission: PERM.message
  },
  '/message/compose': {
    name: 'MessageCompose',
    component: () => import('@/views/message/Compose.vue'),
    title: '写消息',
    permission: PERM.message
  },
  '/profile': {
    name: 'Profile',
    component: () => import('@/views/Profile.vue'),
    title: '个人信息'
    // 个人信息所有登录用户可见，无需权限码
  },

  // ===== 考勤（attendance.routes 原表） =====
  '/attendance/report': {
    name: 'AttendanceReport',
    component: () => import('@/views/attendance/AttendanceReport.vue'),
    title: '考勤报表',
    permission: PERM.attendance
  },
  '/attendance/day-type': {
    name: 'AttendanceDayType',
    component: () => import('@/views/attendance/DayType.vue'),
    title: '考勤类型',
    permission: PERM.attendance
  },
  '/attendance/scheme-class': {
    name: 'AttendanceSchemeClass',
    component: () => import('@/views/attendance/SchemeClass.vue'),
    title: '排班类别',
    permission: PERM.attendance
  },
  '/attendance/plan-time': {
    name: 'AttendancePlanTime',
    component: () => import('@/views/attendance/PlanTime.vue'),
    title: '计划标准时间',
    permission: PERM.attendance
  },
  '/attendance/holiday': {
    name: 'AttendanceHoliday',
    component: () => import('@/views/attendance/Holiday.vue'),
    title: '节假日管理',
    permission: PERM.attendance
  },
  '/attendance/fee-calculator': {
    name: 'AttendanceFeeCalculator',
    component: () => import('@/views/attendance/FeeCalculator.vue'),
    title: '费用计算规则',
    permission: PERM.attendance
  },
  '/attendance/import': {
    name: 'AttendanceImport',
    component: () => import('@/views/attendance/Import.vue'),
    title: '数据导入',
    permission: PERM.attendance
  },
  // 路由 path 与数据库菜单 /attendance/employee-ref-class、API employee-ref-classes 对齐（曾误写 class-ref）
  '/attendance/employee-ref-class': {
    name: 'AttendanceEmployeeRefClass',
    component: () => import('@/views/attendance/EmployeeClassRef.vue'),
    title: '员工关联班次',
    permission: PERM.attendance
  },

  // ===== ERP 辅助（erp.routes 原表） =====
  // 单据修改
  '/erp/vouch-date': {
    name: 'ErpVouchModifyDate',
    component: () => import('@/views/erp/VouchModify/VouchModifyDate.vue'),
    title: '发货日期修改',
    permission: PERM['erp-vouchmodify:date']
  },
  '/erp/vouch-order': {
    name: 'ErpVouchModifyOrder',
    component: () => import('@/views/erp/VouchModify/VouchModifyOrder.vue'),
    title: '订单客户修改',
    permission: PERM['erp-vouchmodify:order']
  },
  '/erp/vouch-dispatch': {
    name: 'ErpVouchModifyDispatch',
    component: () => import('@/views/erp/VouchModify/VouchModifyDispatch.vue'),
    title: '发货单客户修改',
    permission: PERM['erp-vouchmodify:dispatch']
  },
  '/erp/vouch-log': {
    name: 'ErpVouchModifyLog',
    component: () => import('@/views/erp/VouchModify/VouchModifyLog.vue'),
    title: '修改日志',
    permission: PERM['erp-vouchmodify:log']
  },
  // 报表管理（列表为菜单页；设计器/查看器为带参隐藏页）
  '/erp/reports': {
    name: 'ReportList',
    component: () => import('@/views/erp/report/ReportList.vue'),
    title: '报表列表',
    permission: PERM['erp-report']
  },
  '/erp/reports/designer/:id?': {
    name: 'ReportDesigner',
    component: () => import('@/views/erp/report/ReportDesigner.vue'),
    title: '报表设计',
    permission: PERM['erp-report:designer']
  },
  '/erp/reports/view/:id': {
    name: 'ReportViewer',
    component: () => import('@/views/erp/report/ReportViewer.vue'),
    title: '报表查看',
    permission: PERM['erp-report']
  },
  // 发货单删除保护
  '/erp/del-dispatch': {
    name: 'ErpDelDispatch',
    component: () => import('@/views/erp/delDispatch/DelDispatchGuard.vue'),
    title: '发货单删除保护',
    permission: PERM['erp-deldispatch']
  },
  // 税票管理
  '/erp/tax-import': {
    name: 'ErpTaxImport',
    component: () => import('@/views/erp/taxInvoice/TaxImport.vue'),
    title: '发票导入',
    permission: PERM['erp_tax:import']
  },
  '/erp/tax-query': {
    name: 'ErpTaxQuery',
    component: () => import('@/views/erp/taxInvoice/TaxQuery.vue'),
    title: '发票查询',
    permission: PERM['erp_tax:query']
  },
  '/erp/tax-verify': {
    name: 'ErpTaxVerify',
    component: () => import('@/views/erp/taxInvoice/TaxVerify.vue'),
    title: '核销处理',
    permission: PERM['erp_tax:verify']
  },
  '/erp/tax-dispatch': {
    name: 'ErpTaxDispatch',
    component: () => import('@/views/erp/taxInvoice/TaxDispatch.vue'),
    title: '未开票发货单',
    permission: PERM['erp_tax:dispatch']
  },
  '/erp/tax-template': {
    name: 'ErpTaxTemplate',
    component: () => import('@/views/erp/taxInvoice/TaxTemplate.vue'),
    title: '开票模板管理',
    permission: PERM['erp_tax:batch-invoice:template']
  },
  '/erp/tax-base-data': {
    name: 'ErpTaxBaseData',
    component: () => import('@/views/erp/taxInvoice/TaxBaseData.vue'),
    title: '开票基础数据',
    permission: PERM['erp_tax:batch-invoice:base-data']
  },
  // 发货签回（Web 化迁移自 WinFormsErpDispatchSignback）
  '/erp/dispatch-signback': {
    name: 'ErpDispatchSignback',
    component: () => import('@/views/erp/dispatchSignback/DispatchSignback.vue'),
    title: '发货签回',
    permission: PERM['erp_dispatch']
  },
  '/erp/dispatch-operator': {
    name: 'ErpDispatchOperator',
    component: () => import('@/views/erp/dispatchSignback/DispatchOperator.vue'),
    title: '送货人字典',
    permission: PERM['erp_dispatch:operator']
  },
  // EAI 数据交换（Web 化迁移自 EAIExchange_0.3）
  '/erp/eai-exchange': {
    name: 'ErpEaiExchange',
    component: () => import('@/views/erp/eaiExchange/EaiExchange.vue'),
    title: 'EAI数据交换',
    permission: PERM['erp_eai']
  },
  // ERP 设置
  '/erp/settings/datasources': {
    name: 'ErpSettingsDatasources',
    component: () => import('@/views/erp/report/DataSourceManage.vue'),
    title: '数据源配置',
    permission: PERM['erp-settings:datasource']
  },
  '/erp/settings/salespersons': {
    name: 'ErpSettingsSalespersons',
    component: () => import('@/views/erp/report/SalespersonMap.vue'),
    title: '业务员对照',
    permission: PERM['erp-settings:salesperson']
  },

  // ===== OA 签呈（oa.routes 原表） =====
  '/oa/sign-forms': {
    name: 'SignFormList',
    component: () => import('@/views/oa/SignForm/SignFormList.vue'),
    title: '签呈列表',
    permission: PERM['oa-signform:view']
  },
  '/oa/sign-forms/create': {
    name: 'SignFormCreate',
    component: () => import('@/views/oa/SignForm/SignFormEdit.vue'),
    title: '新建签呈',
    permission: PERM['oa-signform:create']
  },
  '/oa/sign-forms/:id/edit': {
    name: 'SignFormEdit',
    component: () => import('@/views/oa/SignForm/SignFormEdit.vue'),
    title: '编辑签呈',
    permission: PERM['oa-signform:create']
  },
  '/oa/sign-forms/:id': {
    name: 'SignFormDetail',
    component: () => import('@/views/oa/SignForm/SignFormDetail.vue'),
    title: '签呈详情',
    permission: PERM['oa-signform:view']
  },
  '/oa/sign-templates': {
    name: 'SignFormTemplateList',
    component: () => import('@/views/oa/SignForm/SignFormTemplateList.vue'),
    title: '显示模板',
    permission: PERM['oa-signform:template']
  },
  '/oa/sign-templates/designer/:templateCode?': {
    name: 'TemplateDesigner',
    component: () => import('@/views/oa/SignForm/TemplateDesigner.vue'),
    title: '模板设计器',
    permission: PERM['oa-signform:template']
  },
  '/oa/print-templates': {
    name: 'PrintTemplateList',
    component: () => import('@/views/oa/SignForm/PrintTemplateManage.vue'),
    title: '打印模板',
    permission: PERM['oa-signform:print-templates']
  },
  '/oa/sign-contacts': {
    name: 'SignFormContactManage',
    component: () => import('@/views/oa/SignForm/SignFormContactMappingManage.vue'),
    title: '联系人映射',
    permission: PERM['oa-signform:contact']
  },
  '/oa/sign-settings': {
    name: 'SignFormSettings',
    component: () => import('@/views/oa/SignForm/SignFormSettings.vue'),
    title: '默认值设置',
    permission: PERM['oa-signform:settings']
  }
}

/**
 * 不由菜单驱动的隐藏页（带参数的详情/设计器/新建等非导航页）。
 * 始终静态注册（不依赖 my-menu），访问控制由路由守卫按 meta.permission 校验。
 */
export const HIDDEN_ROUTE_PATHS = [
  '/erp/reports/designer/:id?',
  '/erp/reports/view/:id',
  '/oa/sign-forms/create',
  '/oa/sign-forms/:id/edit',
  '/oa/sign-forms/:id',
  '/oa/sign-templates/designer/:templateCode?',
  // 税票批量开票：入口在「未开票发货单」页按钮（模板管理/基础数据），权限为按钮级
  // （type=button 无 path），不进 my-menu，路由必须注册（与消息模块同类历史缺陷：
  // 菜单行缺失 → 路由未安装 → 点击跳空白页）
  '/erp/tax-template',
  '/erp/tax-base-data',
  // 消息模块：入口在顶栏下拉（收件箱/已发送/写消息），不进侧边栏菜单，
  // 但必须注册路由（历史缺陷：菜单行缺失导致路由未安装，点击下拉跳空白页）
  '/message/inbox',
  '/message/sent',
  '/message/compose',
  // 通知列表旧路径：菜单已改指 /message-center，保留路由兼容旧链接（EventLog 独立页）
  '/notify/events'
]

/** 与登录态绑定、无需权限码的固定页，始终静态注册（不参与动态安装） */
export const STATIC_ALWAYS_PATHS = ['/dashboard', '/profile']
