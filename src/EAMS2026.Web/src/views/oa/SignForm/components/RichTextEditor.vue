<template>
  <div class="rich-text-editor" :class="{ 'is-readonly': readonly }">
    <!-- 工具栏（编辑模式） -->
    <div v-if="editor && !readonly" class="editor-toolbar">
      <!-- 文本格式 -->
      <el-tooltip content="加粗" placement="top">
        <button :class="{ 'is-active': editor.isActive('bold') }" @click="editor.chain().focus().toggleBold().run()" type="button"><b>B</b></button>
      </el-tooltip>
      <el-tooltip content="斜体" placement="top">
        <button :class="{ 'is-active': editor.isActive('italic') }" @click="editor.chain().focus().toggleItalic().run()" type="button"><i>I</i></button>
      </el-tooltip>
      <el-tooltip content="下划线" placement="top">
        <button :class="{ 'is-active': editor.isActive('underline') }" @click="editor.chain().focus().toggleUnderline().run()" type="button"><u>U</u></button>
      </el-tooltip>
      <el-tooltip content="删除线" placement="top">
        <button :class="{ 'is-active': editor.isActive('strike') }" @click="editor.chain().focus().toggleStrike().run()" type="button"><s>S</s></button>
      </el-tooltip>

      <span class="separator" />

      <!-- 字号（支持手动输入） -->
      <el-tooltip content="字号" placement="top">
        <el-select v-model="fontSize" size="small" style="width:80px" placeholder="字号" @change="applyFontSize" clearable filterable allow-create>
          <el-option v-for="s in fontSizes" :key="s" :label="s" :value="s" />
        </el-select>
      </el-tooltip>

      <span class="separator" />

      <el-tooltip content="有序列表" placement="top">
        <button :class="{ 'is-active': editor.isActive('orderedList') }" @click="editor.chain().focus().toggleOrderedList().run()" type="button">1.</button>
      </el-tooltip>
      <el-tooltip content="无序列表" placement="top">
        <button :class="{ 'is-active': editor.isActive('bulletList') }" @click="editor.chain().focus().toggleBulletList().run()" type="button">•</button>
      </el-tooltip>

      <span class="separator" />

      <el-tooltip content="文字颜色" placement="top">
        <el-color-picker v-model="pickerColor" size="small" show-alpha :predefine="presetColors" @change="applyColor" @clear="clearColor" />
      </el-tooltip>
      <!-- 背景色：在表格内设置单元格底色，在表格外设置文字高亮 -->
      <el-tooltip :content="isInTable ? '单元格底色' : '文字高亮色'" placement="top">
        <el-color-picker v-model="pickerBgColor" size="small" show-alpha :predefine="presetColors" @change="applyBgColor" @clear="clearBgColor" />
      </el-tooltip>

      <span class="separator" />

      <!-- 表格操作 -->
      <el-tooltip content="插入表格" placement="top">
        <button @click="insertTable" type="button" title="插入表格">
          <svg viewBox="0 0 24 24" width="16" height="16" fill="currentColor"><path d="M3 3h18v18H3V3zm2 2v4h14V5H5zm0 6v4h14v-4H5zm0 6v2h14v-2H5z"/></svg>
        </button>
      </el-tooltip>
      <el-tooltip content="上方插入行" placement="top">
        <button :class="{ 'is-disabled': !canAddRowBefore }" :disabled="!canAddRowBefore" @click="editor.chain().focus().addRowBefore().run()" type="button">▲</button>
      </el-tooltip>
      <el-tooltip content="下方插入行" placement="top">
        <button :class="{ 'is-disabled': !canAddRowAfter }" :disabled="!canAddRowAfter" @click="editor.chain().focus().addRowAfter().run()" type="button">▼</button>
      </el-tooltip>
      <el-tooltip content="删除行" placement="top">
        <button :class="{ 'is-disabled': !canDeleteRow }" :disabled="!canDeleteRow" @click="editor.chain().focus().deleteRow().run()" type="button">✕行</button>
      </el-tooltip>
      <el-tooltip content="左侧插入列" placement="top">
        <button :class="{ 'is-disabled': !canAddColBefore }" :disabled="!canAddColBefore" @click="editor.chain().focus().addColumnBefore().run()" type="button">◀</button>
      </el-tooltip>
      <el-tooltip content="右侧插入列" placement="top">
        <button :class="{ 'is-disabled': !canAddColAfter }" :disabled="!canAddColAfter" @click="editor.chain().focus().addColumnAfter().run()" type="button">▶</button>
      </el-tooltip>
      <el-tooltip content="删除列" placement="top">
        <button :class="{ 'is-disabled': !canDeleteCol }" :disabled="!canDeleteCol" @click="editor.chain().focus().deleteColumn().run()" type="button">✕列</button>
      </el-tooltip>
      <el-tooltip content="合并单元格" placement="top">
        <button :class="{ 'is-active': editor.isActive('table') && canMerge }" :disabled="!canMerge" @click="editor.chain().focus().mergeCells().run()" type="button">合并</button>
      </el-tooltip>
      <el-tooltip content="拆分单元格" placement="top">
        <button :class="{ 'is-active': editor.isActive('table') && canSplit }" :disabled="!canSplit" @click="editor.chain().focus().splitCell().run()" type="button">拆分</button>
      </el-tooltip>
      <el-tooltip content="删除表格" placement="top">
        <button :class="{ 'is-disabled': !isInTable }" :disabled="!isInTable" @click="editor.chain().focus().deleteTable().run()" type="button">✕表</button>
      </el-tooltip>

      <span class="separator" />

      <el-tooltip content="清除格式" placement="top">
        <button @click="editor.chain().focus().unsetAllMarks().clearNodes().run()" type="button"><span style="font-size:12px;">清除</span></button>
      </el-tooltip>
    </div>

    <editor-content :editor="editor" class="editor-content" />
  </div>
