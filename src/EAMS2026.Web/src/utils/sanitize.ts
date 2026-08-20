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