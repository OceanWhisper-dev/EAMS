import axios from 'axios'
import type { AxiosRequestConfig } from 'axios'
import { ElMessage } from 'element-plus'
import { useAuthStore } from '@/stores/auth'

/** 后端统一响应格式 { success, data, message } */
export interface ApiResult<T = any> {
  success: boolean
  data?: T
  message?: string
}

/** 分页响应格式 */
export interface PagedData<T> {
  items: T[]
  total: number
  page: number
  pageSize: number
  totalPages: number
}

/**
 * Axios 实例封装。
 *
 * 功能：
 * 1. 请求拦截器：自动携带 JWT Token
 * 2. 响应拦截器：统一处理业务错误（success=false）和 HTTP 错误（401/网络错误）
 *
 * 使用方式：
 *   import request from '@/utils/request'
 *   const res = await request.get('/user?page=1')
 *   const res = await request.post('/user', { username: 'test' })
 */
const request = axios.create({
  baseURL: import.meta.env.VITE_API_BASE ?? '/api',    // 所有请求前缀 /api，Vite 代理到后端 http://localhost:5106
  timeout: Number(import.meta.env.VITE_API_TIMEOUT) || 30000      // 默认30秒超时
})

// ==================== 请求拦截器 ====================
request.interceptors.request.use(config => {
  const authStore = useAuthStore()
  // 自动携带 JWT Token，格式: Bearer <token>
  if (authStore.token) {
    config.headers.Authorization = `Bearer ${authStore.token}`
  }
  return config
})

// ==================== 响应拦截器 ====================
request.interceptors.response.use(
  // 成功响应处理
  response => {
    const data = response.data
    // 后端统一返回 { success, data, message }
    // success=false 表示业务逻辑失败（如"用户名已存在"），弹出错误提示
    if (data.success === false) {
      ElMessage.error(data.message || '请求失败')
      return Promise.reject(new Error(data.message))
    }
    return data
  },
  // 错误响应处理
  error => {
    const { config, response } = error
    if (response?.status === 401) {
      // 401 未授权：Token 过期或无效
      // 排除登录请求本身（登录失败不应触发登出）
      const isLoginRequest = config?.url?.includes('/auth/login')
      if (!isLoginRequest) {
        const authStore = useAuthStore()
        authStore.logout()
        window.location.href = '/login'
      }
    } else {
      // 其他错误（网络中断、500等）弹出提示
      ElMessage.error(response?.data?.message || error.message || '网络错误')
    }
    return Promise.reject(error)
  }
)

export default request

/**
 * 类型化 API 请求对象。
 * 与 Axios 拦截器配合，自动解包 response.data，返回值直接为后端响应格式 T。
 *
 * 使用方式：
 *   import { api } from '@/utils/request'
 *   const res = await api.get<ApiResult<User[]>>('/user')
 *   res.data // => User[]
 */
export const api = {
  get<T = any>(url: string, config?: AxiosRequestConfig): Promise<T> {
    return request.get(url, config) as Promise<T>
  },
  post<T = any>(url: string, data?: any, config?: AxiosRequestConfig): Promise<T> {
    return request.post(url, data, config) as Promise<T>
  },
  put<T = any>(url: string, data?: any, config?: AxiosRequestConfig): Promise<T> {
    return request.put(url, data, config) as Promise<T>
  },
  patch<T = any>(url: string, data?: any, config?: AxiosRequestConfig): Promise<T> {
    return request.patch(url, data, config) as Promise<T>
  },
  delete<T = any>(url: string, config?: AxiosRequestConfig): Promise<T> {
    return request.delete(url, config) as Promise<T>
  }
}