</template>

<script setup lang="ts">
import { ref, watch, computed, onBeforeUnmount } from 'vue'
import { useEditor, EditorContent } from '@tiptap/vue-3'
import StarterKit from '@tiptap/starter-kit'
import Underline from '@tiptap/extension-underline'
import { TextStyle } from '@tiptap/extension-text-style'
import { Color } from '@tiptap/extension-color'
import Highlight from '@tiptap/extension-highlight'
import Placeholder from '@tiptap/extension-placeholder'
import { Table } from '@tiptap/extension-table'
import { TableRow } from '@tiptap/extension-table-row'
import { TableCell } from '@tiptap/extension-table-cell'
import { TableHeader } from '@tiptap/extension-table-header'
import { Extension } from '@tiptap/core'
import { sanitizeHtml } from '@/utils/sanitize'

// ===== 自定义字号扩展 =====
const FontSize = Extension.create({
  name: 'fontSize',
  addOptions() {
    return { types: ['textStyle'] }
  },
  addGlobalAttributes() {
    return [{
      types: this.options.types,
      attributes: {
        fontSize: {
          default: null,
          parseHTML: el => el.style.fontSize?.replace(/['"]/g, '') || null,
          renderHTML: attrs => attrs.fontSize ? { style: `font-size:${attrs.fontSize}` } : {},
        },
      },
    }]
  },
  addCommands() {
    return {
      setFontSize: (size: string) => ({ chain }) => chain().setMark('textStyle', { fontSize: size }).run(),
      unsetFontSize: () => ({ chain }) => chain().setMark('textStyle', { fontSize: null }).removeEmptyTextStyle().run(),
    }
  },
})

// ===== 单元格背景色扩展（扩展 TableCell 添加 backgroundColor 属性） =====
const CellWithBackground = TableCell.extend({
  addAttributes() {
    return {
      ...this.parent?.(),
      backgroundColor: {
        default: null,
        parseHTML: el => (el as HTMLElement).style.backgroundColor || null,
        renderHTML: attrs => attrs.backgroundColor ? { style: `background-color:${attrs.backgroundColor}` } : {},
      },
    }
  },
})

const props = withDefaults(defineProps<{
  modelValue?: string
  placeholder?: string
  readonly?: boolean
  minHeight?: string
}>(), {
  modelValue: '',
  placeholder: '请输入内容',
  readonly: false,
  minHeight: '120px',
})

const emit = defineEmits<{
  'update:modelValue': [value: string]
}>()

// ===== 字号 =====
const fontSizes = ['8px', '9px', '10px', '11px', '12px', '14px', '16px', '18px', '20px', '24px', '28px', '36px', '48px', '72px']
const fontSize = ref<string | null>(null)

// ===== 颜色 =====
const pickerColor = ref<string | null>(null)
const pickerBgColor = ref<string | null>(null)

const presetColors = [
  '#000000', '#333333', '#666666',
  '#999999', '#cccccc', '#ffffff',
  '#f5222d', '#fa8c16', '#fadb14',
  '#52c41a', '#1890ff', '#722ed1',
  '#13c2c2', '#eb2f96',
  '#fff1f0', '#fff7e6', '#fffbe6',
  '#f6ffed', '#e6f7ff', '#f9f0ff',
]

// ===== 表格按钮状态 =====
const isInTable = computed(() => editor.value?.isActive('table') ?? false)
const canAddRowBefore = computed(() => editor.value?.can().addRowBefore() ?? false)
const canAddRowAfter = computed(() => editor.value?.can().addRowAfter() ?? false)
const canDeleteRow = computed(() => editor.value?.can().deleteRow() ?? false)
const canAddColBefore = computed(() => editor.value?.can().addColumnBefore() ?? false)
const canAddColAfter = computed(() => editor.value?.can().addColumnAfter() ?? false)
const canDeleteCol = computed(() => editor.value?.can().deleteColumn() ?? false)
const canMerge = computed(() => editor.value?.can().mergeCells() ?? false)
const canSplit = computed(() => editor.value?.can().splitCell() ?? false)

function insertTable() {
  editor.value?.chain().focus().insertTable({ rows: 3, cols: 3, withHeaderRow: true }).run()
}

// ===== 清理 Office 粘贴 HTML =====
function cleanOfficeHtml(html: string): string {
  let cleaned = html
    .replace(/<meta[^>]*>/gi, '')
    .replace(/<link[^>]*>/gi, '')
    .replace(/<style[^>]*>[^<]*<\/style>/gi, '')
    .replace(/<!--\[if[^>]*>.*?<!\[endif\]-->/gis, '')
    .replace(/<o:p>[^<]*<\/o:p>/gi, '')
    .replace(/<o:p\/>/gi, '')
    .replace(/<w:[^>]*>[^<]*<\/w:[^>]*>/gi, '')
    .replace(/<w:[^>]*\/>/gi, '')
    .replace(/ class="Mso[^"]*"/gi, '')
    .replace(/ lang="[^"]*"/gi, '')

  cleaned = cleaned.replace(/ style="([^"]*)"/gi, (_full, styleVal: string) => {
    let s = styleVal
    if (s.match(/mso-border-alt:/i) && !s.includes('border:') && !s.includes('border-')) {
      s += ';border:1px solid #ccc;'
    }
    s = s.replace(/mso-background:\s*([^;]+);?/gi, 'background-color: $1;')
    s = s.replace(/mso-[^;]+;?/gi, '')
    s = s.trim().replace(/;+$/, '').trim()
    return s ? ` style="${s}"` : ''
  })

  const tempDiv = document.createElement('div')
  tempDiv.innerHTML = cleaned
  tempDiv.querySelectorAll('table').forEach(table => {
    const style = (table as HTMLElement).getAttribute('style') || ''
    if (!style.includes('border')) {
      (table as HTMLElement).setAttribute('style', (style + ';border-collapse:collapse;border:1px solid #ccc;').replace(/^;/, ''))
    }
    table.querySelectorAll('td, th').forEach(cell => {
      const cellStyle = cell.getAttribute('style') || ''
      if (!cellStyle.includes('border')) {
        cell.setAttribute('style', (cellStyle + ';border:1px solid #ccc;padding:4px 8px;').replace(/^;/, ''))
      }
    })
  })

  return tempDiv.innerHTML
    .replace(/\n{3,}/g, '\n\n')
    .trim()
}

