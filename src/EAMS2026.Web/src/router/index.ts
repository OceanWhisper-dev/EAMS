import { createRouter, createWebHistory } from 'vue-router'
import type { RouteRecordRaw } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { staticAlwaysRoutes, installDynamicRoutes, isDynamicRoutesInstalled } from './dynamicRoutes'

/**
 * 将 base64url 转为标准 base64（JWT 使用 base64url，atob 只支持标准 base64）
 */
function base64UrlDecode(str: string): string {
  str = str.replace(/-/g, '+').replace(/_/g, '/')
  while (str.length % 4) str += '='
  return str
}

/**
 * 检查 JWT Token 是否已过期。
 * 解析 Token 的 payload（Base64 编码的 JSON），比对 exp 字段与当前时间。
 *
 * @param token - JWT Token 字符串
 * @returns true 表示 Token 已过期或格式无效
 */
function isTokenExpired(token: string): boolean {
  try {
    const payload = JSON.parse(atob(base64UrlDecode(token.split('.')[1])))
    const now = Math.floor(Date.now() / 1000)
    return payload.exp && payload.exp < now
  } catch {
    return true
  }
}

/**
 * 应用路由配置（半数据驱动）。
 *
 * 静态部分（启动即注册）：
 * - /login: 登录页面（无需认证）
 * - /: 主布局 MainLayout（需要认证）+ 固定子页（/dashboard、/profile，登录即可访问）
 *
 * 动态部分（登录后按 my-menu 安装，见 dynamicRoutes.ts）：
 * - 菜单页：菜单树叶子节点 → componentMap 映射为 Layout 子路由
 * - 隐藏页：带参数的详情/设计器/新建等非导航页，随动态安装一并注册
 *
 * 菜单结构（层级/名称/排序/图标/可见性）由 sys_permissions 数据驱动，改库即生效；
 * path → 组件 的接合点在 router/componentMap.ts（组件必须打包进 bundle，代码维护）。
 *
 * meta 字段说明：
 * - requiresAuth: 是否需要登录认证（默认 true）
 * - title: 页面标题（用于多标签页标题）
 * - permission: 页面级权限码（路由守卫校验，防止改 URL 越权进入）
 */
const routes: RouteRecordRaw[] = [
  {
    path: '/login',
    name: 'Login',
    component: () => import('@/views/Login.vue'),
    meta: { requiresAuth: false }
  },
  {
    path: '/',
    name: 'Layout',
    component: () => import('@/layouts/MainLayout.vue'),
    meta: { requiresAuth: true },
    redirect: '/dashboard',
    children: staticAlwaysRoutes()
  }
]

const router = createRouter({
  history: createWebHistory(), // HTML5 History 模式，不需要 URL 中的 #
  routes
})

/**
 * 全局路由守卫。
 * 在每次路由跳转前检查：
 * 1. 目标页面是否需要认证（meta.requiresAuth !== false）
 * 2. 未登录或 Token 过期 → 清除状态并跳转登录页（logout 内部卸载动态路由，防跨会话残留）
 * 3. 已登录但动态路由未安装（首次进入或刷新页面）→ 确保菜单已加载并安装，
 *    然后重试本次导航；菜单中不存在该页面（无权限或路径错误）→ 回仪表盘，避免空白页
 * 4. R5 安全加固：页面声明了 meta.permission 时校验当前用户权限码，
 *    无权限直接改 URL 进入 → 重定向仪表盘（super_admin 拥有全部权限）
 */
router.beforeEach(async (to, _from, next) => {
  const authStore = useAuthStore()
  if (to.meta.requiresAuth !== false) {
    if (!authStore.token || isTokenExpired(authStore.token)) {
      authStore.logout()
      next('/login')
      return
    }
    // 半数据驱动：动态路由未安装时先按 my-menu 安装再重试（仅一次，installed 幂等）
    if (!isDynamicRoutesInstalled()) {
      if (authStore.menus.length === 0) await authStore.loadMenus()
      installDynamicRoutes(router, authStore.menus)
      // addRoute 后 to.matched 仍是旧路由表的解析结果（空），必须重新 resolve 判断
      const resolved = router.resolve(to.fullPath)
      if (resolved.matched.length === 0) {
        // 菜单里没有这个页面（未授权或路径不存在）→ 回仪表盘
        next('/dashboard')
        return
      }
      next({ path: to.path, query: to.query, hash: to.hash, replace: true })
      return
    }
    // 兜底：路由已安装后仍导航到未注册路径（如按钮跳转的页面漏加常驻安装列表）→ 回仪表盘，避免空白页
    if (to.matched.length === 0) {
      next('/dashboard')
      return
    }
    // R5 修复：页面级权限码校验（防止绕过菜单直接改 URL 进入无权限页面）
    const requiredPermission = to.meta.permission as string | undefined
    if (requiredPermission && !authStore.isAdmin && !authStore.hasPermission(requiredPermission)) {
      next('/dashboard')
      return
    }
  }
  next()
})

export default router
