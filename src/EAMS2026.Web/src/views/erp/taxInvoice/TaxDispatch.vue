<template>
  <div class="tax-dispatch">
    <el-card v-loading="loading">
      <!-- 查询区：diva 左 70% 条件 + divb 右 30% 按钮组（高度占满） -->
      <el-form :model="query" inline class="tax-query-form">
        <div class="query-form-left">
          <el-form-item label="发货日期">
            <el-date-picker
              v-model="queryDateRange"
              type="daterange"
              range-separator="至"
              start-placeholder="开始日期"
              end-placeholder="结束日期"
              value-format="YYYY-MM-DD"
            />
          </el-form-item>
          <el-form-item label="客户名称">
            <el-input v-model="query.cusName" placeholder="客户名称，模糊匹配" clearable style="width: 180px" />
          </el-form-item>
          <el-form-item label="发货单号">
            <el-input v-model="query.cdlcode" placeholder="发货单号，模糊匹配" clearable style="width: 160px" />
          </el-form-item>
          <el-form-item>
            <el-button type="primary" @click="handleQuery">查询</el-button>
            <el-button @click="resetQuery">重置</el-button>
          </el-form-item>
        </div>
        <div class="query-form-right">
          <el-form-item>
            <el-button
              v-if="hasPermission(PERM['erp_tax:batch-invoice:template'])"
              @click="router.push('/erp/tax-template')"
            >模板管理</el-button>
            <el-button
              v-if="hasPermission(PERM['erp_tax:batch-invoice:base-data'])"
              @click="router.push('/erp/tax-base-data')"
            >基础数据</el-button>
            <el-button type="success" :disabled="selectedRows.length === 0" @click="openGenerateConfirm">
              生成开票模板（{{ selectedRows.length }}）
            </el-button>
          </el-form-item>
        </div>
      </el-form>

      <!-- 勾选行实时合计（按发票流水号分组：流水号_客户名:金额） -->
      <el-alert
        type="success"
        :closable="false"
        class="mb-16"
        style="padding: 8px 12px"
      >
        <template #title>
          <span style="font-weight: 600">
            已勾选 {{ checkedInvoiceCount }} 张发票（{{ selectedRows.length }} 行明细）
            <template v-for="g in checkedByInvoice" :key="g.no">
              ｜ {{ g.no }}_{{ g.cusName }}：{{ formatMoney(g.amount) }}
            </template>
            ｜ 合计发货单金额：<b>{{ formatMoney(checkedAmountSum) }}</b>
            <template v-if="Object.keys(colFilters).some(k => colFilters[k])">
              ｜ 当前筛选视图内合计：{{ formatMoney(visibleCheckedAmountSum) }}
            </template>
            <template v-if="selectedAmountSum != null">
              ｜ 多选金额合计：<b style="color:#e6a23c">{{ formatMoney(selectedAmountSum) }}</b>
            </template>
          </span>
        </template>
      </el-alert>

      <!-- 列头筛选工具条（vtable 表头不内嵌下拉，放表格上方；筛选逻辑不变） -->
      <div class="col-filter-bar mb-16">
        <span class="col-filter-title">快速筛选：</span>
        <el-checkbox v-model="showUnnamedCustomer" @change="handleColFilterChange">暂不定名</el-checkbox>
        <el-select v-model="colFilters.ddateMonth" placeholder="发货月份" clearable size="small" class="col-filter-select" @change="handleColFilterChange">
          <el-option v-for="m in ddateMonthOptions" :key="m" :label="m" :value="m" />
        </el-select>
        <el-select v-model="colFilters.ccusname" placeholder="客户名称" clearable filterable size="small" class="col-filter-select" @change="handleColFilterChange">
          <el-option v-for="n in ccusnameOptions" :key="n" :label="n" :value="n" />
        </el-select>
        <el-select v-model="colFilters.cPersonName" placeholder="客户经理" clearable filterable size="small" class="col-filter-select" @change="handleColFilterChange">
          <el-option v-for="n in cPersonNameOptions" :key="n" :label="n" :value="n" />
        </el-select>
        <el-select v-model="colFilters.cinvname" placeholder="存货" clearable filterable size="small" class="col-filter-select" @change="handleColFilterChange">
          <el-option v-for="n in cinvnameOptions" :key="n" :label="n" :value="n" />
        </el-select>
        <el-button size="small" @click="resetColFilters">清除筛选</el-button>
        <span class="col-filter-total">共 {{ total }} 行，筛选后 {{ filteredRows.length }} 行</span>
      </div>

      <!-- 勾选表：未开票发货单（ListTable 虚拟滚动，全量 3000-5000 行流畅） -->
      <ListTable
        :options="vTableOptions"
        :records="vTableRecords"
        :height="vTableHeight"
        :on-ready="handleVTableReady"
        @on-change-cell-value="onVTableCellChange"
        @on-resize-column-end="onVTableResizeEnd"
        @on-change-header-position="onVTableHeaderChange"
        @on-selected-cell="handleSelectedCell"
        @on-selected-clear="handleSelectedClear"
        style="width: 100%"
      />
    </el-card>

    <!-- 生成确认 -->
    <el-dialog v-model="confirmVisible" title="生成开票模板确认" width="520px">
      <div>勾选明细行：<b>{{ selectedRows.length }}</b> 行</div>
      <div>折扣质疑行：<b>{{ zkRowCount }}</b> 条（标红，仍会生成）</div>
      <div style="margin-top: 8px; color: #909399">将写入 U8 勾选中间表并调用生成存储过程，结果保存后可反复导出。</div>
      <template #footer>
        <el-button @click="confirmVisible = false">取消</el-button>
        <el-button type="primary" :loading="generating" @click="doGenerate">确认生成</el-button>
      </template>
    </el-dialog>

    <!-- 生成结果 + 导出 -->
    <el-dialog v-model="resultVisible" title="生成结果" width="760px" top="6vh">
      <el-descriptions v-if="currentBatch" :column="2" border>
        <el-descriptions-item label="批次号">{{ currentBatch.batchNo }}</el-descriptions-item>
        <el-descriptions-item label="批次时间">{{ formatDate(currentBatch.checkTime) }}</el-descriptions-item>
        <el-descriptions-item label="勾选行数">{{ currentBatch.totalCount }}</el-descriptions-item>
        <el-descriptions-item label="生成发票数">{{ currentBatch.resultCount }}</el-descriptions-item>
        <el-descriptions-item label="折扣质疑">{{ currentBatch.zkWarnCount }} 条</el-descriptions-item>
        <el-descriptions-item label="状态">{{ currentBatch.status }}</el-descriptions-item>
      </el-descriptions>

      <div style="margin-top: 16px">
        <el-form inline>
          <el-form-item label="导出模板版本">
            <el-select v-model="exportTemplateId" placeholder="选择模板版本" style="width: 280px">
              <el-option
                v-for="t in templates"
                :key="t.id"
                :label="`${t.name} (v${t.versionNo})${t.active ? ' [生效]' : ''}`"
                :value="t.id"
              />
            </el-select>
          </el-form-item>
          <el-form-item>
            <el-button type="primary" :disabled="!exportTemplateId" @click="doExport">导出 xlsx</el-button>
          </el-form-item>
        </el-form>
      </div>

      <el-table v-if="currentBatch" :data="previewRows" border max-height="300">
        <el-table-column prop="发票流水号" label="发票流水号" width="150" />
        <el-table-column prop="发票类型" label="发票类型" width="130" />
        <el-table-column prop="购买方名称" label="购买方名称" min-width="160" show-overflow-tooltip />
        <el-table-column prop="memo_fhd" label="备注(发货单)" min-width="140" show-overflow-tooltip />
      </el-table>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { taxBatchInvoiceApi, type UninvoicedDispatchRow, type TaxTemplate } from '@/api/taxBatchInvoice'