const editor = useEditor({
  content: props.modelValue,
  editable: !props.readonly,
  extensions: [
    StarterKit.configure({
      heading: false,
      codeBlock: false,
      horizontalRule: false,
      blockquote: false,
      code: false,
    }),
    Underline,
    TextStyle,
    Color,
    Highlight.configure({ multicolor: true }),
    Placeholder.configure({ placeholder: props.placeholder }),
    Table.configure({ resizable: true, cellMinWidth: 50 }),
    TableRow,
    CellWithBackground,  // 带背景色支持的 TableCell
    TableHeader,
    FontSize,
  ],
  editorProps: {
    attributes: { class: 'prose prose-sm max-w-none' },
    transformPastedHTML: cleanOfficeHtml,
  },
  onUpdate: ({ editor: ed }) => {
    syncToolbarState(ed)
    // 存储型 XSS 纵深防御：富文本输出前按白名单净化
    emit('update:modelValue', sanitizeHtml(ed.getHTML()))
  },
  onSelectionUpdate: ({ editor: ed }) => {
    syncToolbarState(ed)
  },
})

// 同步工具栏状态
function syncToolbarState(ed: any) {
  if (!ed) return
  const attrs = ed.getAttributes('textStyle')
  fontSize.value = attrs.fontSize || null
  pickerColor.value = ed.isActive('textStyle') ? (ed.getAttributes('textStyle').color || null) : null
  // 在表格内时，读取单元格背景色
  if (ed.isActive('tableCell')) {
    const cellAttrs = ed.getAttributes('tableCell')
    pickerBgColor.value = cellAttrs.backgroundColor || null
  }
}

