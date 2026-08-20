/**
 * 签呈模板加载器
 *
 * 功能：
 *   1. 从 API 加载 layout_html / layout_css
 *   2. 使用 Vue 运行时编译器编译模板
 *   3. 缓存到 localStorage（含版本号校验，版本变更自动刷新）
 *   4. 失败时回退到默认模板
 */
import { compile, defineComponent, type Component } from 'vue'
import { signFormApi } from '@/api/signForm'
import { DEFAULT_LAYOUT_HTML, DEFAULT_LAYOUT_CSS } from './defaultLayout'

/** 缓存 KEY */
const CACHE_KEY_PREFIX = 'sign_layout_'

/** 编译结果 */
export interface CompiledTemplate {
  component: Component | null
  css: string
  version: number
  isDefault: boolean
  error?: string
}

/** 缓存条目 */
interface CacheEntry {
  html: string
  css: string
  version: number
  timestamp: number
}

/**
 * 从 DB 加载模板并编译
 *
 * @param templateCode 模板编码
 * @param skipCache    是否跳过 localStorage 缓存
 */
export async function loadAndCompileTemplate(
  templateCode: string,
  skipCache = false
): Promise<CompiledTemplate> {
  // 1. 尝试从缓存读取（跳过缓存检查版本时也要查）
  if (!skipCache) {
    const cached = loadCache(templateCode)
    if (cached) {
      // 快速版本校验：对比 API 的版本号
      const versionOk = await checkVersion(templateCode, cached.version)
      if (versionOk) {
        const compiled = tryCompile(cached.html, cached.css, cached.version)
        if (compiled) return compiled
      }
      // 版本不一致或编译失败 → 清除缓存重新拉取
      clearTemplateCache(templateCode)
    }
  }

  // 2. 从 API 加载
  try {
    const res = await signFormApi.getTemplate(templateCode)
    const tpl = res.data
    const html = tpl?.layoutHtml || ''
    const css = tpl?.layoutCss || ''
    const version = tpl?.version || 1

    if (html) {
      // 存入缓存
      saveCache(templateCode, { html, css, version, timestamp: Date.now() })

      const compiled = tryCompile(html, css, version)
      if (compiled) return compiled
    }

    // 3. DB 中没有布局模板，回退到默认
    return fallbackToDefault('数据库中没有布局模板，使用默认模板')
  } catch (e: any) {
    return fallbackToDefault('加载模板失败：' + (e?.message || '未知错误'))
  }
}

/**
 * 快速版本校验：对比缓存版本与 API 最新版本是否一致
 */
let versionCheckCache = new Map<string, { version: number; time: number }>()

async function checkVersion(code: string, cachedVersion: number): Promise<boolean> {
  const now = Date.now()
  const vc = versionCheckCache.get(code)
  // 版本检查结果仅 3 秒内有效（太短会多一次请求，太长会掩盖刚发生的模板应用导致的版本变化）
  if (vc && now - vc.time < 3_000) {
    return vc.version === cachedVersion
  }
  try {
    const res = await signFormApi.getTemplate(code)
    const apiVersion = res.data?.version ?? 0
    versionCheckCache.set(code, { version: apiVersion, time: now })
    return apiVersion === cachedVersion
  } catch {
    // 查询失败时信任缓存
    return true
  }
}

/**
 * 编译内存中的 HTML/CSS 为 Vue 组件（绕过 DB 与 localStorage 缓存）。
 * 用于"导入模板"后的动态预览等场景：直接用导入的 layoutHtml/layoutCss 渲染，
 * 与模板设计器"预览"标签页使用同一套编译逻辑，效果一致。
 * 编译结果按 (html+css) 缓存，避免重复打开时重复编译（compile 是主要 CPU 开销）。
 */
const inlineCompileCache = new Map<string, CompiledTemplate>()
/** 编译缓存最大条数，超出后清空（预览模板数量少，简单策略即可） */
const INLINE_CACHE_MAX = 50

export function compileInlineTemplate(html: string, css: string): CompiledTemplate {
  const key = html + '\u0000' + css
  const cached = inlineCompileCache.get(key)
  if (cached) return cached

  const compiled = tryCompile(html, css, 0)
  const result: CompiledTemplate = {
    component: compiled?.component ?? null,
    css: compiled?.css ?? css ?? '',
    version: 0,
    isDefault: false
  }
  if (inlineCompileCache.size >= INLINE_CACHE_MAX) {
    inlineCompileCache.clear()
  }
  inlineCompileCache.set(key, result)
  return result
}

