<template>
  <div class="sign-form-renderer" :class="{ 'readonly-mode': readonly }">
    <!-- 加载提示 -->
    <div v-if="!layoutReady" class="loading-mask">
      <el-icon class="is-loading" :size="24"><Loading /></el-icon>
      <span style="margin-left:8px">加载签呈模板...</span>
    </div>

    <!-- 加载/编译失败提示（仅严重错误时显示） -->
    <div v-if="layoutReady && !layoutComponent" class="error-message">
      <el-alert title="模板编译失败" type="error" :closable="false" show-icon />
    </div>

    <!-- 编译后的布局 -->
    <component
      v-if="layoutComponent"
      :is="layoutComponent"
      :model-value="modelValue"
      :readonly="readonly"
      :field-labels="fieldLabels"
      :contact-options="contactOptions"
      :on-customer-ref="forwardCustomerRef"
      :on-customer-enter="forwardCustomerEnter"
    />

    <!-- 编译失败时的应急回退 -->
    <div v-if="layoutReady && !layoutComponent" class="fallback-error">
      <el-alert title="模板编译失败" type="error" :closable="false" show-icon />
    </div>
  </div>
</template>

<script setup lang="ts">
/**
 * DynamicFormRenderer
 *
 * 从 DB 加载 layout_html 并运行时编译为 Vue 组件进行渲染。
 * 同时加载 fields_config 解析字段标签，传给编译模板使标签动态化。
 * 失败时回退到内置默认模板（defaultLayout.ts）。
 * 支持 localStorage 缓存（含版本号）。
 */
import { ref, watch, onMounted, onUnmounted, type Component } from 'vue'
import { Loading } from '@element-plus/icons-vue'
import { loadAndCompileTemplate, compileInlineTemplate, clearTemplateCache } from '../utils/templateLoader'
import { signFormApi } from '@/api/signForm'

const props = defineProps<{
  templateCode?: string
  readonly?: boolean
  /** 跳过缓存强制重新加载 */
  skipCache?: boolean
  /** 直接使用传入的 layoutHtml（绕过 DB 加载），用于导入模板预览等场景 */
  inlineHtml?: string
  /** 与 inlineHtml 配套的 layoutCss */
  inlineCss?: string
}>()

const emit = defineEmits<{
  (e: 'customerRef'): void
  (e: 'customerEnter', keyword: string): void
}>()

const modelValue = defineModel<Record<string, any>>({ default: () => ({}) })

/** 编译后的组件 */
const layoutComponent = ref<Component | null>(null)
/** 是否为默认模板 */
const isDefaultTemplate = ref(false)
/** 加载就绪 */
const layoutReady = ref(false)
/** 错误/回退提示 */
const errorHint = ref('')
/** 字段标签映射 { fieldName: title } */
const fieldLabels = ref<Record<string, string>>({})
/** 联系人选项 { type: [{ label, value }] } */
const contactOptions = ref<Record<string, any[]>>({})

/** 从 fields_config 解析字段标签 */
function parseFieldLabels(code: string) {
  fieldLabels.value = {}
  loadFieldsConfig(code)
}

// ===== 模块级缓存（避免重复打开预览时重复请求 API） =====

/** 字段标签缓存 { code: { data, time } }，TTL 60 秒 */
const fieldsConfigCache = new Map<string, { data: Record<string, string>; time: number }>()
/** 联系人选项缓存（联系人映射与模板无关，全局共用一份），TTL 60 秒 */
let contactsCache: { data: Record<string, any[]>; time: number } | null = null
const CACHE_TTL_MS = 60_000

async function loadFieldsConfig(code: string) {
  const cached = fieldsConfigCache.get(code)
  if (cached && Date.now() - cached.time < CACHE_TTL_MS) {
    fieldLabels.value = cached.data
    return
  }
  try {
    const res = await signFormApi.getTemplate(code)
    const raw = res.data?.fieldsConfig
    if (raw && raw !== '{}') {
      const rules = JSON.parse(raw)
      if (Array.isArray(rules)) {
        const map: Record<string, string> = {}
        rules.forEach((r: any) => {
          if (r.field) map[r.field] = r.title || r.field
        })
        fieldLabels.value = map
        fieldsConfigCache.set(code, { data: map, time: Date.now() })
      }
    }
  } catch {
    // 静默失败
  }
}

