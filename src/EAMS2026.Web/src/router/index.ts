import { createRouter, createWebHistory } from 'vue-router'
import type { RouteRecordRaw } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { systemRoutes } from './modules/system.routes'
import { attendanceRoutes } from './modules/attendance.routes'
import { erpRoutes } from './modules/erp.routes'
import { oaRoutes } from './modules/oa.routes'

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
 * 应用路由配置。
 *
 * 路由采用嵌套结构：
 * - /login: 登录页面（无需认证）
 * - /: 主布局 MainLayout（需要认证），所有业务页面作为其子路由
 *
 * 子路由按业务模块拆分到 router/modules/ 下，各模块自行维护：
 * - system.routes.ts      基础框架（仪表盘/组织/系统管理/消息）
 * - attendance.routes.ts  考勤
 * - erp.routes.ts         ERP 辅助
 * - oa.routes.ts          OA（签呈）
 *
 * meta 字段说明：
 * - requiresAuth: 是否需要登录认证（默认 true）
 * - title: 页面标题（用于面包屑导航）
 * - icon: Element Plus 图标名称（用于侧边栏菜单）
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
    component: () => import('@/layouts/MainLayout.vue'),
    meta: { requiresAuth: true },
    redirect: '/dashboard',
    children: [
      ...systemRoutes,
      ...attendanceRoutes,
      ...erpRoutes,
      ...oaRoutes
    ]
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
 * 2. 未登录或 Token 过期 → 清除状态并跳转登录页
 * 3. 已登录 → 正常放行
 * 4. R5 安全加固：页面声明了 meta.permission 时校验当前用户权限码，
 *    无权限直接改 URL 进入 → 重定向仪表盘（super_admin 拥有全部权限）
 */
router.beforeEach((to, _from, next) => {
  const authStore = useAuthStore()
  if (to.meta.requiresAuth !== false) {
    if (!authStore.token || isTokenExpired(authStore.token)) {
      authStore.logout()
      next('/login')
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
