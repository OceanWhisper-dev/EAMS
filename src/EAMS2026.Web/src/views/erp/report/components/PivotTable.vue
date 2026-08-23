<!--
  PivotTable 组件（918 行）
  防回归说明（P2 决策，勿再以"行数大"为由提出拆分）：
  - 单一职责：仅做"透视表"一件事（渲染 + 字段配置 + 格式管理）
  - 内部状态强耦合：pivotConfig / filterConfig / fieldDistinctValues 贯穿配置对话框、工具栏、渲染区，
    且存在"强制重建"（showPivot 切换）等跨区块耦合逻辑；拆分需大量 props/emit 传递同一份状态，净收益为负
  - 曾评估唯一可拆边界"字段配置对话框"（configDialog），但与 pivotConfig 直接绑定，拆分收益极小、风险不小
  若未来确有拆分必要，请先完成职责边界论证，而非仅凭行数指标。
-->
<template>
  <div class="pivot-table-wrapper">
    <div class="pivot-toolbar">
      <div class="pivot-format-select">
        <label>格式名：</label>
        <el-select v-model="currentFormatId" size="small" @change="onFormatChange" style="width:180px">
          <el-option
            v-for="pv in pivotViews"
            :key="pv.id"
            :label="pv.isShared && pv.creatorName ? `${pv.creatorName} - ${pv.pivotName}` : pv.pivotName"
            :value="pv.id"
          />
        </el-select>
        <el-button v-if="isOwnFormat" size="small" text @click="renameFormat">✎</el-button>
        <el-button size="small" @click="saveAs">另存</el-button>
        <el-button size="small" @click="deleteFormat" :disabled="!currentFormatId || !isOwnFormat">删除</el-button>
        <el-button size="small" @click="showShareDialog" :disabled="!currentFormatId || !isOwnFormat" type="warning">分享</el-button>
        <el-tag v-if="currentFormatId && !isOwnFormat" type="info" size="small" effect="plain" style="margin-left:8px;">只读 - 可另存为副本</el-tag>
        <el-button size="small" @click="showConfigDialog" type="primary">字段配置</el-button>
        <el-button size="small" @click="handleExport" type="success" v-if="canExport">导出</el-button>
      </div>
      <div class="pivot-info">
        共 {{ totalRecords }} 条记录
        <el-tag v-if="filterCount > 0" size="small" type="warning" style="margin-left:8px;">
          {{ filterCount }} 个过滤条件
        </el-tag>
      </div>
    </div>

    <PivotTable
      v-if="showPivot && hasValidConfig"
      :options="pivotOptions"
      style="width:100%;height:600px;"
    />
    <el-empty v-else-if="!hasValidConfig" description="请点击「字段配置」设置透视表的行、列和值字段" />

    <!-- 字段配置对话框 -->
    <el-dialog v-model="configDialogVisible" title="透视表字段配置" width="600px">
      <el-form label-width="100px">
        <el-form-item label="行字段">
          <el-select v-model="pivotConfig.rows" multiple size="small" placeholder="选择行字段" style="width:100%">
            <el-option v-for="col in props.columns" :key="col.field" :label="col.title || col.field" :value="col.field" />
          </el-select>
        </el-form-item>
        <el-form-item label="列字段">
          <el-select v-model="pivotConfig.columns" multiple size="small" placeholder="选择列字段" style="width:100%">
            <el-option v-for="col in props.columns" :key="col.field" :label="col.title || col.field" :value="col.field" />
          </el-select>
        </el-form-item>
        <el-form-item label="值字段">
          <div style="width:100%;">
            <div v-for="(indicator, idx) in pivotConfig.indicators" :key="idx" class="indicator-row">
              <el-select v-model="indicator.field" size="small" placeholder="选择字段" style="flex:1;">
                <el-option v-for="col in props.columns" :key="col.field" :label="col.title || col.field" :value="col.field" />
              </el-select>
              <el-select v-model="indicator.aggFunc" size="small" style="width:120px;">
                <el-option label="求和" value="SUM" />
                <el-option label="计数" value="COUNT" />
                <el-option label="平均值" value="AVG" />
                <el-option label="最大值" value="MAX" />
                <el-option label="最小值" value="MIN" />
              </el-select>
              <el-button size="small" type="danger" text @click="removeIndicator(idx)" v-if="pivotConfig.indicators.length > 1">×</el-button>
            </div>
            <el-button size="small" @click="addIndicator" style="margin-top:4px;">+ 添加值字段</el-button>
          </div>
        </el-form-item>
        <el-form-item label="过滤条件">
          <div style="width:100%;">
            <div style="margin-bottom:8px;font-size:12px;color:#909399;">
              去重值 &lt; {{ filterConfig.threshold.value }} 个的字段自动变为多选框
              <el-button size="small" link @click="changeFilterThreshold">[修改阈值]</el-button>
            </div>
            <div v-for="(f, idx) in pivotConfig.filters" :key="'f'+idx" class="filter-row">
              <el-select v-model="f.field" size="small" placeholder="选择字段" style="width:130px;" @change="onFilterFieldChange(idx)">
                <el-option v-for="col in props.columns" :key="col.field" :label="col.title || col.field" :value="col.field" />
              </el-select>
              <template v-if="f.isMulti">
                <div style="display:flex;align-items:center;gap:4px;flex:1;">
                  <el-select
                    v-model="f.value"
                    multiple collapse-tags collapse-tags-tooltip
                    size="small" placeholder="全部" style="flex:1;"
                    :max-collapse-tags="3"
                  >
                    <el-option
                      v-for="opt in f.options || []"
                      :key="opt.value"
                      :label="opt.label"
                      :value="opt.value"
                    />
                  </el-select>
                  <el-button size="small" link @click="toggleAllFilter(idx)">
                    {{ isAllSelected(f) ? '全消' : '全选' }}
                  </el-button>
                </div>
              </template>
              <template v-else>
                <el-select v-model="f.operator" size="small" style="width:110px;margin-right:6px;">
                  <el-option v-for="(label, op) in FILTER_OPERATOR_LABELS" :key="op" :label="label" :value="op" />
                </el-select>
                <el-input
                  v-if="!['empty','notEmpty','between'].includes(f.operator)"
                  v-model="f.value" size="small" placeholder="值" style="width:120px;"
                />
                <template v-if="f.operator === 'between'">
                  <el-input v-model="f.value" size="small" placeholder="最小值" style="width:110px;" />
                  <span style="margin:0 4px;color:#909399;">~</span>
                  <el-input v-model="f.value2" size="small" placeholder="最大值" style="width:110px;" />
                </template>
              </template>
              <el-button size="small" type="danger" text @click="removeFilter(idx)">×</el-button>
            </div>
            <el-button size="small" @click="addFilter" style="margin-top:4px;">+ 添加过滤条件</el-button>
          </div>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="configDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="applyConfig">应用</el-button>
      </template>
    </el-dialog>

    <!-- 保存格式对话框 -->
    <el-dialog v-model="saveDialogVisible" title="保存格式" width="400px">
      <el-form @submit.prevent="confirmSave">
        <el-form-item label="格式名">
          <el-input v-model="saveName" placeholder="请输入格式名" @keyup.enter="confirmSave" />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" native-type="submit" @click="confirmSave">确定</el-button>
          <el-button @click="saveDialogVisible = false">取消</el-button>
        </el-form-item>
      </el-form>
    </el-dialog>

    <!-- 共享格式对话框 -->
    <el-dialog v-model="shareDialogVisible" title="共享格式" width="500px">
      <div v-if="shareLoading" style="text-align:center;padding:20px;color:#909399;">加载中...</div>
      <template v-else>
        <div style="margin-bottom:12px;font-size:13px;color:#606266;">
          当前格式：<strong>{{ currentPivotName }}</strong>
        </div>
        <el-divider style="margin:8px 0;" />
        <div style="margin-bottom:8px;font-weight:bold;font-size:13px;">已分享给：</div>
        <div v-if="shareList.length === 0" style="color:#909399;font-size:13px;padding:8px 0;">暂无共享目标</div>
        <el-table v-else :data="shareList" size="small" max-height="200">
          <el-table-column label="类型" width="80">
            <template #default="{ row }">
              <el-tag :type="row.targetType === 'role' ? 'primary' : 'success'" size="small">
                {{ row.targetType === 'role' ? '角色' : '用户' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="名称" prop="targetName" />
          <el-table-column label="操作" width="80">
            <template #default="{ row }">
              <el-button size="small" type="danger" link @click="removeShare(row.id)">取消</el-button>
            </template>
          </el-table-column>
        </el-table>
        <el-divider style="margin:12px 0;" />
        <div style="margin-bottom:8px;font-weight:bold;font-size:13px;">添加共享：</div>
        <el-form @submit.prevent="addShare" :inline="true">
          <el-form-item label="类型" style="margin-bottom:0;">
            <el-select v-model="newShareTargetType" size="small" style="width:90px;">
              <el-option label="用户" value="user" />
              <el-option label="角色" value="role" />
            </el-select>
          </el-form-item>
          <el-form-item label="目标" style="margin-bottom:0;">
            <el-select v-model="newShareTargetId" size="small" filterable style="width:160px;" placeholder="请选择">
              <el-option
                v-for="opt in filteredShareTargets"
                :key="opt.id + ':' + opt.type"
                :label="opt.name"
                :value="opt.id"
              >
                <span>{{ opt.name }}</span>
                <span style="float:right;color:#909399;font-size:12px;">{{ opt.type === 'role' ? '角色' : '用户' }}</span>
              </el-option>
            </el-select>
          </el-form-item>
          <el-form-item style="margin-bottom:0;">
            <el-button size="small" type="primary" @click="addShare">添加</el-button>
          </el-form-item>
        </el-form>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch, computed, reactive, nextTick } from 'vue'
import { PivotTable } from '@visactor/vue-vtable'
import { reportApi, type ReportPivotDto, type ReportColumnDto, type PivotViewShareDto } from '@/api/report'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { useReportFilterConfig } from '@/composables/useReportFilterConfig'

const filterConfig = useReportFilterConfig()

interface IndicatorConfig {
  field: string
  title?: string
  aggFunc: 'SUM' | 'COUNT' | 'AVG' | 'MAX' | 'MIN'
}

interface PivotFilter {
  field: string
  operator: 'eq' | 'neq' | 'contains' | 'startsWith' | 'endsWith' | 'gt' | 'gte' | 'lt' | 'lte' | 'between' | 'empty' | 'notEmpty' | 'in'
  value: any
  value2?: any
  /** 该字段去重后的可选值列表（<50 条时多选框使用） */
  options?: { label: string; value: string }[]
  /** true=多选框选择, false=比较符+输入值 */
  isMulti?: boolean
}

interface PivotConfig {
  rows: string[]
  columns: string[]
  indicators: IndicatorConfig[]
  filters: PivotFilter[]
}

/** 过滤操作符中文名 */
const FILTER_OPERATOR_LABELS: Record<string, string> = {
  eq: '等于',
  neq: '不等于',
  contains: '包含',
  startsWith: '开头是',
  endsWith: '结尾是',
  gt: '大于',
  gte: '大于等于',
  lt: '小于',
  lte: '小于等于',
  between: '介于',
  empty: '为空',
  notEmpty: '不为空'
}

const props = defineProps<{
  reportId: number
  columns: ReportColumnDto[]
  rows: Record<string, unknown>[]
}>()

const emit = defineEmits<{
  save: [params: Record<string, unknown>]
}>()

const authStore = useAuthStore()

const pivotViews = ref<ReportPivotDto[]>([])
const currentFormatId = ref<number | undefined>()
const totalRecords = ref(0)
const saveDialogVisible = ref(false)
const saveName = ref('')
const canExport = ref(false)
const configApplied = ref(false)

/** 当前透视表配置 */
const pivotConfig = reactive<PivotConfig>({
  rows: [],
  columns: [],
  indicators: [{ field: '', aggFunc: 'SUM' }],
  filters: []
})

/** 原始 pivotParams 字符串（用于保存/加载） */
const savedPivotParams = ref('{}')

const configDialogVisible = ref(false)

/** 控制透视表组件显示（用于强制销毁重建） */
const showPivot = ref(true)

/** 是否有有效配置 */
const hasValidConfig = computed(() => {
  return (pivotConfig.rows.length > 0 || pivotConfig.columns.length > 0) &&
    pivotConfig.indicators.length > 0 &&
    pivotConfig.indicators.some(i => i.field)
})

/** 过滤条件数量 */
const filterCount = computed(() =>
  pivotConfig.filters.filter(f => f.field).length
)

/** 计算各字段的去重值及数量 */
const fieldDistinctValues = computed(() => {
  const map: Record<string, { count: number; values: { label: string; value: string }[] }> = {}
  if (!props.columns || !props.rows.length) return map
  for (const col of props.columns) {
    const set = new Set<string>()
    for (const row of props.rows) {
      const v = row[col.field]
      if (v !== null && v !== undefined && v !== '') {
        set.add(normalizeValue(v))
      }
    }
    const sorted = Array.from(set).sort().slice(0, 300)
    map[col.field] = {
      count: set.size,
      values: sorted.map(v => ({ label: v, value: v }))
    }
  }
  return map
})

/** 标准化值用于比较：提取日期部分（前10字符），null/undefined 转为空字符串 */
function normalizeValue(v: unknown): string {
  if (v === null || v === undefined) return ''
  const s = String(v)
  // 日期时间格式 "2026-01-15T00:00:00" → 取前10字符 "2026-01-15"
  if (/^\d{4}-\d{2}-\d{2}/.test(s)) return s.slice(0, 10)
  return s
}

/** 判断字符串是否看起来像日期（含 - 或 / 分隔的数字） */
function isDateLike(s: string): boolean {
  return /^\d+[-/]\d+/.test(s)
}

/** 应用过滤条件，返回过滤后的 records */
const filteredRecords = computed(() => {
  if (filterCount.value === 0) return props.rows
  return props.rows.filter(row => {
    return pivotConfig.filters.every(f => {
      if (!f.field) return true
      const rawValue = row[f.field]
      const cellValue = normalizeValue(rawValue)
      const op = f.operator

      // 多选框模式
      if (f.isMulti && op === 'in') {
        const selected = (f.value as string[]) || []
        if (selected.length === 0) return true
        return selected.includes(cellValue)
      }

      const filterValue = normalizeValue(f.value)

      if (op === 'empty') return cellValue === ''
      if (op === 'notEmpty') return cellValue !== ''
      if (op === 'eq') return cellValue === filterValue
      if (op === 'neq') return cellValue !== filterValue
      if (op === 'contains') return cellValue.includes(filterValue)
      if (op === 'startsWith') return cellValue.startsWith(filterValue)
      if (op === 'endsWith') return cellValue.endsWith(filterValue)

      // 日期字段用字符串比较（"2026-07-15" > "2026-07" 正确），否则用数值比较
      if (isDateLike(cellValue) || isDateLike(filterValue)) {
        if (op === 'gt') return cellValue > filterValue
        if (op === 'gte') return cellValue >= filterValue
        if (op === 'lt') return cellValue < filterValue
        if (op === 'lte') return cellValue <= filterValue
        if (op === 'between') {
          if (filterValue === '' || f.value2 === '' || f.value2 === undefined || f.value2 === null) return true
          const max = normalizeValue(f.value2)
          return cellValue >= filterValue && cellValue <= max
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

/** 转换为 VTable PivotTable options */
const pivotOptions = computed(() => {
  if (!hasValidConfig.value) return {}

  const validIndicators = pivotConfig.indicators.filter(i => i.field)
  const rows = pivotConfig.rows
  const columns = pivotConfig.columns

  return {
    rows,
    columns,
    indicators: validIndicators.map(ind => ({
      indicatorKey: ind.field,
      title: ind.title || ind.field,
      width: 'auto',
      format: (value: any) => {
        if (value === null || value === undefined) return ''
        if (typeof value === 'number') {
          // 金额显示两位小数
          return value.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })
        }
        return String(value)
      }
    })),
    records: filteredRecords.value,
    dataConfig: {
      aggregateRules: validIndicators.map(ind => ({
        field: ind.field,
        // @visactor/vue-vtable 的聚合函数类型定义不完整，此处 as any 为第三方库适配，暂不处理
        aggFunc: ind.aggFunc as any
      })),
      totals: {
        row: {
          showGrandTotals: true,
          showSubTotals: false
        }
      }
    },
    corner: {
      titleOnDimension: 'row'
    },
    width: '100%',
    height: 600,
    dragHeader: true,
    columnResize: true,
  }
})

onMounted(async () => {
  // 检查导出权限
  try {
    const permRes = await reportApi.checkPermission(props.reportId, 'export')
    canExport.value = permRes.data?.hasPermission === true
  } catch (e) {
    canExport.value = false
    console.warn('[PivotTable] 检查导出权限失败', e)
  }
  await loadPivotViews()
})

watch(() => props.rows, () => {
  totalRecords.value = props.rows.length
}, { deep: false })

async function loadPivotViews() {
  try {
    const res = await reportApi.getPivotViews(props.reportId)
    pivotViews.value = res.data || []
    // 找到 isLast 的配置，没有则取第一个
    const last = pivotViews.value.find(p => p.isLast) || pivotViews.value[0]
    if (last) {
      currentFormatId.value = last.id
      savedPivotParams.value = last.pivotParams
      applySavedParams(last.pivotParams)
    }
    // 强制重新挂载透视表（@visactor/vue-vtable 首次创建可能不渲染）
    showPivot.value = false
    await nextTick()
    showPivot.value = true
  } catch (e) {
    console.warn('[PivotTable] 加载透视表视图失败', e)
  }
}

/** 从保存的 pivotParams JSON 恢复配置 */
function applySavedParams(params: string) {
  if (!params || params === '{}') return
  try {
    const config = JSON.parse(params)
    if (config.rows) pivotConfig.rows = config.rows
    // Pivot-FMT 修复：兼容旧版 @visactor 原生格式（cols/rows/vals，如"月销售量"历史配置）——
    // 旧格式用 cols 存列字段、vals 存值字段，新格式用 columns/indicators；缺 columns/indicators 时
    // 若只读取新字段会导致 hasValidConfig 恒为 false、透视表不渲染（表现为"点击没响应"）。
    if (config.columns) {
      pivotConfig.columns = config.columns
    } else if (config.cols && Array.isArray(config.cols)) {
      pivotConfig.columns = config.cols
    }
    if (config.indicators && config.indicators.length > 0) {
      pivotConfig.indicators.length = 0
      config.indicators.forEach((ind: IndicatorConfig) => {
        pivotConfig.indicators.push(ind)
      })
    } else if (config.vals && Array.isArray(config.vals) && config.vals.length > 0) {
      // 旧格式 vals → indicators（默认 SUM）
      pivotConfig.indicators.length = 0
      config.vals.forEach((v: unknown) => {
        pivotConfig.indicators.push({ field: String(v), aggFunc: 'SUM' })
      })
    }
    if (config.filters && config.filters.length > 0) {
      pivotConfig.filters.length = 0
      config.filters.forEach((f: PivotFilter) => {
        // 恢复时重新计算 isMulti 和 options（数据可能已变化）
        const dv = fieldDistinctValues.value[f.field]
        const isMulti = dv && dv.count < filterConfig.threshold.value
        pivotConfig.filters.push({
          ...f,
          value: (isMulti && !Array.isArray(f.value)) ? [] : f.value,
          operator: isMulti ? 'in' : f.operator,
          isMulti,
          options: dv?.values || []
        })
      })
    } else {
      pivotConfig.filters.length = 0
    }
    configApplied.value = true
  } catch (e) {
    console.warn('[PivotTable] 透视表参数解析失败', e)
  }
}

/** 构建保存用的 params JSON */
function buildPivotParams(): string {
  return JSON.stringify({
    rows: pivotConfig.rows,
    columns: pivotConfig.columns,
    indicators: pivotConfig.indicators,
    filters: pivotConfig.filters.map(f => ({
      field: f.field,
      operator: f.operator,
      value: f.value,
      value2: f.value2,
      options: f.options,
      isMulti: f.isMulti
    }))
  })
}

/** 打开字段配置对话框 */
function showConfigDialog() {
  configDialogVisible.value = true
}

/** 应用配置 */
async function applyConfig() {
  configDialogVisible.value = false
  configApplied.value = true
  const params = buildPivotParams()
  savedPivotParams.value = params

  // 强制透视表组件销毁重建（VTable 深层 options 变更不会自动刷新）
  showPivot.value = false
  await nextTick()
  showPivot.value = true

  // 已有且自有格式 → 自动保存
  if (currentFormatId.value && isOwnFormat.value) {
    try {
      await reportApi.savePivotView({
        id: currentFormatId.value,
        reportId: props.reportId,
        pivotName: currentPivotName.value,
        pivotParams: params,
        isDefault: false,
        isLast: true
      })
      ElMessage.success(`已保存到格式「${currentPivotName.value}」`)
    } catch {
      ElMessage.warning('自动保存失败，配置已应用但未保存')
    }
  } else {
    ElMessage.success('透视表配置已应用，请使用「另存」保存格式')
  }
}

/** 添加值字段 */
function addIndicator() {
  pivotConfig.indicators.push({ field: '', aggFunc: 'SUM' })
}

/** 移除值字段 */
function removeIndicator(idx: number) {
  pivotConfig.indicators.splice(idx, 1)
}

/** 添加过滤条件 */
function addFilter() {
  // 默认选中第一个有数据的列
  const firstField = props.columns.find(c => {
    const dv = fieldDistinctValues.value[c.field]
    return dv && dv.count > 0
  })
  if (firstField) {
    const dv = fieldDistinctValues.value[firstField.field]
    const isMulti = dv && dv.count < filterConfig.threshold.value
    pivotConfig.filters.push({
      field: firstField.field,
      operator: isMulti ? 'in' : 'eq',
      value: isMulti ? [] : '',
      value2: '',
      options: dv?.values || [],
      isMulti
    })
  } else {
    pivotConfig.filters.push({ field: '', operator: 'eq', value: '', value2: '', options: [], isMulti: false })
  }
}

/** 过滤条件字段变更时，重新设置操作符和选项 */
function onFilterFieldChange(idx: number) {
  const f = pivotConfig.filters[idx]
  if (!f || !f.field) return
  const dv = fieldDistinctValues.value[f.field]
  const isMulti = dv && dv.count < filterConfig.threshold.value
  f.isMulti = isMulti
  f.operator = isMulti ? 'in' : 'eq'
  f.value = isMulti ? [] : ''
  f.value2 = ''
  f.options = dv?.values || []
}

/** 移除过滤条件 */
function removeFilter(idx: number) {
  pivotConfig.filters.splice(idx, 1)
}

/** 判断该过滤是否已全选 */
function isAllSelected(f: PivotFilter): boolean {
  if (!f.options || f.options.length === 0) return false
  const selected = (f.value as string[]) || []
  return selected.length === f.options.length
}

/** 全选/全消 */
function toggleAllFilter(idx: number) {
  const f = pivotConfig.filters[idx]
  if (!f || !f.options) return
  const allVals = f.options.map(o => o.value)
  const selected = (f.value as string[]) || []
  if (selected.length === f.options.length) {
    f.value = []
  } else {
    f.value = [...allVals]
  }
}

/** 修改过滤阈值 */
async function changeFilterThreshold() {
  try {
    const { value } = await ElMessageBox.prompt(
      '字段去重值少于多少个时自动使用多选框？',
      '修改过滤阈值',
      {
        inputValue: String(filterConfig.threshold.value),
        inputValidator: (v: string) => {
          const n = Number(v)
          return !isNaN(n) && n > 0 && Number.isInteger(n) || '请输入正整数'
        },
        inputErrorMessage: '请输入正整数'
      }
    )
    filterConfig.setThreshold(Number(value))
    ElMessage.success(`过滤阈值已更新为 ${filterConfig.threshold.value}`)
  } catch {
    // 用户取消
  }
}

async function onFormatChange(id: number) {
  const pv = pivotViews.value.find(p => p.id === id)
  if (pv) {
    currentFormatId.value = id
    savedPivotParams.value = pv.pivotParams
    applySavedParams(pv.pivotParams)
    showPivot.value = false
    await nextTick()
    showPivot.value = true
  }
}

function saveAs() {
  saveName.value = ''
  saveDialogVisible.value = true
}

/** 重命名当前格式 */
async function renameFormat() {
  if (!currentFormatId.value || !isOwnFormat.value) return
  const pv = pivotViews.value.find(p => p.id === currentFormatId.value)
  if (!pv) return
  try {
    const { value } = await ElMessageBox.prompt(
      '输入新的格式名',
      '重命名格式',
      { inputValue: pv.pivotName, inputValidator: (v: string) => v.trim() ? true : '名称不能为空' }
    )
    await reportApi.savePivotView({
      id: currentFormatId.value,
      reportId: props.reportId,
      pivotName: value.trim(),
      pivotParams: pv.pivotParams,
      isDefault: false,
      isLast: true
    })
    ElMessage.success(`已重命名为「${value.trim()}」`)
    await loadPivotViews()
  } catch {
    // 用户取消
  }
}

async function confirmSave() {
  if (!saveName.value.trim()) {
    ElMessage.warning('请输入格式名')
    return
  }

  try {
    const res = await reportApi.savePivotView({
      reportId: props.reportId,
      pivotName: saveName.value,
      pivotParams: buildPivotParams(),
      isDefault: false,
      isLast: false,
      creatorName: authStore.employeeName || authStore.username
    })
    ElMessage.success('保存成功')
    saveDialogVisible.value = false
    await loadPivotViews()
    // 自动选中刚保存的格式
    const savedId = res.data?.id
    if (savedId) {
      currentFormatId.value = Number(savedId)
    } else {
      // 找不到 response ID 时，按名称匹配
      const saved = pivotViews.value.find(p => p.pivotName === saveName.value.trim())
      if (saved) currentFormatId.value = saved.id
    }
  } catch (e) {
    ElMessage.error('保存失败')
    console.warn('[PivotTable] 保存格式失败', e)
  }
}

async function deleteFormat() {
  if (!currentFormatId.value) return

  try {
    await ElMessageBox.confirm('确定删除此格式？', '提示')
    await reportApi.deletePivotView(props.reportId, currentFormatId.value)
    ElMessage.success('删除成功')
    currentFormatId.value = undefined
    savedPivotParams.value = '{}'
    await loadPivotViews()
  } catch (e) {
    // 用户取消删除或删除失败
    console.warn('[PivotTable] 删除格式失败', e)
  }
}

// ===== 格式名称计算（当前选中格式）=====
const currentPivotName = computed(() => {
  const pv = pivotViews.value.find(p => p.id === currentFormatId.value)
  return pv?.pivotName || ''
})

// ===== 是否为自有格式（非他人共享）=====
const isOwnFormat = computed(() => {
  if (!currentFormatId.value) return false
  const pv = pivotViews.value.find(p => p.id === currentFormatId.value)
  return pv ? pv.userId === authStore.userId : false
})

// ===== 透视表共享管理 =====
const shareDialogVisible = ref(false)
const shareLoading = ref(false)
const shareList = ref<PivotViewShareDto[]>([])
const shareTargetOptions = ref<{ id: number; name: string; type: string }[]>([])
const newShareTargetType = ref('user')
const newShareTargetId = ref<number | undefined>()

// 按所选类型过滤目标选项
const filteredShareTargets = computed(() =>
  shareTargetOptions.value.filter(o => o.type === newShareTargetType.value)
)

// 切换类型时重置已选目标
watch(newShareTargetType, () => {
  newShareTargetId.value = undefined
})

async function showShareDialog() {
  if (!currentFormatId.value) return
  shareDialogVisible.value = true
  shareLoading.value = true
  shareList.value = []
  newShareTargetType.value = 'user'
  newShareTargetId.value = undefined
  try {
    const [shareRes, principalRes] = await Promise.all([
      reportApi.getShares(currentFormatId.value),
      reportApi.getPrincipalOptions()
    ])
    shareList.value = shareRes.data || []
    shareTargetOptions.value = principalRes.data || []
  } catch (e) {
    ElMessage.error('加载共享信息失败')
    console.warn('[PivotTable] 加载共享信息失败', e)
  } finally {
    shareLoading.value = false
  }
}

async function addShare() {
  if (!currentFormatId.value || !newShareTargetId.value) {
    ElMessage.warning('请选择共享目标')
    return
  }
  try {
    const res = await reportApi.addShare(currentFormatId.value, {
      targetType: newShareTargetType.value,
      targetId: newShareTargetId.value
    })
    if (res.success) {
      ElMessage.success('共享成功')
      // 刷新共享列表
      const shareRes = await reportApi.getShares(currentFormatId.value)
      shareList.value = (shareRes.data || []) as PivotViewShareDto[]
      newShareTargetId.value = undefined
    } else {
      ElMessage.error(res.message || '共享失败')
    }
  } catch (e) {
    ElMessage.error('共享失败')
    console.warn('[PivotTable] 添加共享失败', e)
  }
}

async function removeShare(shareId: number) {
  if (!currentFormatId.value) return
  try {
    await ElMessageBox.confirm('确定取消对此目标的共享？', '提示')
    const res = await reportApi.removeShare(currentFormatId.value, shareId)
    if (res.success) {
      ElMessage.success('已取消共享')
      // 刷新共享列表
      const shareRes = await reportApi.getShares(currentFormatId.value)
      shareList.value = (shareRes.data || []) as PivotViewShareDto[]
    } else {
      ElMessage.error(res.message || '取消共享失败')
    }
  } catch (e) {
    // 用户取消操作或移除失败
    console.warn('[PivotTable] 移除共享失败', e)
  }
}

async function handleExport() {
  // 使用 XLSX 导出（保留原有功能）
  try {
    const XLSX = await import('xlsx')
    // 将 VTable 的 records 转为 sheet 数据
    const headers = props.columns.map(c => c.title || c.field)
    const dataRows = props.rows.map(row =>
      props.columns.map(c => row[c.field] ?? '')
    )
    const ws = XLSX.utils.aoa_to_sheet([headers, ...dataRows])
    const wb = XLSX.utils.book_new()
    XLSX.utils.book_append_sheet(wb, ws, '透视表')
    XLSX.writeFile(wb, `透视表_${new Date().toISOString().slice(0, 10)}.xlsx`)
    ElMessage.success('导出成功')
  } catch (e) {
    ElMessage.error('导出失败')
    console.warn('[PivotTable] 导出失败', e)
  }
}
</script>

<style scoped>
.pivot-table-wrapper {
  width: 100%;
  overflow: visible;
}
.pivot-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
  padding: 8px 12px;
  background: #f5f7fa;
  border-radius: 4px;
}
.pivot-format-select {
  display: flex;
  align-items: start;
  gap: 8px;
}
.pivot-format-select label {
  font-size: 13px;
  color: #606266;
  white-space: nowrap;
}
.pivot-info {
  font-size: 13px;
  color: #909399;
}
.indicator-row {
  display: flex;
  gap: 8px;
  align-items: center;
  margin-bottom: 4px;
}
.filter-row {
  display: flex;
  gap: 8px;
  align-items: center;
  margin-bottom: 4px;
}
</style>