/** 加载联系人选项（用于 TO/ATT/CC 下拉） */
async function loadContacts() {
  if (contactsCache && Date.now() - contactsCache.time < CACHE_TTL_MS) {
    contactOptions.value = contactsCache.data
    return
  }
  try {
    const [recv, att, ccRes] = await Promise.all([
      signFormApi.getContactMappings('receiver'),
      signFormApi.getContactMappings('attender'),
      signFormApi.getContactMappings('cc')
    ])
    const toOpts = (Array.isArray(recv?.data) ? recv.data : []).map((c: any) => ({
      label: c.displayName || c.employeeName || c.manualName || '',
      value: c.displayName || c.employeeName || c.manualName || ''
    }))
    const attOpts = (Array.isArray(att?.data) ? att.data : []).map((c: any) => ({
      label: c.displayName || c.employeeName || c.manualName || '',
      value: c.displayName || c.employeeName || c.manualName || ''
    }))
    const ccOpts = (Array.isArray(ccRes?.data) ? ccRes.data : []).map((c: any) => ({
      label: c.displayName || c.employeeName || c.manualName || '',
      value: c.displayName || c.employeeName || c.manualName || ''
    }))
    const result = {
      receiver: toOpts,
      attender: attOpts,
      ccList: ccOpts
    }
    contactOptions.value = result
    contactsCache = { data: result, time: Date.now() }
  } catch {
    // 静默失败
  }
}

/** 加载模板 */
async function loadLayout(code: string) {
  layoutReady.value = false
  try {
    // 传入 inlineHtml 时直接用内存中的 HTML/CSS 编译（绕过 DB 与缓存），
    // 与 DB 加载使用同一套编译逻辑，保证预览效果一致
    const result = props.inlineHtml
      ? compileInlineTemplate(props.inlineHtml, props.inlineCss || '')
      : await loadAndCompileTemplate(code, props.skipCache)
    layoutComponent.value = result.component
    isDefaultTemplate.value = result.isDefault
    errorHint.value = result.error || ''
    // 注入 CSS
    injectStyles(code, result.css)
    // 导入预览（inlineHtml 模式）只按导入文件自身内容渲染：
    // 不加载数据库的字段标签/联系人，避免预览被当前环境库配置"带偏"（两端预览保持一致）
    if (!props.inlineHtml) {
      // 加载字段标签（DB 模式，失败静默）
      await loadFieldsConfig(code)
      // 加载联系人选项（TO/ATT/CC 下拉）
      await loadContacts()
    }
  } catch (e: any) {
    console.error('[DynamicFormRenderer] load error:', e)
    errorHint.value = '模板加载异常：' + (e?.message || '')
  } finally {
    layoutReady.value = true
  }
}

// ===== CSS 注入管理 =====
const styleIdMap = new Map<string, string>()

function injectStyles(code: string, css: string) {
  const existingId = styleIdMap.get(code)
  if (existingId) {
    const old = document.getElementById(existingId)
    if (old) old.remove()
  }
  const id = 'sign-layout-style-' + code
  styleIdMap.set(code, id)

  if (!css) return
  const style = document.createElement('style')
  style.id = id
  style.textContent = css
  document.head.appendChild(style)
}

function removeStyles(code: string) {
  const id = styleIdMap.get(code)
  if (id) {
    const el = document.getElementById(id)
    if (el) el.remove()
    styleIdMap.delete(code)
  }
}

// ===== 生命周期 =====
const code = ref('')

onMounted(() => {
  code.value = props.templateCode || 'basic'
  loadLayout(code.value)
})

// 如果 templateCode 变化，重新加载
watch(() => props.templateCode, (newCode) => {
  if (newCode && newCode !== code.value) {
    removeStyles(code.value)
    code.value = newCode
    loadLayout(newCode)
  }
})

// 如果 inlineHtml 变化，重新加载（导入模板预览：弹窗组件可能被缓存，替换模板后需刷新渲染）
watch(() => props.inlineHtml, (newHtml) => {
  if (newHtml) {
    removeStyles(code.value)
    loadLayout(code.value)
  }
})

onUnmounted(() => {
  removeStyles(code.value)
})

/** 清除缓存（暴露给外部使用） */
function refresh(codeToClear?: string) {
  clearTemplateCache(codeToClear || code.value)
  if (codeToClear) {
    loadLayout(codeToClear)
  } else {
    loadLayout(code.value)
  }
}

defineExpose({ refresh })

/** 转发事件给父组件 */
function forwardCustomerRef() { emit('customerRef') }
function forwardCustomerEnter(kw: string) { emit('customerEnter', kw) }
</script>

<style scoped>
.sign-form-renderer {
  position: relative;
  min-height: 100px;
}
.loading-mask {
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 40px;
  color: #999;
  font-size: 14px;
}
.error-hint {
  margin-bottom: 12px;
}
.fallback-error {
  padding: 40px;
  text-align: center;
}
</style>