// 外部 modelValue 变化 → 同步到编辑器
watch(() => props.modelValue, (newVal) => {
  const ed = editor.value
  if (!ed) return
  if (newVal !== ed.getHTML()) {
    ed.commands.setContent(newVal || '', { emitUpdate: false })
  }
})

// readonly 变化
watch(() => props.readonly, (val) => {
  editor.value?.setEditable(!val)
})

// ===== 工具栏命令 =====
function applyFontSize(size: string | null) {
  if (size) {
    // TipTap 编辑器实例类型未暴露 chain() 方法（第三方库类型不完整），as any 为库适配，暂不处理
    (editor.value as any)?.chain().focus().setFontSize(size).run()
  } else {
    // 同上：TipTap chain() 类型缺失，暂不处理
    (editor.value as any)?.chain().focus().unsetFontSize().run()
  }
}

function applyColor(color: string) {
  editor.value?.chain().focus().setColor(color).run()
}

function clearColor() {
  editor.value?.chain().focus().unsetColor().run()
  pickerColor.value = null
}

function applyBgColor(color: string) {
  const ed = editor.value
  if (!ed) return
  if (ed.isActive('table')) {
    // 在表格内 → 设置整行单元格底色
    const { from } = ed.state.selection
    const tr = ed.state.tr
    // 找到当前光标所在的 tableRow
    let rowPos = -1
    ed.state.doc.descendants((node: any, pos: number) => {
      if (node.type.name === 'tableRow' && pos <= from && from < pos + node.nodeSize) {
        rowPos = pos
        return false
      }
      return true
    })
    // 找到该行所有 tableCell
    const cells: { pos: number }[] = []
    if (rowPos >= 0) {
      const row = ed.state.doc.nodeAt(rowPos)
      row?.forEach((child: any, offset: number) => {
        if (child.type.name === 'tableCell' || child.type.name === 'tableHeader') {
          cells.push({ pos: rowPos + 1 + offset })
        }
      })
    }
    // 如果没找到行（跨行选择），fallback 到选区内的单元格
    if (cells.length === 0) {
      const { from: f, to: t } = ed.state.selection
      ed.state.doc.nodesBetween(f, t, (node: any, pos: number) => {
        if (node.type.name === 'tableCell' || node.type.name === 'tableHeader') {
          cells.push({ pos })
        }
      })
    }
    cells.forEach(({ pos }) => {
      const attrs = { ...ed.state.doc.nodeAt(pos)?.attrs, backgroundColor: color }
      tr.setNodeMarkup(pos, undefined, attrs)
    })
    if (cells.length > 0) ed.view.dispatch(tr)
    pickerBgColor.value = color
  } else {
    // 在表格外 → 文字高亮
    ed.chain().focus().setHighlight({ color }).run()
    pickerBgColor.value = color
  }
}

