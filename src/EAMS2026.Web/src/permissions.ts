/**
 * 前端权限码常量表（与后端 sys_permissions / ModulePermissionCodes 对齐）
 * R4 修复：权限码由散落各组件的裸字符串集中到此处，避免手写串抄错、
 * 命名风格不一致（attendance:* / oa-signform:* / erp_tax:*）等问题。
 * 新增权限：先在数据库 sys_permissions 建码，再在此表加常量，组件引用常量。
 */

// ===== 考勤模块 =====
export const PERM = {
  // ===== PDF 工具箱 =====
  'pdf-tool': 'pdf-tool',
  'pdf-tool:manage': 'pdf-tool:manage',

  // 模块级
  attendance: 'attendance',
  // 按钮级
  'attendance:import': 'attendance:import',
  'attendance:import-all': 'attendance:import-all',
  'attendance:sync-employees': 'attendance:sync-employees',
  'attendance:sync-card-records': 'attendance:sync-card-records',
  'attendance:print': 'attendance:print',
  'attendance:export': 'attendance:export',

  // ===== ERP 辅助 =====
  'erp-report': 'erp-report',
  'erp-report:view': 'erp-report:view',
  'erp-report:create': 'erp-report:create',
  'erp-report:edit': 'erp-report:edit',
  'erp-report:delete': 'erp-report:delete',
  'erp-report:export': 'erp-report:export',
  'erp-report:designer': 'erp-report:designer',
  'erp-settings': 'erp-settings',
  'erp-settings:datasource': 'erp-settings:datasource',
  'erp-settings:salesperson': 'erp-settings:salesperson',
  'erp-vouchmodify': 'erp-vouchmodify',
  'erp-vouchmodify:order': 'erp-vouchmodify:order',
  'erp-vouchmodify:dispatch': 'erp-vouchmodify:dispatch',
  'erp-vouchmodify:date': 'erp-vouchmodify:date',
  'erp-vouchmodify:log': 'erp-vouchmodify:log',
  'erp-deldispatch': 'erp-deldispatch',
  'erp-deldispatch:toggle': 'erp-deldispatch:toggle',
  'erp_dispatch': 'erp_dispatch',
  'erp_dispatch:assign': 'erp_dispatch:assign',
  'erp_dispatch:signback': 'erp_dispatch:signback',
  'erp_dispatch:query': 'erp_dispatch:query',
  'erp_dispatch:over': 'erp_dispatch:over',
  'erp_dispatch:report': 'erp_dispatch:report',
  'erp_dispatch:operator': 'erp_dispatch:operator',
  'erp_eai': 'erp_eai',
  'erp_eai:query': 'erp_eai:query',
  'erp_eai:import': 'erp_eai:import',
  'erp_eai:config': 'erp_eai:config',
  'erp_tax': 'erp_tax',
  'erp_tax:import': 'erp_tax:import',
  'erp_tax:query': 'erp_tax:query',
  'erp_tax:verify': 'erp_tax:verify',
  'erp_tax:dispatch': 'erp_tax:dispatch',
  'erp_tax:batch-invoice': 'erp_tax:batch-invoice',
  'erp_tax:batch-invoice:generate': 'erp_tax:batch-invoice:generate',
  'erp_tax:batch-invoice:export': 'erp_tax:batch-invoice:export',
  'erp_tax:batch-invoice:template': 'erp_tax:batch-invoice:template',
  'erp_tax:batch-invoice:base-data': 'erp_tax:batch-invoice:base-data',

  // ===== OA 签呈 =====
  'oa-signform': 'oa-signform',
  'oa-signform:view': 'oa-signform:view',
  'oa-signform:create': 'oa-signform:create',
  'oa-signform:approve': 'oa-signform:approve',
  'oa-signform:delete': 'oa-signform:delete',
  'oa-signform:template': 'oa-signform:template',
  'oa-signform:print-templates': 'oa-signform:print-templates',
  'oa-signform:settings': 'oa-signform:settings',
  'oa-signform:contact': 'oa-signform:contact',

  // ===== 通知/告警（【通知模块独立分割标志】权限码独立成组） =====
  'notify:route:view': 'notify:route:view',
  'notify:route:manage': 'notify:route:manage',

  // ===== 基础框架 =====
  'system-config': 'system-config',
  'department': 'department',
  'employee': 'employee',
  'user': 'user',
  'role': 'role',
  'permission': 'permission',
  'dict': 'dict',
  'data-permission': 'data-permission',
  'operation-log': 'operation-log',
  'dashboard-config': 'dashboard-config',
  'message': 'message',
  'gpo': 'gpo'
} as const

export type PermissionCode = (typeof PERM)[keyof typeof PERM]
