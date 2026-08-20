import type { Directive } from 'vue'
import { useAuthStore } from '@/stores/auth'

interface PermissionHiddenState {
  parent: HTMLElement | null
  anchor: Node | null
}

/**
 * v-permission 权限控制指令
 * C5 修复：不再用 display:none 隐藏（对 el-table-column / flex 布局会残留占位或破坏布局），
 * 而是从 DOM 移除元素，并在权限恢复时插回原位置。
 * 对 v-for 列表项、el-table-column 等结构敏感元素，请优先改用 v-if="hasPermission(...)"。
 */
export const permission: Directive = {
  mounted(el: HTMLElement, binding) {
    const authStore = useAuthStore()
    const value = binding.value
    if (value && !authStore.hasPermission(value)) {
      hideElement(el)
    }
  },
  updated(el: HTMLElement, binding) {
    const authStore = useAuthStore()
    const value = binding.value
    if (value && !authStore.hasPermission(value)) {
      hideElement(el)
    } else {
      restoreElement(el)
    }
  }
}

function hideElement(el: HTMLElement) {
  if (el.dataset.permissionHidden === 'true') return // 已隐藏，避免重复移除
  // 移除前记录原位置，供权限恢复时插回
  const state: PermissionHiddenState = { parent: el.parentElement, anchor: el.nextSibling }
  ;(el as unknown as { _permissionState?: PermissionHiddenState })._permissionState = state
  el.dataset.permissionHidden = 'true'
  el.remove()
}

function restoreElement(el: HTMLElement) {
  if (el.dataset.permissionHidden !== 'true') return // 未隐藏
  const state = (el as unknown as { _permissionState?: PermissionHiddenState })._permissionState
  el.removeAttribute('data-permission-hidden')
  delete (el as unknown as { _permissionState?: PermissionHiddenState })._permissionState
  if (state?.parent) {
    // 锚点可能已随列表重排被移除，此时退化为追加到父节点末尾
    const anchor = state.anchor && state.anchor.isConnected ? state.anchor : null
    state.parent.insertBefore(el, anchor)
  }
}
