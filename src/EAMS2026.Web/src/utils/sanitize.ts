/**
 * 前端 HTML 净化工具（存储型 XSS 纵深防御）
 *
 * 后端入库时已按白名单净化 reasonDesc 等富文本字段（HtmlSanitizer），
 * 此处对历史遗留数据 / 前端展示做二次兜底，保证 v-html 渲染面安全。
 *
 * DOMPurify 配置：
 * - 允许常用排版标签与图片/链接/表格/字体
 * - 禁脚本/样式/iframe/object/embed，剥离 on* 事件与 javascript: 协议
 * - 保留 style 内常见排版属性（颜色/字体/边框/对齐/间距）
 */
import DOMPurify from 'dompurify'

DOMPurify.addHook('afterSanitizeAttributes', (node) => {
  // 兜底：移除仍可能残留的事件属性
  for (const attr of Array.from(node.attributes)) {
    const name = attr.name.toLowerCase()
    if (name.startsWith('on')) node.removeAttribute(name)
  }
  // a/img 目标协议净化（URL 协议白名单）
  if (node.tagName === 'A' || node.tagName === 'IMG') {
    const url = node.getAttribute('href') || node.getAttribute('src') || ''
    if (url && !/^(https?:|mailto:|tel:|#|\/)/i.test(url.trim())) {
      node.removeAttribute('href')
      node.removeAttribute('src')
    }
  }
  // 链接强制安全
  if (node.tagName === 'A' && node.getAttribute('target') === '_blank') {
    node.setAttribute('rel', 'noopener noreferrer')
  }
})

const ALLOWED_TAGS = [
  'p', 'br', 'div', 'span', 'strong', 'b', 'em', 'i', 'u', 's',
  'ul', 'ol', 'li', 'blockquote', 'hr',
  'h1', 'h2', 'h3', 'h4', 'h5', 'h6',
  'table', 'thead', 'tbody', 'tfoot', 'tr', 'th', 'td', 'caption',
  'img', 'a', 'font', 'sub', 'sup', 'code', 'pre', 'small', 'big'
]

const ALLOWED_ATTR = [
  'href', 'title', 'target', 'rel', 'alt', 'width', 'height',
  'colspan', 'rowspan', 'align', 'border', 'cellspacing', 'cellpadding',
  'color', 'size', 'face', 'start', 'type', 'value'
]

/**
 * 打印窗口专用白名单：在展示白名单基础上放宽文档级/样式能力标签。
 * 打印模板（contentHtml）需要 <style>/<link> 与 class/style 属性才能正确排版，
 * 展示白名单会剥离它们导致打印样式全丢（曾发生回归，见 sanitizePrintHtml 防回归注释）。
 */
const PRINT_ALLOWED_TAGS = [
  ...ALLOWED_TAGS,
  'html', 'head', 'body', 'title', 'meta', 'style', 'link'
]

/** 打印窗口专用属性白名单：新增样式/布局相关属性 */
const PRINT_ALLOWED_ATTR = [
  ...ALLOWED_ATTR,
  'class', 'id', 'style', 'media', 'charset', 'content', 'name', 'http-equiv'
]

/** 打印窗口强制剥离的可执行/外部内容标签（连同内容删除，不允许退化为文本残留） */
const PRINT_FORBID_CONTENTS = [
  'script', 'iframe', 'object', 'embed', 'svg', 'math', 'template',
  'noscript', 'video', 'audio', 'source', 'track', 'applet', 'base'
]

/**
 * 打印专用 HTML 净化。
 *
 * 【防回归警告】浏览器打印预览/打印窗口写入时 MUST 使用本函数，禁止改回 sanitizeHtml。
 * 历史教训：
 * 1. 曾用展示白名单 sanitizeHtml 净化打印 HTML，其白名单不含 style/link 标签与
 *    class/style 属性，导致打印模板全部样式被剥离（浏览器打印预览样式全无）。
 * 2. 放宽白名单后仍无样式——DOMPurify 默认按 fragment 解析，即使 ALLOWED_TAGS 含
 *    style，完整文档（<html><head><style>…</head><body>…）中的 <style> 块仍会被剥离。
 *    必须配合 WHOLE_DOCUMENT: true（打印 HTML 本就是完整文档）才能保留 <style>。
 *    已用 jsdom+DOMPurify 实测验证：WHOLE_DOCUMENT:true 下 style/class/内联 style
 *    完整保留，script/iframe/on* 事件与 javascript: 协议仍全部剥离。
 * 安全底线与 sanitizeHtml 一致：
 * - 剥离 script/iframe/object/embed/svg/math 等可执行标签（连同内容）
 * - 剥离 on* 事件属性与 javascript:/vbscript:/data:/file: 危险协议（沿用全局 hook）
 * - 打印模板由管理员维护（半可信来源），reasonDesc 等富文本替换值后端已 HtmlSanitizer 净化
 */
export function sanitizePrintHtml(html: string | null | undefined): string {
  if (!html) return ''
  return DOMPurify.sanitize(html, {
    WHOLE_DOCUMENT: true,
    ALLOWED_TAGS: PRINT_ALLOWED_TAGS,
    ALLOWED_ATTR: PRINT_ALLOWED_ATTR,
    ALLOW_DATA_ATTR: false,
    FORBID_CONTENTS: PRINT_FORBID_CONTENTS,
  })
}

/**
 * 净化 HTML 字符串；非字符串/空值原样返回。
 * @param html 待净化 HTML（可为 null/undefined）
 * @returns 净化后的安全 HTML
 */
export function sanitizeHtml(html: string | null | undefined): string {
  if (!html) return ''
  return DOMPurify.sanitize(html, {
    ALLOWED_TAGS,
    ALLOWED_ATTR,
    ALLOW_DATA_ATTR: false,
  })
}

/** 对 contentData 对象中的富文本字段做兜底净化 */
export function sanitizeContentData(data: Record<string, unknown> | null | undefined): Record<string, unknown> | undefined {
  if (!data || typeof data !== 'object') return data as Record<string, unknown> | undefined
  const out: Record<string, unknown> = { ...data }
  for (const key of ['reasonDesc', 'brandDiff', 'priceDiff']) {
    if (typeof out[key] === 'string') out[key] = sanitizeHtml(out[key] as string)
  }
  return out
}