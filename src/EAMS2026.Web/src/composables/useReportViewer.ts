import { ref, computed, watch, reactive } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import {
  reportApi, type ReportDetailDto, type ReportExecuteResult,
  type ReportTableViewDto, type SaveTableViewRequest,
  type TableViewShareDto
} from '@/api/report'
import { erpSettingsApi } from '@/api/erpSettings'
import request from '@/utils/request'
import { ElMessage } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { useSalespersonScope } from '@/composables/useSalespersonScope'
import { useReportCache } from '@/composables/useReportCache'

/**
 * 报表查看器核心逻辑（Q1-ReportViewer 拆分：原 ReportViewer.vue 854 行 script 迁移至此）。
 * 承载：报表加载/执行/分页/排序/筛选/列设置/VTable 配置/格式管理/缓存。
 * 组件仅保留模板绑定与解构，逻辑与 UI 分离。
 */

// 数据表过滤条件类型（DataFilterDialog 子组件共享）
export interface DataFilter {
  field: string
  operator: 'eq' | 'neq' | 'contains' | 'startsWith' | 'endsWith' | 'gt' | 'gte' | 'lt' | 'lte' | 'between' | 'empty' | 'notEmpty' | 'in'
  value: any
  value2?: any
  /** 该字段去重后的可选值列表（<50 条时多选框使用） */
  options?: { label: string; value: string }[]
  /** true=多选框选择, false=比较符+输入值 */
  isMulti?: boolean
}

// 报表状态缓存条目
interface ReportCacheEntry {
  report: ReportDetailDto | null
  result: ReportExecuteResult
  filterValues: Record<string, any>
  selectOptions: Record<string, { value: string | null; label: string }[]>
  dataFilters: DataFilter[]
  filterActive: boolean
  pivotRows: Record<string, unknown>[]
  currentPage: number
  currentSort: { field: string; direction: string }[]
  executionInfo: { durationMs: number; rowCount: number } | null
  totalLoadTime: number
  activeTab: string
  canManage: boolean
  canExport: boolean
  salespersonList: { code: string; name: string }[]
}

/** 标准化值：提取日期部分，null/undefined 转为空字符串 */
function normalizeVal(v: unknown): string {
  if (v === null || v === undefined) return ''
  const s = String(v)
  if (/^\d{4}-\d{2}-\d{2}/.test(s)) return s.slice(0, 10)
  return s
}

/** 判断是否日期格式 */
function isDateLike(s: string): boolean {
  return /^\d+[-/]\d+/.test(s)
}

/** daterange 动态默认值 'today'：[当日 00:00, 当日 23:59:59]（后端 between 为含边界，end 到秒级末） */
function todayRange(): Date[] {
  const now = new Date()
  return [
    new Date(now.getFullYear(), now.getMonth(), now.getDate()),
    new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59)
  ]
}

/**
 * 修复「当天至当天查无数据」：日期精度选择器（el-date-picker type=daterange）
 * 点选发出的 Date 时间部分为 00:00:00，若原样发往后端，
 * `senddate BETWEEN 当日00:00 AND 当日00:00` 只能命中恰好落在午夜的数据行。
 * 此处在发送前归一化：结束值恰为 00:00:00（日期精度）时扩展为当日 23:59:59。
 * 对非日期字段（如多选 in 的编码数组）安全：元素不是可解析日期时原样返回。
 */
function extendRangeEndOfDay(v: unknown): unknown {
  if (!Array.isArray(v) || v.length < 2) return v
  const end = v[1]
  if (end === null || end === undefined || end === '') return v
  const d = end instanceof Date ? end : new Date(String(end))
  if (isNaN(d.getTime())) return v
  if (d.getHours() === 0 && d.getMinutes() === 0 && d.getSeconds() === 0 && d.getMilliseconds() === 0) {
    return [v[0], new Date(d.getFullYear(), d.getMonth(), d.getDate(), 23, 59, 59)]
  }
  return v
}

/**
 * 修复「today 动态默认值被跨天旧缓存抢占」：defaultValue='today' 的语义是"当日"，
 * 但 sessionStorage 缓存优先恢复会把昨天/前天的范围一直复用（标签页跨天未关时最明显）。
 * 判断缓存值是否跨天过期：取首元素（数组）或自身（单值）的日期部分与今天比对。
 * 同日缓存保留（保住用户当天手动改过的范围，切 Tab 回来不丢）。
 */
function isStaleTodayValue(v: unknown): boolean {
  if (v === null || v === undefined || v === '') return false
  const first = Array.isArray(v) ? v[0] : v
  if (first === null || first === undefined || first === '') return false
  let ymd: string
  if (first instanceof Date) {
    if (isNaN(first.getTime())) return false
    ymd = `${first.getFullYear()}-${String(first.getMonth() + 1).padStart(2, '0')}-${String(first.getDate()).padStart(2, '0')}`
  } else {
    const m = String(first).match(/^(\d{4})[-/](\d{1,2})[-/](\d{1,2})/)
    if (!m) return false
    ymd = `${m[1]}-${m[2].padStart(2, '0')}-${m[3].padStart(2, '0')}`
  }
  const now = new Date()
  const today = `${now.getFullYear()}-${String(now.getMonth() + 1).padStart(2, '0')}-${String(now.getDate()).padStart(2, '0')}`
  return ymd !== today
}