function clearBgColor() {
  const ed = editor.value
  if (!ed) return
  if (ed.isActive('table')) {
    const { from } = ed.state.selection
    const tr = ed.state.tr
    // 找到当前光标所在的 tableRow
    let rowPos = -1
    ed.state.doc.descendants((node: any, pos: number) => {
      if (node.type.name === 'tableRow' && pos <= from && from < pos + node.nodeSize) {
        rowPos = pos
        return false
      }
      return true
    })
    const cells: { pos: number }[] = []
    if (rowPos >= 0) {
      const row = ed.state.doc.nodeAt(rowPos)
      row?.forEach((child: any, offset: number) => {
        if (child.type.name === 'tableCell' || child.type.name === 'tableHeader') {
          cells.push({ pos: rowPos + 1 + offset })
        }
      })
    }
    if (cells.length === 0) {
      const { from: f, to: t } = ed.state.selection
      ed.state.doc.nodesBetween(f, t, (node: any, pos: number) => {
        if (node.type.name === 'tableCell' || node.type.name === 'tableHeader') {
          cells.push({ pos })
        }
      })
    }
    cells.forEach(({ pos }) => {
      const attrs = { ...ed.state.doc.nodeAt(pos)?.attrs, backgroundColor: null }
      tr.setNodeMarkup(pos, undefined, attrs)
    })
    if (cells.length > 0) ed.view.dispatch(tr)
  } else {
    ed.chain().focus().unsetHighlight().run()
  }
  pickerBgColor.value = null
}

onBeforeUnmount(() => {
  editor.value?.destroy()
})
</script>

<style scoped>
.rich-text-editor {
  border: 1px solid #dcdfe6;
  border-radius: 4px;
  overflow: hidden;
  transition: border-color 0.2s;
}
.rich-text-editor:focus-within {
  border-color: #409eff;
}
.rich-text-editor.is-readonly {
  border-color: transparent;
  background: transparent;
}

.editor-toolbar {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 2px;
  padding: 4px 8px;
  border-bottom: 1px solid #dcdfe6;
  background: #fafafa;
}
.editor-toolbar button {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  width: 28px;
  height: 28px;
  border: 1px solid transparent;
  border-radius: 3px;
  background: transparent;
  cursor: pointer;
  font-size: 14px;
  color: #333;
  padding: 0;
  transition: background 0.15s;
}
.editor-toolbar button:hover {
  background: #e6e6e6;
}
.editor-toolbar button.is-active {
  background: #d9e6ff;
  border-color: #a0c4ff;
}
.editor-toolbar button.is-disabled {
  opacity: 0.35;
  cursor: not-allowed;
}
.separator {
  display: inline-block;
  width: 1px;
  height: 20px;
  background: #dcdfe6;
  margin: 0 4px;
}

.editor-content :deep(.ProseMirror) {
  min-height: v-bind(minHeight);
  padding: 8px 12px;
  font-size: 14px;
  line-height: 1.6;
  outline: none;
}
.editor-content :deep(.ProseMirror p) {
  margin: 0;
}
.editor-content :deep(.ProseMirror p.is-editor-empty:first-child::before) {
  content: attr(data-placeholder);
  float: left;
  color: #adb5bd;
  pointer-events: none;
  height: 0;
}
/* 表格样式 */
.editor-content :deep(table) {
  border-collapse: collapse;
  width: 100%;
  margin: 8px 0;
}
.editor-content :deep(th),
.editor-content :deep(td) {
  border: 1px solid #ccc;
  padding: 6px 10px;
  vertical-align: top;
  min-width: 40px;
}
.editor-content :deep(th) {
  background: #f5f5f5;
  font-weight: 600;
}
.editor-content :deep(.selectedCell) {
  background: #e8f0fe;
}
/* 列宽拖动手柄 */
.editor-content :deep(.column-resize-handle),
.editor-content :deep(.tableResizeHandle),
.editor-content :deep([data-resize-handle]),
.editor-content :deep(div[style*="cursor"]) {
  cursor: col-resize !important;
}
/* 拖拽条悬停高亮 */
.editor-content :deep(.tableResizeHandle:hover) {
  background: #409eff !important;
  opacity: 0.6;
}
</style>