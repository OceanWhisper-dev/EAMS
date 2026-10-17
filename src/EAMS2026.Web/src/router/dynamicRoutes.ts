import type { RouteRecordRaw, Router } from 'vue-router'
import type { MenuNode } from '@/stores/auth'
import { componentMap, HIDDEN_ROUTE_PATHS, STATIC_ALWAYS_PATHS, type ComponentEntry } from './componentMap'

/**
 * 动态路由安装器（半数据驱动）。
 *
 * 路由来源：
 * - 静态固定页（STATIC_ALWAYS_PATHS）：登录即可访问，应用启动即注册（含 '/' 重定向目标 /dashboard）；
 * - 菜单页：登录后由 /my-menu 返回的菜单树（数据驱动）逐叶映射 componentMap 安装；
 * - 隐藏页（HIDDEN_ROUTE_PATHS）：带参数的详情/设计器/新建等非导航页，随动态安装一并注册，
 *   访问控制由路由守卫按 meta.permission 校验。
 *
 * 菜单结构（层级/名称/排序/图标/可见性）完全由 sys_permissions 决定；
 * 本模块只负责把菜单 path 接到前端组件上（组件必须打包进 bundle）。
 */

/** 主布局路由名（children 挂载点） */
export const LAYOUT_ROUTE_NAME = 'Layout'

/** 已安装的动态路由名（登出时逐个卸载，防止上一个用户的页面残留） */
const addedRouteNames: string[] = []

/** 是否已安装（应用生命周期内仅装一次；登出/重登后重置重装） */
let installed = false

/** 路由安装器所属 Router 引用（登出时逐个卸载动态路由用） */
let installRouterRef: Router | null = null

/** 动态路由是否已安装（守卫据此决定是否按 my-menu 安装并重试导航） */
export function isDynamicRoutesInstalled(): boolean {
  return installed
}

function toRoute(path: string, entry: ComponentEntry): RouteRecordRaw {
  // 去掉前导 '/'：作为 Layout 子路由相对路径注册，URL 与旧静态路由完全一致
  const childPath = path.replace(/^\//, '')
  return {
    path: childPath,
    name: entry.name,
    component: entry.component,
    meta: {
      title: entry.title,
      ...(entry.permission ? { permission: entry.permission } : {})
    }
  }
}

/**
 * 将菜单树中的叶子页安装为 Layout 子路由（幂等；重复调用直接返回）。
 * 仅处理叶子节点且 path 命中 componentMap 的菜单——与 SidebarMenu 的渲染规则一致
 * （容器节点只展开不导航，无 path 或外链 path 不产生路由）。
 */
export function installDynamicRoutes(router: Router, menus: MenuNode[]): void {
  if (installed) return
  installRouterRef = router

  const seen = new Set<string>()
  const add = (path: string) => {
    if (seen.has(path)) return
    const entry = componentMap[path]
    if (!entry) return
    seen.add(path)
    addedRouteNames.push(entry.name)
    router.addRoute(LAYOUT_ROUTE_NAME, toRoute(path, entry))
  }

  const walk = (nodes: MenuNode[]) => {
    for (const node of nodes) {
      if (node.children && node.children.length > 0) {
        walk(node.children)
        continue
      }
      const path = node.path?.trim()
      if (!path || STATIC_ALWAYS_PATHS.includes(path)) continue // 固定页已静态注册
      add(path)
    }
  }
  walk(menus)

  // 隐藏页不在菜单树中，始终安装
  for (const path of HIDDEN_ROUTE_PATHS) add(path)

  installed = true
}

/**
 * 卸载全部动态路由并重置安装状态（登出/切换用户时调用）。
 * 静态固定页不卸载。
 */
export function resetDynamicRoutes(): void {
  if (installRouterRef) {
    for (const name of addedRouteNames) {
      if (installRouterRef.hasRoute(name)) installRouterRef.removeRoute(name)
    }
  }
  addedRouteNames.length = 0
  installed = false
}

/** 静态固定页路由（应用启动即注册，登录前后均可访问） */
export function staticAlwaysRoutes(): RouteRecordRaw[] {
  return STATIC_ALWAYS_PATHS.map(path => {
    const entry = componentMap[path]
    if (!entry) throw new Error(`componentMap 缺少静态固定页映射: ${path}`)
    return toRoute(path, entry)
  })
}