/**
 * 模板安全校验（CR-2 修复，防回归：勿移除）：
 * 模板经运行时编译执行，禁止以下危险全局/语句，防止模板级存储型 XSS。
 * 仅拦截危险全局引用，不影响合法 Vue 指令（v-model/v-if/v-for/@click 回调、
 * {{ }} 插值表达式、模板对传入 props 的调用）。
 */
const DANGEROUS_PATTERNS: RegExp[] = [
  /\bwindow\s*[.[\]]/,        // window.* / window[...]
  /\bdocument\s*[.[\]]/,      // document.* / document[...]
  /\beval\s*\(/,              // eval(
  /\bnew\s+Function\s*\(/,    // new Function(
  /\bfetch\s*\(/,             // fetch(
  /\bXMLHttpRequest\b/,       // XMLHttpRequest
  /\bWebSocket\s*\(/,         // new WebSocket(
  /\blocalStorage\b/,         // localStorage
  /\bsessionStorage\b/,       // sessionStorage
  /\btop\s*[.[\]]/,           // top.*（跨窗口）
  /\bimport\s+[\w{*]/,        // import（ESM 动态加载）
  /\brequire\s*\(/,           // require(
]

function isTemplateSafe(html: string): boolean {
  if (!html) return true
  return !DANGEROUS_PATTERNS.some(re => re.test(html))
}

/**
 * 尝试编译 HTML 模板
 */
function tryCompile(
  html: string,
  css: string,
  version: number
): CompiledTemplate | null {
  try {
    // CR-2 安全校验（防回归：勿移除）——模板经运行时编译（defineComponent）执行，
    // 禁止危险全局引用，防止模板级存储型 XSS。仅拦截危险全局，不影响合法 Vue 语法
    // （v-model/v-if/v-for/@click 回调等）；命中返回 null 触发回退到默认模板。
    if (!isTemplateSafe(html)) {
      console.error('[TemplateLoader] 模板包含危险全局引用，已拒绝编译并回退默认模板')
      return null
    }
    const component = defineComponent({
        template: html,
        props: ['modelValue', 'readonly', 'fieldLabels', 'contactOptions', 'onCustomerRef', 'onCustomerEnter', 'onContentRef', 'onContentEnter'],
        emits: ['customerRef', 'customerEnter', 'contentRef'],
        data() {
          return { }
        },
        methods: {
          formatText(pattern: string, data: any) {
            if (!pattern) return ''
            return pattern.replace(/\{(\w+)\}/g, (_, key) => {
              return data?.[key] !== undefined && data?.[key] !== '' ? data[key] : '{' + key + '}'
            })
          }
        }
      })
    return {
      component,
      css: css || '',
      version,
      isDefault: false
    }
  } catch (e: any) {
    console.error('[TemplateLoader] compile error:', e)
    return null
  }
}

/**
 * 回退到默认模板
 */
function fallbackToDefault(reason: string): CompiledTemplate {
  const compiled = tryCompile(DEFAULT_LAYOUT_HTML, DEFAULT_LAYOUT_CSS, 0)
  return {
    component: compiled?.component ?? null,
    css: compiled?.css ?? DEFAULT_LAYOUT_CSS,
    version: 0,
    isDefault: true,
    error: reason
  }
}

// ===== 缓存操作 =====

function cacheKey(code: string): string {
  return CACHE_KEY_PREFIX + code
}

function loadCache(code: string): CacheEntry | null {
  try {
    const raw = localStorage.getItem(cacheKey(code))
    if (!raw) return null
    const entry: CacheEntry = JSON.parse(raw)
    // 缓存有效期 1 小时
    if (Date.now() - entry.timestamp > 3600_000) {
      localStorage.removeItem(cacheKey(code))
      return null
    }
    return entry
  } catch {
    return null
  }
}

function saveCache(code: string, entry: CacheEntry) {
  try {
    localStorage.setItem(cacheKey(code), JSON.stringify(entry))
  } catch {
    // localStorage 满等异常
  }
}

/**
 * 清除指定模板的缓存
 */
export function clearTemplateCache(templateCode?: string) {
  if (templateCode) {
    localStorage.removeItem(cacheKey(templateCode))
  } else {
    // 清除所有签呈布局缓存
    for (let i = 0; i < localStorage.length; i++) {
      const key = localStorage.key(i)
      if (key?.startsWith(CACHE_KEY_PREFIX)) {
        localStorage.removeItem(key)
      }
    }
  }
}
