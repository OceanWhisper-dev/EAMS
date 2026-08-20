<template>
  <el-dialog
    :model-value="visible"
    title="数据表过滤条件"
    width="620px"
    @update:model-value="emit('update:visible', $event)"
  >
    <div v-if="filterEditFields.length === 0" class="empty-hint">暂无数据可供过滤</div>
    <template v-else>
      <div style="margin-bottom:12px;font-size:13px;color:#909399;">
        去重值 &lt; {{ filterConfig.threshold.value }} 个的字段显示为多选框；≥ {{ filterConfig.threshold.value }} 个的字段选择比较符并输入值
        <el-button size="small" link @click="changeDataFilterThreshold">[修改阈值]</el-button>
      </div>
      <div v-for="(f, idx) in filterEditFields" :key="f.field" class="data-filter-row">
        <div class="data-filter-label">{{ f.field }}</div>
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
            <el-button size="small" link @click="toggleAllDataFilter(idx)">
              {{ isAllDataSelected(f) ? '全消' : '全选' }}
            </el-button>
          </div>
        </template>
        <template v-else>
          <el-select v-model="f.operator" size="small" style="width:110px;margin-right:6px;">
            <el-option
              v-for="(label, op) in FILTER_OP_LABELS"
              :key="op" :label="label" :value="op"
            />
          </el-select>
          <el-input
            v-if="!['empty','notEmpty','between'].includes(f.operator)"
            v-model="f.value" size="small" placeholder="值" style="width:140px;"
          />
          <template v-if="f.operator === 'between'">
            <el-input v-model="f.value" size="small" placeholder="最小值" style="width:110px;" />
            <span style="margin:0 4px;color:#909399;">~</span>
            <el-input v-model="f.value2" size="small" placeholder="最大值" style="width:110px;" />
          </template>
        </template>
        <el-button size="small" type="danger" text @click="removeFilterField(idx)" style="margin-left:4px;">×</el-button>
      </div>
    </template>
    <template #footer>
      <el-button @click="resetDataFilter">重置</el-button>
      <el-button @click="emit('update:visible', false)">取消</el-button>
      <el-button type="primary" @click="applyDataFilter">应用</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useReportFilterConfig } from '@/composables/useReportFilterConfig'

/** 数据表过滤条件（与 ReportViewer 中 DataFilter 对齐） */
interface DataFilter {
  field: string
  operator: 'eq' | 'neq' | 'contains' | 'startsWith' | 'endsWith' | 'gt' | 'gte' | 'lt' | 'lte' | 'between' | 'empty' | 'notEmpty' | 'in'
  value: any
  value2?: any
  /** 该字段去重后的可选值列表（<50 条时多选框使用） */
  options?: { label: string; value: string }[]
  /** true=多选框选择, false=比较符+输入值 */
  isMulti?: boolean
}

const FILTER_OP_LABELS: Record<string, string> = {
  eq: '等于',
  neq: '不等于',
  contains: '包含',
  startsWith: '开头是',
  gt: '大于',
  gte: '大于等于',
  lt: '小于',
  lte: '小于等于',
  between: '介于',
  empty: '为空',
  notEmpty: '不为空'
}

const props = defineProps<{
  visible: boolean
  columns: { field: string; title?: string }[]
  rows: Record<string, unknown>[]
  /** 当前已应用的过滤条件（用于回显） */
  dataFilters: DataFilter[]
}>()

const emit = defineEmits<{
  'update:visible': [value: boolean]
  /** 应用过滤条件（已清洗，仅含有效条件） */
  applied: [filters: DataFilter[]]
  /** 重置全部过滤条件 */
  reset: []
}>()

const filterConfig = useReportFilterConfig()
/** 编辑中的各字段过滤配置 */
const filterEditFields = ref<DataFilter[]>([])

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

/** 计算各字段的去重值及数量 */
const fieldDistinctValues = computed(() => {
  const map: Record<string, { count: number; values: { label: string; value: string }[] }> = {}
  if (!props.columns || !props.rows.length) return map
  for (const col of props.columns) {
    const set = new Set<string>()
    for (const row of props.rows) {
      const v = row[col.field]
      if (v !== null && v !== undefined && v !== '') {
        set.add(normalizeVal(v))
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

/** 打开对话框时重建编辑字段（含已应用条件回显） */
function rebuildFilterFields() {
  filterEditFields.value = props.columns
    .filter(col => col.field)
    .map(col => {
      const dv = fieldDistinctValues.value[col.field]
      const isMulti = dv && dv.count < filterConfig.threshold.value
      // 查找当前已应用的过滤条件
      const existing = props.dataFilters.find(f => f.field === col.field)
      return {
        field: col.field,
        operator: existing?.operator || (isMulti ? 'in' : 'eq'),
        value: existing?.value ?? (isMulti ? [] : ''),
        value2: existing?.value2 ?? '',
        options: dv?.values || [],
        isMulti
      }
    })
}

watch(() => props.visible, (val) => {
  if (val) rebuildFilterFields()
})

/** 应用过滤条件 */
function applyDataFilter() {
  const cleaned = filterEditFields.value
    .filter(f => {
      if (f.isMulti) {
        // f.value 为多选动态值（数组或 undefined）
        const arr = f.value as any[] | undefined
        return arr && arr.length > 0
      }
      if (f.operator === 'empty' || f.operator === 'notEmpty') return true
      return f.value !== '' && f.value !== undefined && f.value !== null
    })
    .map(f => ({
      field: f.field,
      operator: f.operator,
      value: f.value,
      value2: f.value2,
      options: f.options,
      isMulti: f.isMulti
    }))
  emit('applied', cleaned)
  emit('update:visible', false)
}

/** 重置全部过滤条件 */
function resetDataFilter() {
  emit('reset')
  emit('update:visible', false)
}

/** 移除某一列的过滤字段（对话框内） */
function removeFilterField(idx: number) {
  filterEditFields.value.splice(idx, 1)
}

/** 判断该字段的过滤是否已全选 */
function isAllDataSelected(f: DataFilter): boolean {
  if (!f.options || f.options.length === 0) return false
  const selected = (f.value as string[]) || []
  return selected.length === f.options.length
}

/** 全选/全消 */
function toggleAllDataFilter(idx: number) {
  const f = filterEditFields.value[idx]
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
async function changeDataFilterThreshold() {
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
    rebuildFilterFields()
  } catch {
    // 用户取消
  }
}
</script>

<style scoped>
.empty-hint {
  padding: 20px 0;
  text-align: center;
  color: #909399;
}
.data-filter-row {
  display: flex;
  align-items: center;
  margin-bottom: 8px;
}
.data-filter-label {
  width: 120px;
  font-size: 13px;
  color: #606266;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
</style>