import { PERM } from '@/permissions'
import { ListTable } from '@visactor/vue-vtable'
import { register } from '@visactor/vtable'
import { InputEditor } from '@visactor/vtable-editors'
register.editor('input', new InputEditor())

const router = useRouter()
const authStore = useAuthStore()
const hasPermission = (code: string) => authStore.hasPermission(code)

const loading = ref(false)
const generating = ref(false)
const query = ref({
  cusName: '',
  cdlcode: '',
  page: 1,
  pageSize: 10000  // 全量加载（约 3000-5000 行），列头筛选/合计在本地完成，贴近 Excel 体验
})
const queryDateRange = ref<[string, string] | null>(defaultMonthRange())

/** 默认查询日期：本月1日 到 今天（YYYY-MM-DD） */
function defaultMonthRange(): [string, string] {
  const now = new Date()
  const first = new Date(now.getFullYear(), now.getMonth(), 1)
  const fmt = (d: Date) =>
    `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
  return [fmt(first), fmt(now)]
}
const rows = ref<UninvoicedDispatchRow[]>([])
const total = ref(0)
// 勾选行 = 手工录入了发票流水号的行（金税平台按流水号归并开票）
const selectedRows = computed(() => rows.value.filter(r => r.taxAutoid && r.taxAutoid.trim().length > 0))
// 勾选明细中的折扣质疑行数（computed 避免模板内 filter 重复执行）
const zkRowCount = computed(() => selectedRows.value.filter(r => r.isZk).length)

// ==================== 勾选行实时合计（按发票流水号） ====================
/** 勾选流水号张数（同一流水号的多行归并开具一张税票 → 按 taxAutoid 去重） */
const checkedInvoiceCount = computed(() => new Set(selectedRows.value.map(r => r.taxAutoid?.trim()).filter(Boolean)).size)
/** 勾选行合计发货单金额（ISum 之和，用于计算开票金额） */
const checkedAmountSum = computed(() => selectedRows.value.reduce((sum, r) => sum + (r.iSum ?? 0), 0))
/** 按发票流水号分组汇总（同流水号多行金额相加 = 一张票的开票金额；同流水号客户名一致） */
const checkedByInvoice = computed(() => {
  const map = new Map<string, { no: string; cusName: string; amount: number }>()
  for (const r of selectedRows.value) {
    const no = r.taxAutoid?.trim()
    if (!no) continue
    const g = map.get(no) ?? { no, cusName: r.ccusname ?? '', amount: 0 }
    g.amount += r.iSum ?? 0
    if (g.cusName !== (r.ccusname ?? '')) g.cusName = g.cusName || (r.ccusname ?? '')
    map.set(no, g)
  }
  return Array.from(map.values())
})
/** 当前筛选视图内勾选行合计金额（列头筛选后只看视图内，便于核对） */
const visibleCheckedAmountSum = computed(() =>
  filteredRows.value
    .filter(r => r.taxAutoid && r.taxAutoid.trim().length > 0)
    .reduce((sum, r) => sum + (r.iSum ?? 0), 0)
)

// ==================== 列头下拉筛选（本地，全量数据） ====================
const colFilters = ref<Record<string, string>>({})
/** 「暂不定名」checkbox：默认关闭=隐藏客户名称包含「暂不定名」的客户；勾选后显示 */
const showUnnamedCustomer = ref(false)
/** 某字段去重后的可选值（列头下拉选项，按字典序） */
function distinctOptions(prop: (r: UninvoicedDispatchRow) => string | null | undefined) {
  const s = new Set<string>()
  for (const r of rows.value) {
    const v = prop(r)
    if (v) s.add(v)
  }
  return Array.from(s).sort((a, b) => a.localeCompare(b, 'zh-CN'))
}
const ccusnameOptions = computed(() => distinctOptions(r => r.ccusname))
const cPersonNameOptions = computed(() => distinctOptions(r => r.cPersonName))
const cwhNameOptions = computed(() => distinctOptions(r => r.cwhName))
const cinvnameOptions = computed(() => distinctOptions(r => r.cinvname))
const ddateMonthOptions = computed(() => {
  const s = new Set<string>()
  for (const r of rows.value) {
    if (r.ddate) s.add(r.ddate.slice(0, 7))
  }
  return Array.from(s).sort().reverse()  // 月份倒序（最近在前）
})
/** 应用列头筛选后的展示行（勾选/合计仍基于全量 rows，筛选仅影响视图） */
const filteredRows = computed(() => {
  let list = rows.value
  // 暂不定名 checkbox：默认关闭（隐藏），勾选后显示客户名称包含「暂不定名」的客户
  if (!showUnnamedCustomer.value) {
    list = list.filter(r => !(r.ccusname && r.ccusname.includes('暂不定名')))
  }
  if (colFilters.value.ccusname) list = list.filter(r => r.ccusname === colFilters.value.ccusname)
  if (colFilters.value.cPersonName) list = list.filter(r => r.cPersonName === colFilters.value.cPersonName)
  if (colFilters.value.cwhName) list = list.filter(r => r.cwhName === colFilters.value.cwhName)
  if (colFilters.value.cinvname) list = list.filter(r => r.cinvname === colFilters.value.cinvname)
  if (colFilters.value.ddateMonth) list = list.filter(r => r.ddate && r.ddate.slice(0, 7) === colFilters.value.ddateMonth)
  return list
})
function resetColFilters() {
  colFilters.value = {}
}

/** 列头筛选变化：filteredRows 由 colFilters 响应式推导，此处无需额外处理（占位防模板引用缺失） */
function handleColFilterChange() {
  // no-op：filteredRows computed 自动重算
}

// ==================== 动态列定义（列宽/列序可拖动，localStorage 记忆） ====================
interface DispatchColumn {
  key: string            // 唯一标识（localStorage 记忆用）
  label: string
  prop?: string
  width?: number
  minWidth?: number
  fixed?: 'left' | 'right'
  sortable?: boolean
  align?: 'left' | 'center' | 'right'
  showOverflowTooltip?: boolean
  /** 渲染类型：input=流水号输入框；date=日期；money=金额；rate=税率；tag=标记；filter=列头下拉筛选 */
  type?: 'input' | 'date' | 'money' | 'rate' | 'tag' | 'filter'
  /** type=filter 时对应的 colFilters 键 */
  filterKey?: string
}
const COL_LAYOUT_KEY = 'tax-dispatch-col-layout'
const defaultColumns: DispatchColumn[] = [
  { key: 'taxAutoid', label: '流水号', width: 75, fixed: 'left', type: 'input' },
  { key: 'cdlcode', label: '发货单号', prop: 'cdlcode', width: 150 },
  { key: 'ddate', label: '发货日期', prop: 'ddate', width: 125, sortable: true, type: 'date', filterKey: 'ddateMonth' },
  { key: 'ccuscode', label: '客户编码', prop: 'ccuscode', width: 100 },
  { key: 'ccusname', label: '客户名称', prop: 'ccusname', minWidth: 60, showOverflowTooltip: true, type: 'filter', filterKey: 'ccusname' },
  { key: 'ccusperson', label: '联系人', prop: 'ccusperson', width: 90 },
  { key: 'cPersonName', label: '客户经理', prop: 'cPersonName', width: 110, type: 'filter', filterKey: 'cPersonName' },
  { key: 'cinvcode', label: '存货编码', prop: 'cinvcode', width: 110 },
  { key: 'cinvname', label: '存货', prop: 'cinvname', minWidth: 60, showOverflowTooltip: true, type: 'filter', filterKey: 'cinvname' },
  { key: 'cinvstd', label: '型号', prop: 'cinvstd', width: 110 },
  { key: 'iquantity', label: '数量', prop: 'iquantity', width: 90, align: 'right' },
  { key: 'iTaxUnitPrice', label: '含税单价', prop: 'iTaxUnitPrice', width: 105, align: 'right', type: 'money' },
  { key: 'iSum', label: '金额', prop: 'iSum', width: 115, align: 'right', type: 'money' },
  { key: 'itaxrate', label: '税率', prop: 'itaxrate', width: 75, align: 'right', type: 'rate' },
  { key: 'goodsTaxCode', label: '税收分类编码', prop: 'goodsTaxCode', width: 120 },
  { key: 'taxpayerID', label: '纳税人识别号', prop: 'taxpayerID', width: 150 },
  { key: 'mark', label: '标记', width: 150, align: 'center', type: 'tag' }
]
/** 仅加载记忆的列宽（列序保持默认，样式不记忆）：从 localStorage 读取 widths 应用到默认列 */
function loadColumnLayout(): DispatchColumn[] {
  try {
    const raw = localStorage.getItem(COL_LAYOUT_KEY)
    if (!raw) return defaultColumns
    const saved = JSON.parse(raw) as { widths?: Record<string, number> }
    const cols = defaultColumns.map(c => ({ ...c }))
    // 仅应用记忆列宽（列序/其它样式一律默认）
    if (saved.widths) {
      for (const c of cols) if (saved.widths[c.key] != null) c.width = saved.widths[c.key]
    }
    return cols
  } catch {
    return defaultColumns
  }
}
const columns = ref<DispatchColumn[]>(loadColumnLayout())
/** 仅保存列宽（浏览器只自动保存和加载列表列宽数据） */
function saveColumnLayout() {
  try {
    localStorage.setItem(COL_LAYOUT_KEY, JSON.stringify({
      widths: Object.fromEntries(columns.value.map(c => [c.key, c.width]))
    }))
  } catch { /* localStorage 不可用时静默忽略 */ }
}

// ==================== vtable（ListTable）列定义与选项 ====================
/** 行着色：已生成 → 黄底；折扣质疑 → 红底。
 *  注意：已生成仅提示该发货单明细已生成过开票批次数据（防重复勾选），不阻断勾选；
 *  本功能只生成上传开税票的数据，真正已开票以「税票导入并核销」为准。 */
function cellStyle(args: any) {
  const row = args?.row as UninvoicedDispatchRow | undefined
  if (!row) return undefined
  if (isGenerated(row.idlsid)) return { bgColor: '#fdf6ec' } as const
  if (row.isZk) return { bgColor: '#fef0f0' } as const
  return undefined
}

/** 将业务列定义（columns）转为 vtable 列定义 */
const vTableColumns = computed(() =>
  columns.value.map(col => {
    const def: Record<string, unknown> = {
      field: col.key,
      title: col.label,
      width: col.width ?? 120,
      minWidth: col.minWidth,
      align: col.align ?? 'left',
      sort: !!col.sortable,
      style: cellStyle
    }
    if (col.type === 'input') {
      // 发票流水号：原生 input 编辑器内联录入
      def.editor = 'input'
    } else if (col.type === 'date') {
      // 发货日期：仅日期部分 yyyy-MM-dd（批次时间等仍用 formatDate 全格式）
      def.fieldFormat = (record: any) => {
        const v = record?.['ddate']
        return v ? String(v).slice(0, 10) : ''
      }
    } else if (col.type === 'money') {
      def.fieldFormat = (record: any) => formatMoney(record?.[col.prop!])
    } else if (col.type === 'rate') {
      def.fieldFormat = (record: any) => record?.['itaxrate'] != null ? record['itaxrate'] + '%' : ''
    } else if (col.type === 'tag') {
      // 标记列：已生成 / 折扣质疑文本。
      // 已生成 = 该发货单明细已生成过开票批次数据（仅生成上传开税票的数据，非真正已开票），
      //          用于防重复勾选，只提示不阻断；真正已开票以「税票导入并核销」为准。
      def.fieldFormat = (record: any) => {
        const parts: string[] = []
        if (record && isGenerated(record['idlsid'])) parts.push('已生成')
        if (record && record['isZk']) parts.push('折扣质疑')
        return parts.join(' ')
      }
    }
    return def
  })
)

/** 表数据（vtable records = 筛选后行） */
const vTableRecords = computed(() => filteredRows.value)

/** vtable options：列宽拖拽、列序拖拽、冻结首列、复制选中、文本自动换行（表头+表体）、单击进入编辑 */
const vTableOptions = computed(() => ({
  columns: vTableColumns.value,
  records: vTableRecords.value,
  defaultColWidth: 120,
  columnResize: true,
  dragHeaderMode: 'column' as const,
  frozenColCount: 1, // 冻结发票流水号列
  keyboardOptions: { copySelected: true },
  autoFillHandle: false,
  autoWrapText: true,   // 表头/单元格文本自动换行（超长内容完整显示）
  heightMode: 'autoHeight' as const,  // 行高随内容自适应（换行后不被裁切；合法值 standard|adaptive|autoHeight）
  defaultRowHeight: 36,
  editCellTrigger: 'click' as const,  // 单击进入编辑（默认 doubleclick）
  // 滚动条始终显示（不随滚动自动隐藏）：合法值 always|scrolling|none|focus
  theme: {
    scrollStyle: { visible: 'always' as const },
    // 表头（首行）样式：浅灰背景 + 加粗，与数据行区分
    headerStyle: {
      bgColor: '#f5f7fa',
      color: '#303133',
      fontWeight: 'bold'
    },
    // 数据行斑马纹 + hover 整行高亮（防看串行）
    bodyStyle: {
      bgColor: (args: any) => (args?.row % 2 === 0 ? '#ffffff' : '#fafafa'),
      hover: { inlineRowBgColor: '#e6f4ff' as const }
    }
  }
}))

/** 表格高度：自适应显示器高度（减去查询区/合计条/筛选条/页边距），超出部分由 vtable 内部滚动条滚动 */
const viewportHeight = ref(window.innerHeight)
const vTableHeight = computed(() => Math.max(360, viewportHeight.value - 280))
function onWindowResize() {
  viewportHeight.value = window.innerHeight
}

/** 列宽拖拽结束 → 记忆列宽（args.col 含 field/width） */
function onVTableResizeEnd(args: any) {
  const field = args?.col?.field ?? args?.field
  const width = args?.width ?? args?.col?.width
  const col = columns.value.find(c => c.key === field)
  if (col && typeof width === 'number' && width > 0) {
    col.width = width
    saveColumnLayout()
  }
}

/** 列序拖拽结束 → 按新顺序重排 columns 并记忆（args.columns 为新顺序列定义数组） */
function onVTableHeaderChange(args: any) {
  const order: string[] = (args?.columns ?? []).map((c: any) => c?.field).filter(Boolean)
  if (order.length === 0) return
  const byKey = new Map(columns.value.map(c => [c.key, c]))
  const reordered: DispatchColumn[] = []
  for (const k of order) {
    const c = byKey.get(k)
    if (c && !reordered.includes(c)) reordered.push(c)
  }
  for (const c of columns.value) if (!reordered.includes(c)) reordered.push(c)
  columns.value = reordered
  saveColumnLayout()
}

/** 单元格编辑完成（发票流水号录入）→ 更新行数据，勾选/合计由 selectedRows computed 实时推导 */
function onVTableCellChange(args: any) {
  const row = args?.row as UninvoicedDispatchRow | undefined
  if (!row) return
  const val = args?.newValue
  row.taxAutoid = val != null ? String(val) : ''
}

// ==================== 多选金额合计（Excel 式选中求和） ====================
/** 当前多选区域的金额合计（仅统计「金额 iSum」列被选中的单元格；null=无多选） */
const selectedAmountSum = ref<number | null>(null)
let vTableInstance: any = null
function handleVTableReady(instance: any) {
  vTableInstance = instance
}
/** 多选事件：遍历选中 ranges，命中金额列时按记录累加 iSum */
function handleSelectedCell(args: any) {
  const ranges: { start: { col: number; row: number }; end: { col: number; row: number } }[] = args?.ranges ?? []
  if (ranges.length === 0) {
    selectedAmountSum.value = null
    return
  }
  // 金额列在 vtable 列定义中的索引（与 columns 顺序一致；冻结列也计索引）
  const iSumColIdx = vTableColumns.value.findIndex(c => c.field === 'iSum')
  if (iSumColIdx < 0) {
    selectedAmountSum.value = null
    return
  }
  let sum = 0
  for (const r of ranges) {
    const c0 = Math.min(r.start.col, r.end.col)
    const c1 = Math.max(r.start.col, r.end.col)
    const r0 = Math.min(r.start.row, r.end.row)
    const r1 = Math.max(r.start.row, r.end.row)
    if (c0 > iSumColIdx || c1 < iSumColIdx) continue // 该区域不含金额列
    for (let row = r0; row <= r1; row++) {
      const rec = vTableInstance?.getRecordByCell?.(iSumColIdx, row) as UninvoicedDispatchRow | undefined
      sum += rec?.iSum ?? 0
    }
  }
  selectedAmountSum.value = sum
}
function handleSelectedClear() {
  selectedAmountSum.value = null
}

// 已生成 idlsid（颜色警示，不阻断勾选）
const generatedIdlsids = ref<Set<number>>(new Set())

// 生成/导出
const confirmVisible = ref(false)
const resultVisible = ref(false)
const currentBatch = ref<Awaited<ReturnType<typeof taxBatchInvoiceApi.getBatch>>['data'] | null>(null)
const templates = ref<TaxTemplate[]>([])
const exportTemplateId = ref<number | null>(null)

function formatDate(v: string | null | undefined) {
  return v ? v.slice(0, 19).replace('T', ' ') : ''
}
function formatMoney(v: number | null | undefined) {
  return v != null ? v.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : ''
}

/** 已生成集合：当前查询日期范围内已生成过开票批次的 idlsid（标记列提示用，防重复勾选，不阻断） */
function isGenerated(idlsid: number) {
  return generatedIdlsids.value.has(idlsid)
}

async function loadGeneratedIdlsids() {
  try {
    const res = await taxBatchInvoiceApi.getGeneratedIdlsids(queryDateRange.value?.[0], queryDateRange.value?.[1])
    generatedIdlsids.value = new Set(res.data ?? [])
  } catch {
    generatedIdlsids.value = new Set()
  }
}

async function handleQuery() {
  loading.value = true
  try {
    const res = await taxBatchInvoiceApi.queryDispatch({
      dateFrom: queryDateRange.value?.[0],
      dateTo: queryDateRange.value?.[1],
      cusName: query.value.cusName || undefined,
      cdlcode: query.value.cdlcode || undefined,
      page: query.value.page,
      pageSize: query.value.pageSize
    })
    rows.value = res.data!.items
    total.value = res.data!.total
  } finally {
    loading.value = false
  }
  await loadGeneratedIdlsids()
}

function resetQuery() {
  query.value = { cusName: '', cdlcode: '', page: 1, pageSize: 10000 }
  queryDateRange.value = defaultMonthRange()
  handleQuery()
}

function openGenerateConfirm() {
  if (selectedRows.value.length === 0) {
    ElMessage.warning('请先勾选要开票的发货单明细')
    return
  }
  confirmVisible.value = true
}

async function doGenerate() {
  generating.value = true
  try {
    const req = {
      dateFrom: queryDateRange.value?.[0] ?? null,
      dateTo: queryDateRange.value?.[1] ?? null,
      items: selectedRows.value.map(r => ({
        idlsid: r.idlsid,
        taxAutoid: r.taxAutoid ?? '',
        cdlcode: r.cdlcode,
        ddate: r.ddate ?? null,
        ccuscode: r.ccuscode,
        ccusname: r.ccusname,
        cinvcode: r.cinvcode,
        cinvname: r.cinvname,
        cinvstd: r.cinvstd ?? null,
        quantity: r.iquantity ?? null,
        unitPrice: r.iTaxUnitPrice ?? null,
        sum: r.iSum ?? null,
        taxRate: r.itaxrate ?? null,
        cinvccode: r.cinvccode ?? null,
        memo: r.dlsMemo ?? null
      }))
    }
    const created = await taxBatchInvoiceApi.createBatch(req)
    const batchId = created.data!.batchId
    const gen = await taxBatchInvoiceApi.generate(batchId)
    ElMessage.success(`生成完成：结果 ${gen.data!.resultCount} 行，折扣质疑 ${gen.data!.zkWarnCount} 条`)

    currentBatch.value = (await taxBatchInvoiceApi.getBatch(batchId)).data!
    await loadTemplates()
    exportTemplateId.value = templates.value.find(t => t.active)?.id ?? null
    resultVisible.value = true
    confirmVisible.value = false
    await handleQuery()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '生成失败')
  } finally {
    generating.value = false
  }
}

async function loadTemplates() {
  try {
    const res = await taxBatchInvoiceApi.listTemplates()
    templates.value = res.data ?? []
  } catch {
    templates.value = []
  }
}

async function doExport() {
  if (!exportTemplateId.value || !currentBatch.value) return
  try {
    const blob = await taxBatchInvoiceApi.exportBatch(currentBatch.value.id, exportTemplateId.value)
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `开票模板_${currentBatch.value.batchNo}.xlsx`
    a.click()
    URL.revokeObjectURL(url)
    ElMessage.success('导出成功')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '导出失败')
  }
}

/** 结果预览：取发票基本信息结果集（resultSet=2）前 50 行 */
const previewRows = ref<Record<string, unknown>[]>([])

onMounted(async () => {
  window.addEventListener('resize', onWindowResize)
  window.addEventListener('beforeunload', onWindowBeforeUnload)
  // 打开页面不自动查询（避免大范围默认日期查询拖慢首屏），由用户点击「查询」触发
  await loadTemplates()
})
/** 页面关闭/刷新前兜底保存列宽列序（正常路径已在拖拽结束时保存，此处防漏） */
function onWindowBeforeUnload() {
  saveColumnLayout()
}
onUnmounted(() => {
  window.removeEventListener('resize', onWindowResize)
  window.removeEventListener('beforeunload', onWindowBeforeUnload)
  saveColumnLayout() // 关闭功能（路由离开/组件销毁）时兜底保存列宽列序
})

// 结果对话框打开时填充预览
watch(resultVisible, v => {
  if (v && currentBatch.value) {
    const rs = currentBatch.value.resultSets.find(s => s.resultSet === 2)
    previewRows.value = (rs?.rows ?? []).slice(0, 50)
  }
})
</script>

<style scoped>
/* 查询区分栏：diva 左 70% 条件 + divb 右 30% 按钮组（高度占满） */
.tax-query-form {
  display: flex;
  flex-wrap: nowrap;
  align-items: stretch;
  gap: 0;
}
.tax-query-form .query-form-left {
  flex: 1 1 auto; /* 占 form 总宽 70%（剩余空间） */
  min-width: 0;
  display: flex;
  flex-wrap: wrap;
  align-items: flex-start;
  gap: 0;
}
.tax-query-form .query-form-left :deep(.el-form-item) {
  margin-bottom: 8px;
  margin-right: 24px;
  flex: 0 0 auto;
}
.tax-query-form .query-form-right {
  flex: 0 0 20%; /* 占 form 总宽 20% */
  min-width: 0;
  display: flex;
  flex-direction: column;
  justify-content: center; /* 垂直居中，高度占满 */
  align-items: flex-end;
  border-left: 1px solid #ebeef5; /* 与左侧分栏视觉分隔 */
  padding-left: 16px;
  margin-left: 16px;
}
.tax-query-form .query-form-right :deep(.el-form-item) {
  margin-bottom: 0;
  margin-right: 0;
}
.tax-query-form .query-form-right :deep(.el-form-item__content) {
  justify-content: flex-end;
}

/* 列头筛选工具条 */
.col-filter-bar {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.col-filter-title {
  font-size: 13px;
  color: #606266;
  white-space: nowrap;
}
.col-filter-select {
  width: 160px;
}
.col-filter-total {
  font-size: 13px;
  color: #909399;
  white-space: nowrap;
}
</style>