/** 分组报表取数上限（分组小计需组内行连续且尽量取全，覆盖单日典型数据量） */
const GROUP_REPORT_PAGE_SIZE = 500

const SESSION_KEY_PREFIX = 'report_viewer_params_'

export function useReportViewer() {
  const authStore = useAuthStore()
  const route = useRoute()
  const router = useRouter()

  const loading = ref(false)
  const canManage = ref(false)
  const canExport = ref(false)
  const activeTab = ref('table')
  const report = ref<ReportDetailDto | null>(null)
  const result = ref<ReportExecuteResult>({ columns: [], rows: [] })
  const executionInfo = ref<{ durationMs: number; rowCount: number } | null>(null)
  const filterValues = ref<Record<string, any>>({})
  const currentPage = ref(1)
  const pageSize = ref(50)
  const currentSort = ref<{ field: string; direction: string }[]>([])
  const pivotRows = ref<Record<string, unknown>[]>([])
  const pivotLoading = ref(false)
  const totalLoadTime = ref(0)

  const reportCache = useReportCache<ReportCacheEntry>()

  // ===== 数据表过滤 =====
  const dataFilters = ref<DataFilter[]>([])
  const filterDialogVisible = ref(false)
  const filterActive = ref(false)

  /** 过滤后的行 */
  const filteredRows = computed(() => {
    if (dataFilters.value.length === 0) return result.value.rows
    return result.value.rows.filter(row => {
      return dataFilters.value.every(f => {
        if (!f.field) return true
        const rawValue = row[f.field]

        // 多选框模式
        if (f.isMulti && f.operator === 'in') {
          const selected = (f.value as string[]) || []
          if (selected.length === 0) return true
          return selected.includes(normalizeVal(rawValue))
        }

        // 比较符模式
        const op = f.operator
        const cellValue = normalizeVal(rawValue)
        const filterValue = normalizeVal(f.value)

        if (op === 'empty') return cellValue === ''
        if (op === 'notEmpty') return cellValue !== ''
        if (op === 'eq') return cellValue === filterValue
        if (op === 'neq') return cellValue !== filterValue
        if (op === 'contains') return cellValue.includes(filterValue)
        if (op === 'startsWith') return cellValue.startsWith(filterValue)
        if (op === 'endsWith') return cellValue.endsWith(filterValue)

        // 日期用字符串比较
        if (isDateLike(cellValue) || isDateLike(filterValue)) {
          if (op === 'gt') return cellValue > filterValue
          if (op === 'gte') return cellValue >= filterValue
          if (op === 'lt') return cellValue < filterValue
          if (op === 'lte') return cellValue <= filterValue
          if (op === 'between') {
            if (filterValue === '' || f.value2 === '' || f.value2 === undefined || f.value2 === null) return true
            return cellValue >= filterValue && cellValue <= normalizeVal(f.value2)
          }
          return true
        }

        // 数值比较
        const numVal = Number(rawValue)
        const numFilter = Number(f.value)
        if (isNaN(numVal) || isNaN(numFilter)) return false
        if (op === 'gt') return numVal > numFilter
        if (op === 'gte') return numVal >= numFilter
        if (op === 'lt') return numVal < numFilter
        if (op === 'lte') return numVal <= numFilter
        if (op === 'between') {
          if (f.value === '' || f.value === undefined || f.value === null ||
              f.value2 === '' || f.value2 === undefined || f.value2 === null) return true
          const min = Number(f.value)
          const max = Number(f.value2)
          if (isNaN(min) || isNaN(max)) return true
          return numVal >= min && numVal <= max
        }
        return true
      })
    })
  })

  // ===== 列设置：可见性 + 拖拽排序（拖拽由 ColumnSettingsDialog 子组件管理） =====
  const columnVisibility = reactive<Record<string, boolean>>({})
  const columnSettingsVisible = ref(false)

  /** 仅显示可见的列 */
  const visibleColumns = computed(() => result.value.columns.filter(c => columnVisibility[c.field] !== false))

  /** 从 result.columns 初始化 columnVisibility */
  function initColumnVisibility() {
    result.value.columns.forEach(col => {
      if (columnVisibility[col.field] === undefined) {
        columnVisibility[col.field] = true
      }
    })
  }

  /** 打开列设置对话框（子组件打开时自行初始化拖拽） */
  function showColumnSettings() {
    initColumnVisibility()
    columnSettingsVisible.value = true
  }

  /** 列可见性变化（ColumnSettingsDialog 回传） */
  function handleColumnVisibilityChange(field: string, value: boolean) {
    columnVisibility[field] = value
  }

  /** 拖拽排序完成（ColumnSettingsDialog 回传新字段顺序） */
  function handleColumnReorder(newOrder: string[]) {
    result.value.columns.sort((a, b) => {
      const ai = newOrder.indexOf(a.field)
      const bi = newOrder.indexOf(b.field)
      return (ai === -1 ? 999 : ai) - (bi === -1 ? 999 : bi)
    })
  }

  // 监听 result.columns 变化，为新列设置默认可见性
  watch(() => result.value.columns, () => {
    initColumnVisibility()
  }, { deep: true })

  // 存储过程报表不支持服务端分页，直接加载全量数据
  const isStoredProcedure = computed(() => report.value?.queryType === 'proc')

  // ===== 分组小计：报表字段勾选 isGroupable 后，数据表按组尾插入小计行 =====
  // 组键字段按字段配置顺序；小计行聚合组内 sum 类型字段（对应 ERP 报表"分组小计"）
  const groupFields = computed(() =>
    (report.value?.fields || []).filter(f => f.isGroupable).map(f => f.fieldName))
  const hasGrouping = computed(() => groupFields.value.length > 0)
  /** 小计行需聚合求和的字段（summaryType=sum 且显示） */
  const groupSumFields = computed(() =>
    (report.value?.fields || [])
      .filter(f => f.summaryType === 'sum' && f.isDisplay !== false)
      .map(f => f.fieldName))

  /** 按报表默认排序字段做客户端稳定比较（数字列按数值，其余按中文 locale 序） */
  function compareGroupRow(a: Record<string, unknown>, b: Record<string, unknown>, field: string, dir: 'asc' | 'desc'): number {
    const va = a[field]
    const vb = b[field]
    const na = Number(va)
    const nb = Number(vb)
    const bothNumeric =
      va !== null && va !== undefined && va !== '' && !isNaN(na) &&
      vb !== null && vb !== undefined && vb !== '' && !isNaN(nb)
    let c: number
    if (bothNumeric) {
      c = na < nb ? -1 : na > nb ? 1 : 0
    } else {
      c = String(va ?? '').localeCompare(String(vb ?? ''), 'zh-Hans-CN', { numeric: true })
    }
    return dir === 'desc' ? -c : c
  }

  /** 分组报表客户端兜底排序（方案 B 双保险）：
   *  后端分页 SQL 已修复为 ROW_NUMBER 带真实排序列（2026-08-28，见 ReportService.ExecuteRawSql），
   *  此处再按报表默认排序字段稳定排一次，防止后端未部署新版本/引擎行序差异时组被拆碎；
   *  数据量 ≤ GROUP_REPORT_PAGE_SIZE（500），排序开销可忽略。
   *  报表未配置排序时按组键字段排序，保证同组行连续。 */
  const sortedGroupBaseRows = computed(() => {
    if (!hasGrouping.value) return filteredRows.value
    const sorts = (report.value?.sorts || [])
      .filter(s => s.fieldName)
      .slice()
      .sort((x, y) => (x.sortOrder ?? 0) - (y.sortOrder ?? 0))
      .map(s => ({ field: s.fieldName, dir: (s.direction?.toLowerCase() === 'desc' ? 'desc' : 'asc') as 'asc' | 'desc' }))
    if (sorts.length === 0) {
      sorts.push(...groupFields.value.map(f => ({ field: f, dir: 'asc' as const })))
    }
    return [...filteredRows.value].sort((a, b) => {
      for (const s of sorts) {
        const c = compareGroupRow(a, b, s.field, s.dir)
        if (c !== 0) return c
      }
      return 0
    })
  })

  /** 分组小计行（含原始行 + 组尾小计行；null = 非分组报表） */
  const groupRows = computed<Record<string, unknown>[] | null>(() => {
    const keys = groupFields.value
    if (keys.length === 0) return null
    const rows = sortedGroupBaseRows.value
    if (rows.length === 0) return []
    const sumFields = groupSumFields.value
    const out: Record<string, unknown>[] = []
    let segStart = 0
    for (let i = 1; i <= rows.length; i++) {
      const prev = rows[i - 1]
      const cur = rows[i]
      // 组键组合变化（或到末尾）→ 上一个连续段结束，插小计行
      const changed = !cur || keys.some(k => String(cur[k] ?? '') !== String(prev[k] ?? ''))
      if (changed) {
        out.push(...rows.slice(segStart, i))
        const sub: Record<string, unknown> = { __isSubtotal: true }
        keys.forEach(k => { sub[k] = prev[k] })
        for (const s of sumFields) {
          let total = 0
          for (let j = segStart; j < i; j++) {
            const n = Number(rows[j][s])
            if (!isNaN(n)) total += n
          }
          sub[s] = total
        }
        out.push(sub)
        segStart = i
      }
    }
    return out
  })

  // ===== VTable 配置 =====

  /** VTable columns：将 result.columns 转为 VTable 列定义，同时处理可见性和排序 */
  const vTableColumns = computed(() => {
    return visibleColumns.value.map(col => {
      const colDef: Record<string, unknown> = {
        field: col.field,
        title: col.title || col.field,
        width: col.width || 120,
        // 分组报表禁用列头排序：客户端排序会打散组内行序，小计行错位
        sort: hasGrouping.value ? false : true,
      }
      // 日期字段显示为 yyyy-mm-dd：不依赖 col.type，只要值匹配日期模式就格式化
      colDef.fieldFormat = (record: any) => {
        const value = record?.[col.field]
        if (value === null || value === undefined || value === '') return ''
        // 分组小计行：组键列显示「（组值）」（对应 ERP 报表"（宴长民…）"样式）
        if (record?.__isSubtotal && groupFields.value.includes(col.field)) {
          const v = String(value ?? '')
          return v ? `（${v}）` : v
        }
        // 分组小计行：sum 列显示组小计值（如数量列），其余非组键列显示空
        if (record?.__isSubtotal && !groupSumFields.value.includes(col.field)) return ''
        // 对象类型 → JSON 序列化（避免 [object Object]）
        if (typeof value === 'object') {
          try { return JSON.stringify(value) } catch { return String(value) }
        }
        const s = String(value)
        const m = s.match(/^(\d{4})-(\d{2})-(\d{2})/)
        return m ? `${m[1]}-${m[2]}-${m[3]}` : s
      }
      // 分组小计行高亮（浅黄底+加粗）：按 record 标记判断，不受单元格值影响
      if (hasGrouping.value) {
        colDef.style = (arg: { row: number; col: number; table: any }) => {
          const rec = arg?.table?.getCellOriginRecord?.(arg.col, arg.row)
          if (rec?.__isSubtotal) return { bgColor: '#FFF7E0', fontWeight: 'bold' as const }
          return {}
        }
      }
      return colDef
    })
  })

  /** 当前排序状态（同步到 VTable）
   *  分组报表不启用表头排序：排序会打散组内行序，小计行错位 */
  const vTableSortState = computed(() => {
    if (hasGrouping.value) return undefined
    if (!currentSort.value.length) return undefined
    return {
      field: currentSort.value[0].field,
      order: currentSort.value[0].direction === 'ASC' ? 'asc' : ('desc' as 'asc' | 'desc')
    }
  })

  /** VTable options */
  const vTableHeight = computed(() => {
    const count = bodyRowCount.value
    return Math.min(600, Math.max(200, count * 36 + 40))
  })

  /** VTable records（作为独立 prop 传递，保证 records watch 正确触发）
   *  分组报表用小计行（含组尾小计），否则用过滤行 */
  const vTableRecords = computed(() => groupRows.value ?? filteredRows.value)

  /** VTable 表体行数（含小计行，用于自适应高度） */
  const bodyRowCount = computed(() => vTableRecords.value.length)

  /** 分组报表提示文案（组键标题动态拼接） */
  const groupHint = computed(() => {
    const titles = groupFields.value
      .map(k => (report.value?.fields || []).find(f => f.fieldName === k)?.fieldTitle)
      .filter(Boolean)
    return titles.length ? `按 ${titles.join(' + ')} 分组小计（已加载全量数据）` : ''
  })

  const vTableOptions = computed(() => {
    return {
      columns: vTableColumns.value,
      records: vTableRecords.value,
      width: '100%',
      defaultColWidth: 120,
      sortState: vTableSortState.value,
      columnResize: true,
      // 支持 Ctrl+C 复制选中单元格
      keyboardOptions: { copySelected: true },
    }
  })

  /** VTable 错误回调 */
  function handleVTableError(err: unknown) {
    console.error('[VTable Error]', err)
  }

  /** VTable 排序回调 */
  function handleVTableSortChange(state: { field: string; order: 'asc' | 'desc' | 'normal' }) {
    if (state && state.field && state.order && state.order !== 'normal') {
      currentSort.value = [{ field: state.field, direction: state.order === 'asc' ? 'ASC' : 'DESC' }]
    } else {
      currentSort.value = []
    }
    currentPage.value = 1
    handleExecute()
  }

  async function handlePageChange(page: number) {
    await fetchPage(page, pageSize.value)
  }

  async function handleSizeChange(size: number) {
    pageSize.value = size
    currentPage.value = 1
    await fetchPage(1, size)
  }

  /**
   * 收集查询参数（查询/分页/透视/导出统一入口）：
   * 过滤空值 + 对日期范围字段做精度归一化（见 extendRangeEndOfDay 注释）。
   */
  function buildParams(): Record<string, unknown> {
    const params: Record<string, unknown> = {}
    const dateFields = new Set(
      (report.value?.filters || [])
        .filter(f => f.controlType === 'date' || f.controlType === 'daterange')
        .map(f => f.fieldName)
    )
    Object.entries(filterValues.value).forEach(([k, v]) => {
      if (v === null || v === undefined || v === '') return
      params[k] = dateFields.has(k) ? extendRangeEndOfDay(v) : v
    })
    return params
  }

  async function fetchPage(page: number, size: number) {
    if (!report.value) return
    loading.value = true
    try {
      const params = buildParams()
      const req: any = {
        params,
        sort: currentSort.value.length ? currentSort.value : undefined
      }
      // 存储过程报表不发分页参数（后端不支持）；分组报表取全量上限（见 handleExecute 注释）
      if (!isStoredProcedure.value) {
        req.pagination = { page, pageSize: hasGrouping.value ? GROUP_REPORT_PAGE_SIZE : size }
      }
      const res = await reportApi.executeReport(report.value.id, req)
      result.value = res.data || { columns: [], rows: [] }
      executionInfo.value = res.data?.executionInfo || null
    } catch (e) {
      ElMessage.error('加载失败，请重试')
      console.warn('[ReportViewer] fetchPage 失败', e)
    } finally {
      loading.value = false
    }
  }

  // 业务员数据范围（业务员只能看自己选项，主管/非业务员看全部）
  const { salespersonList, currentSalesperson, isRestrictedSalesperson, filteredSalespersonList } = useSalespersonScope()
  const selectOptions = ref<Record<string, { value: string | null; label: string }[]>>({})

  /** 将当前报表状态保存到缓存 */
  function saveToCache(id: number) {
    reportCache.save(id, {
      report: report.value ? JSON.parse(JSON.stringify(report.value)) : null,
      result: JSON.parse(JSON.stringify(result.value)),
      filterValues: { ...filterValues.value },
      selectOptions: JSON.parse(JSON.stringify(selectOptions.value)),
      dataFilters: JSON.parse(JSON.stringify(dataFilters.value)),
      filterActive: filterActive.value,
      pivotRows: JSON.parse(JSON.stringify(pivotRows.value)),
      currentPage: currentPage.value,
      currentSort: [...currentSort.value],
      executionInfo: executionInfo.value ? { ...executionInfo.value } : null,
      totalLoadTime: totalLoadTime.value,
      activeTab: activeTab.value,
      canManage: canManage.value,
      canExport: canExport.value,
      salespersonList: JSON.parse(JSON.stringify(salespersonList.value)),
    })
  }

  /** 重置所有报表状态 */
  function resetReportState() {
    // 图表实例由 ChartPanel 子组件统一管理，随组件卸载自动销毁
    report.value = null
    result.value = { columns: [], rows: [] }
    filterValues.value = {}
    selectOptions.value = {}
    dataFilters.value = []
    filterActive.value = false
    pivotRows.value = []
    currentPage.value = 1
    currentSort.value = []
    executionInfo.value = null
    totalLoadTime.value = 0
  }

  async function loadReport(id: number) {
    // 切换前保存当前报表状态到缓存（此时 route.params.id 已是新 ID，需用 previousId）
    if (reportCache.previousId.value && reportCache.previousId.value !== id && report.value) {
      saveToCache(reportCache.previousId.value)
    }

    // 尝试从缓存恢复
    const cached = reportCache.get(id)
    if (cached) {
      // 图表由 ChartPanel 子组件监听 charts/rows 自动重绘，无需手动初始化
      report.value = cached.report
      result.value = cached.result
      filterValues.value = cached.filterValues
      selectOptions.value = cached.selectOptions
      dataFilters.value = cached.dataFilters
      filterActive.value = cached.filterActive
      pivotRows.value = cached.pivotRows
      currentPage.value = cached.currentPage
      currentSort.value = cached.currentSort
      executionInfo.value = cached.executionInfo
      totalLoadTime.value = cached.totalLoadTime
      activeTab.value = cached.activeTab
      canManage.value = cached.canManage
      canExport.value = cached.canExport
      salespersonList.value = cached.salespersonList
      reportCache.previousId.value = id
      // 图表由 ChartPanel 子组件监听 charts/rows 自动重绘
      return
    }

    // 无缓存 → 全新加载
    resetReportState()

    // 并行加载报表详情、业务员信息和权限检查
    const [detailRes, salespersonRes, managePermRes, exportPermRes] = await Promise.allSettled([
      reportApi.getReportDetail(id),
      reportApi.getCurrentSalesperson(),
      reportApi.checkPermission(id, 'manage'),
      reportApi.checkPermission(id, 'export')
    ])
    if (detailRes.status === 'fulfilled') {
      report.value = detailRes.value.data || null
      // 使用报表配置的默认标签页
      if (report.value?.defaultTab) {
        activeTab.value = report.value.defaultTab
      }
    }
    if (salespersonRes.status === 'fulfilled') {
      currentSalesperson.value = salespersonRes.value.data || null
    }
    if (managePermRes.status === 'fulfilled') {
      canManage.value = managePermRes.value.data?.hasPermission === true
    }
    if (exportPermRes.status === 'fulfilled') {
      canExport.value = exportPermRes.value.data?.hasPermission === true
    }

    // 加载业务员列表（从业务员映射表获取）
    const spListRes = await erpSettingsApi.getSalespersons()
    if (spListRes.data) salespersonList.value = spListRes.data

    // 加载 select 类型的动态选项（dataUrl）
    if (report.value?.filters) {
      const urlFilters = report.value.filters.filter(f => f.controlType === 'select' && f.dataUrl)
      await Promise.all(urlFilters.map(async (f) => {
        // 安全守卫：dataUrl 仅允许站内 /api/ 相对路径（服务端保存时亦校验），
        // 数据库历史数据可能含外部地址，前端二次拦截避免直连任意 URL
        if (!f.dataUrl || !f.dataUrl.startsWith('/api/')) return
        try {
          const res = await request.get(f.dataUrl)
          const data = res.data
          // 支持数组格式或 {data: [...]} 格式
          const list = Array.isArray(data) ? data : data.data || data
          selectOptions.value[f.fieldName] = list
        } catch (e) {
          console.warn(`加载下拉选项失败: ${f.fieldName}`, e)
          selectOptions.value[f.fieldName] = []
        }
      }))
    }

    // select 类型过滤器如果没有自己的选项，从 salespersonList 回退（如客户经理下拉）
    if (report.value?.filters && salespersonList.value.length > 0) {
      const spList = isRestrictedSalesperson.value
        ? salespersonList.value.filter(sp => sp.code === currentSalesperson.value?.salespersonCode)
        : salespersonList.value
      report.value.filters
        .filter(f => f.controlType === 'select' && (!selectOptions.value[f.fieldName] || selectOptions.value[f.fieldName].length === 0))
        .forEach(f => {
          const opts = spList.map(sp => ({ value: sp.code, label: sp.name }))
          selectOptions.value[f.fieldName] = isRestrictedSalesperson.value ? opts : [{ value: '', label: '全部' }, ...opts]
        })
    }

    // 初始化过滤默认值：缓存 > 系统默认值
    // B1 修复：先收集默认值再整体替换 filterValues 引用，
    //   否则原地改属性（引用不变）不触发 ReportFilterPanel 的 props watch，默认值不回显
    if (report.value?.filters) {
      const cached = sessionStorage.getItem(SESSION_KEY_PREFIX + id)
      // C3 修复：缓存损坏（被篡改/半写入）时 JSON.parse 抛异常会导致 loadReport 中断，回退空对象
      let cachedParams: Record<string, any> = {}
      if (cached) {
        try {
          cachedParams = JSON.parse(cached)
        } catch {
          cachedParams = {}
        }
      }
      const defaults: Record<string, any> = {}
      report.value.filters.forEach(f => {
        if ((f.controlType === 'salesperson' || f.controlType === 'select') && isRestrictedSalesperson.value) {
          // 业务员（非主管）强制使用自己的编码
          defaults[f.fieldName] = currentSalesperson.value?.salespersonCode
        } else if ((f.controlType === 'daterange' || f.controlType === 'date') && f.defaultValue === 'today') {
          // 动态默认值 today：跨天重锚定——缓存值不是今天则丢弃缓存重新取当日
          // （同日缓存保留，保住用户当天手动改过的范围，见 isStaleTodayValue 注释）
          const cachedVal = cachedParams[f.fieldName]
          defaults[f.fieldName] = cachedVal != null && cachedVal !== '' && isStaleTodayValue(cachedVal)
            ? todayRange()
            : (cachedVal ?? todayRange())
        } else {
          defaults[f.fieldName] = cachedParams[f.fieldName] ?? f.defaultValue ?? undefined
        }
      })
      filterValues.value = { ...filterValues.value, ...defaults }
    }
    handleExecute()
    reportCache.previousId.value = id
  }

  // 路由参数变化时重新加载报表（支持同一页面切换不同报表）
  watch(() => route.params.id, (newId) => {
    // 防回归：MainLayout keep-alive 会缓存 ReportViewer 组件实例，其 watch 监听全局
    // route.params.id；跳转到其它带 :id 参数的路由（如签呈详情）时会被误触发，
    // 曾导致用非报表 id 请求报表接口报错。仅当停留在报表查看路由才加载。
    if (route.name !== 'ReportViewer') return
    if (newId) {
      loadReport(Number(newId))
    }
  }, { immediate: true })

  // 图表渲染由 ChartPanel 子组件监听 charts/rows 自动触发，无需在此 watch

  // 切换到透视表标签时，加载全量数据
  watch(activeTab, async (tab) => {
    if (tab !== 'pivot' || !report.value) return
    // 存储过程报表：数据已在 result.rows 中，无需重新请求
    if (isStoredProcedure.value) {
      pivotRows.value = result.value.rows
      return
    }
    // SQL报表：如果数据量超过当前已加载的，请求全量
    if (result.value.pagination && result.value.pagination.total > pivotRows.value.length) {
      await fetchPivotAllData()
    }
  })

  async function fetchPivotAllData() {
    if (!report.value) return
    pivotLoading.value = true
    try {
      const params = buildParams()
      const res = await reportApi.executeReport(report.value.id, {
        params,
        sort: currentSort.value.length ? currentSort.value : undefined
      })
      pivotRows.value = res.data?.rows || []
    } catch (e) {
      ElMessage.error('透视表数据加载失败')
      console.warn('[ReportViewer] fetchPivotAllData 失败', e)
    } finally {
      pivotLoading.value = false
    }
  }

  async function handleExecute() {
    if (!report.value) return
    loading.value = true
    totalLoadTime.value = 0
    const startTime = Date.now()
    try {
      const params = buildParams()
      const req: any = {
        params,
        sort: currentSort.value.length ? currentSort.value : undefined
      }
      // SQL报表发送分页，存储过程报表不发
      // 分组报表用全量上限：小计行依赖组内行连续，分页截断会导致组尾小计缺失
      if (!isStoredProcedure.value) {
        req.pagination = { page: 1, pageSize: hasGrouping.value ? GROUP_REPORT_PAGE_SIZE : pageSize.value }
      }
      const res = await reportApi.executeReport(report.value.id, req)
      result.value = res.data || { columns: [], rows: [] }
      executionInfo.value = res.data?.executionInfo || null
      // 存储过程报表：透视表直接复用数据，无需清空
      if (!isStoredProcedure.value) {
        pivotRows.value = []
      }
      currentPage.value = 1
      // 缓存本次查询参数
      sessionStorage.setItem(SESSION_KEY_PREFIX + report.value.id, JSON.stringify(params))
      // 如果在透视表标签下，自动加载全量数据
      if (activeTab.value === 'pivot' && !isStoredProcedure.value && result.value.rows.length > 0) {
        await fetchPivotAllData()
      }
    } catch (e) {
      result.value = { columns: [], rows: [] }
      ElMessage.error('查询失败，请重试')
      console.warn('[ReportViewer] handleExecute 失败', e)
    } finally {
      loading.value = false
      // 等多帧渲染完成后计算总耗时
      requestAnimationFrame(() => {
        requestAnimationFrame(() => {
          totalLoadTime.value = Date.now() - startTime
        })
      })
    }
  }

  function handleReset() {
    filterValues.value = {}
    if (report.value) sessionStorage.removeItem(SESSION_KEY_PREFIX + report.value.id)
    currentPage.value = 1
    currentSort.value = []
    handleExecute()
  }

  function handleBack() {
    router.push({ name: 'ReportList' })
  }

  function handleEdit() {
    if (report.value) router.push({ name: 'ReportDesigner', params: { id: report.value.id } })
  }

  async function handleExport(format: string) {
    if (!report.value) return
    try {
      // 过滤空值参数 + 日期范围精度归一化，与查询时保持一致
      const params = buildParams()
      // 导出接口返回 Blob 响应，需 as any 适配（responseType: 'blob' 场景），暂不处理
      const blob: Blob = await reportApi.exportReport(report.value.id, format, params) as any
      // 创建下载链接
      const url = window.URL.createObjectURL(blob)
      const a = document.createElement('a')
      a.href = url
      a.download = `${report.value.name}.${format}`
      a.click()
      window.URL.revokeObjectURL(url)
      ElMessage.success('导出成功')
    } catch (e) {
      ElMessage.error('导出失败')
      console.warn('[ReportViewer] handleExport 失败', e)
    }
  }

  // ===== 数据表视图格式管理（类似透视表样式保存/分享） =====

  /** 当前数据表格式对应 viewParams JSON */
  function buildViewParams(): string {
    return JSON.stringify({
      columns: result.value.columns.map((col, i) => ({
        field: col.field,
        title: col.title,
        width: col.width || 120,
        align: col.align || 'left',
        order: i,
        visible: columnVisibility[col.field] !== false
      }))
    })
  }

  /** 当前激活的视图名称 */
  const activeViewName = computed(() => {
    if (!report.value?.id) return ''
    const lastView = tableViews.value.find(v => v.isLast)
    return lastView ? lastView.viewName : ''
  })

  /** 格式工具栏命令处理 */
  function handleTableViewCommand(cmd: string) {
    switch (cmd) {
      case 'save': showSaveTableView(); break
      case 'load': showLoadTableView(); break
      case 'share': showTableViewShare(selectedViewId.value); break
    }
  }

  const tableViews = ref<ReportTableViewDto[]>([])
  const tableViewDialogVisible = ref(false)
  const tableViewLoadVisible = ref(false)
  const tableViewShareVisible = ref(false)
  const tableViewSaveLoading = ref(false)
  const editingView = ref<SaveTableViewRequest>({ reportId: 0, viewName: '', viewParams: '{}', isDefault: false, isLast: false })
  const selectedViewId = ref<number>(0)
  const currentShares = ref<TableViewShareDto[]>([])
  const shareTargetType = ref('user')
  const shareTargetId = ref<number>(0)
  const shareLoading = ref(false)

  /** 加载数据表视图列表 */
  async function loadTableViews() {
    if (!report.value?.id) return
    try {
      const res = await reportApi.getTableViews(report.value.id)
      tableViews.value = res.data || []
      // 自动应用 isLast 的视图
      const lastView = tableViews.value.find(v => v.isLast)
      if (lastView) {
        applyViewParams(lastView.viewParams)
      }
    } catch (e) {
      console.warn('[ReportViewer] 加载数据表视图失败', e)
    }
  }

  /** 应用视图参数到当前列显示 */
  function applyViewParams(viewParams: string) {
    if (!viewParams || viewParams === '{}') return
    try {
      const config = JSON.parse(viewParams)
      if (config.columns && Array.isArray(config.columns)) {
        // 应用可见性，然后宽度、对齐
        config.columns.forEach((saved: any) => {
          const found = result.value.columns.find((c: any) => c.field === saved.field)
          if (found) {
            found.width = saved.width
            found.align = saved.align
            // 应用可见性
            columnVisibility[saved.field] = saved.visible !== false
          }
        })
        // 按保存的顺序排列
        const orderedFields = config.columns.map((c: any) => c.field)
        result.value.columns.sort((a: any, b: any) => {
          const ai = orderedFields.indexOf(a.field)
          const bi = orderedFields.indexOf(b.field)
          return (ai === -1 ? 999 : ai) - (bi === -1 ? 999 : bi)
        })
      }
    } catch (e) {
      console.warn('[ReportViewer] 应用视图参数解析错误', e)
    }
  }

  /** 打开保存格式对话框 */
  function showSaveTableView() {
    if (!report.value) return
    editingView.value = {
      reportId: report.value.id,
      viewName: '',
      viewParams: buildViewParams(),
      isDefault: false,
      isLast: false
    }
    tableViewDialogVisible.value = true
  }

  /** 保存数据表视图 */
  async function handleSaveTableView() {
    if (!editingView.value.viewName.trim()) {
      ElMessage.warning('请输入视图名称')
      return
    }
    tableViewSaveLoading.value = true
    try {
      editingView.value.viewParams = buildViewParams()
      editingView.value.creatorName = authStore.employeeName || authStore.username
      await reportApi.saveTableView(editingView.value)
      ElMessage.success('格式保存成功')
      tableViewDialogVisible.value = false
      await loadTableViews()
      // 保存后自动选中刚保存的视图，使"共享格式"按钮可用
      const saved = tableViews.value.find(v => v.viewName === editingView.value.viewName && v.isLast)
      if (saved) selectedViewId.value = saved.id
    } catch (e) {
      ElMessage.error('保存失败')
      console.warn('[ReportViewer] handleSaveTableView 失败', e)
    } finally {
      tableViewSaveLoading.value = false
    }
  }

  /** 打开加载格式对话框 */
  async function showLoadTableView() {
    if (!report.value) return
    await loadTableViews()
    selectedViewId.value = 0
    tableViewLoadVisible.value = true
  }

  /** 选择并应用一个视图 */
  async function applySelectedView() {
    if (!selectedViewId.value) {
      ElMessage.warning('请选择一个格式')
      return
    }
    const view = tableViews.value.find(v => v.id === selectedViewId.value)
    if (!view) return
    applyViewParams(view.viewParams)
    // 标记为 isLast
    try {
      await reportApi.saveTableView({
        id: view.id,
        reportId: view.reportId,
        viewName: view.viewName,
        viewParams: view.viewParams,
        isDefault: false,
        isLast: true
      })
    } catch (e) {
      console.warn('[ReportViewer] 标记 isLast 失败', e)
    }
    tableViewLoadVisible.value = false
    ElMessage.success(`已应用格式: ${view.viewName}`)
  }

  /** 删除视图 */
  async function handleDeleteTableView(id: number) {
    try {
      if (!report.value) return
      await reportApi.deleteTableView(report.value.id, id)
      ElMessage.success('已删除')
      await loadTableViews()
    } catch (e) {
      ElMessage.error('删除失败')
      console.warn('[ReportViewer] handleDeleteTableView 失败', e)
    }
  }

  /** 打开共享管理对话框 */
  async function showTableViewShare(viewId: number) {
    selectedViewId.value = viewId
    await loadTableViewShares(viewId)
    tableViewShareVisible.value = true
  }

  /** 加载共享目标列表 */
  async function loadTableViewShares(viewId: number) {
    try {
      const res = await reportApi.getTableViewShares(viewId)
      currentShares.value = res.data || []
    } catch (e) {
      currentShares.value = []
      console.warn('[ReportViewer] loadTableViewShares 失败', e)
    }
  }

  /** 添加共享目标 */
  async function handleAddShare() {
    if (!shareTargetId.value) {
      ElMessage.warning('请选择共享目标')
      return
    }
    shareLoading.value = true
    try {
      await reportApi.addTableViewShare(selectedViewId.value, {
        targetType: shareTargetType.value,
        targetId: shareTargetId.value
      })
      ElMessage.success('已共享')
      shareTargetId.value = 0
      await loadTableViewShares(selectedViewId.value)
    } catch (e) {
      ElMessage.error('共享失败')
      console.warn('[ReportViewer] handleAddShare 失败', e)
    } finally {
      shareLoading.value = false
    }
  }

  /** 移除共享目标 */
  async function handleRemoveShare(shareId: number) {
    try {
      await reportApi.removeTableViewShare(selectedViewId.value, shareId)
      ElMessage.success('已取消共享')
      await loadTableViewShares(selectedViewId.value)
    } catch (e) {
      ElMessage.error('取消共享失败')
      console.warn('[ReportViewer] handleRemoveShare 失败', e)
    }
  }

  // ===== 数据表过滤（对话框已抽取为 DataFilterDialog 子组件） =====

  /** 应用过滤条件（DataFilterDialog 回传） */
  function handleFilterApplied(filters: DataFilter[]) {
    dataFilters.value = filters
    filterActive.value = filters.length > 0
    filterDialogVisible.value = false
    currentPage.value = 1
    if (filters.length > 0) {
      ElMessage.success(`已应用 ${filters.length} 个过滤条件`)
    }
  }

  /** 重置全部过滤条件（DataFilterDialog 回传） */
  function handleFilterReset() {
    dataFilters.value = []
    filterActive.value = false
    filterDialogVisible.value = false
    currentPage.value = 1
  }

  return {
    // 状态
    loading, canManage, canExport, activeTab, report, result, executionInfo,
    filterValues, currentPage, pageSize, currentSort,
    pivotRows, pivotLoading, totalLoadTime,
    dataFilters, filterDialogVisible, filterActive,
    columnVisibility, columnSettingsVisible,
    selectOptions, salespersonList, currentSalesperson, isRestrictedSalesperson, filteredSalespersonList,
    tableViews, tableViewDialogVisible, tableViewLoadVisible, tableViewShareVisible,
    tableViewSaveLoading, editingView, selectedViewId, currentShares,
    shareTargetType, shareTargetId, shareLoading,
    // computed
    filteredRows, visibleColumns, isStoredProcedure,
    hasGrouping, groupHint,
    vTableColumns, vTableSortState, vTableHeight, vTableRecords, vTableOptions,
    activeViewName,
    // 函数
    initColumnVisibility, showColumnSettings, handleColumnVisibilityChange, handleColumnReorder,
    handleVTableError, handleVTableSortChange, handlePageChange, handleSizeChange, fetchPage,
    saveToCache, resetReportState, loadReport, fetchPivotAllData, handleExecute,
    handleReset, handleBack, handleEdit, handleExport,
    buildViewParams, handleTableViewCommand, loadTableViews, applyViewParams,
    showSaveTableView, handleSaveTableView, showLoadTableView, applySelectedView,
    handleDeleteTableView, showTableViewShare, loadTableViewShares, handleAddShare, handleRemoveShare,
    handleFilterApplied, handleFilterReset,
  }
}
