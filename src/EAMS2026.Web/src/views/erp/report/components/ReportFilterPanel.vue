<template>
  <el-card v-if="filters?.length" class="filter-card">
    <el-form :model="filterValues" inline>
      <el-form-item v-for="f in filters" :key="f.fieldName" :label="f.label || f.fieldName">
        <el-input v-if="f.controlType === 'input'" v-model="filterValues[f.fieldName]" :placeholder="f.fieldName" />
        <el-select v-else-if="f.controlType === 'select'" v-model="filterValues[f.fieldName]" :placeholder="f.fieldName" clearable style="min-width:160px">
          <el-option v-for="opt in selectOptions[f.fieldName] || []" :key="opt.value" :label="opt.label" :value="opt.value" />
        </el-select>
        <!-- RF-日期 修复：选择日期范围后立即触发查询（原无 @change，必须手动点"查询"按钮才生效） -->
        <el-date-picker v-else-if="f.controlType === 'date'" v-model="filterValues[f.fieldName]" type="daterange" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" :shortcuts="dateShortcuts" @change="emit('search')" />
        <el-date-picker v-else-if="f.controlType === 'daterange'" v-model="filterValues[f.fieldName]" type="daterange" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" :shortcuts="dateShortcuts" @change="emit('search')" />
        <el-select v-else-if="f.controlType === 'salesperson'" v-model="filterValues[f.fieldName]" placeholder="选择业务员" clearable filterable :disabled="isRestrictedSalesperson">
          <el-option v-for="sp in filteredSalespersonList" :key="sp.code" :label="sp.name" :value="sp.code" />
        </el-select>
        <el-input v-else v-model="filterValues[f.fieldName]" :placeholder="f.fieldName" />
      </el-form-item>
      <el-form-item>
        <el-button type="primary" @click="emit('search')">查询</el-button>
        <el-button @click="emit('reset')">重置</el-button>
      </el-form-item>
    </el-form>
  </el-card>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'

/**
 * 报表过滤条件面板（ReportViewer 拆分出的子组件）：
 * - 仅承载过滤 UI 与本地表单值，查询/重置动作通过事件上抛给父组件
 * - filterValues 通过 v-model 与父组件双向同步（父组件 handleExecute/fetchPage 需要读取）
 */
const props = defineProps<{
  filters: { fieldName: string; label?: string; controlType?: string }[]
  selectOptions: Record<string, { value: string | null; label: string }[]>
  filteredSalespersonList: { code: string; name: string }[]
  // useSalespersonScope 返回 boolean|undefined，这里允许可选（模板 :disabled 对 undefined 即 false）
  isRestrictedSalesperson?: boolean
  filterValues: Record<string, any>
}>()

const emit = defineEmits<{
  (e: 'update:filterValues', value: Record<string, any>): void
  (e: 'search'): void
  (e: 'reset'): void
}>()

// 内部表单值：与父组件 v-model 同步
const filterValues = ref<Record<string, any>>({ ...props.filterValues })
watch(filterValues, (val) => emit('update:filterValues', val), { deep: true })
watch(() => props.filterValues, (val) => {
  // RF-日期 修复：仅在父组件值确实变化时回写（reset/外部初始化），
  // 避免每次 emit 后 props 引用更新就无条件替换本地对象引用——
  // 替换会干扰 el-date-picker 的 v-model（选择两个日期后面板不关闭、值不落定）。
  if (JSON.stringify(val) !== JSON.stringify(filterValues.value)) {
    filterValues.value = { ...val }
  }
})

// 日期范围快捷选项
const dateShortcuts = [
  {
    text: '今日',
    value: () => {
      const now = new Date()
      return [
        new Date(now.getFullYear(), now.getMonth(), now.getDate()),
        new Date(now.getFullYear(), now.getMonth(), now.getDate(), 23, 59, 59)
      ]
    }
  },
  {
    text: '本年',
    value: () => {
      const now = new Date()
      const start = new Date(now.getFullYear(), 0, 1)
      const end = new Date(now.getFullYear(), 11, 31, 23, 59, 59)
      return [start, end]
    }
  },
  {
    text: '本月',
    value: () => {
      const now = new Date()
      const start = new Date(now.getFullYear(), now.getMonth(), 1)
      const end = new Date(now.getFullYear(), now.getMonth() + 1, 0, 23, 59, 59)
      return [start, end]
    }
  },
  {
    text: '上月',
    value: () => {
      const now = new Date()
      const start = new Date(now.getFullYear(), now.getMonth() - 1, 1)
      const end = new Date(now.getFullYear(), now.getMonth(), 0, 23, 59, 59)
      return [start, end]
    }
  },
  {
    text: '近7天',
    value: () => {
      const end = new Date()
      const start = new Date()
      start.setDate(start.getDate() - 6)
      return [start, end]
    }
  },
  {
    text: '近30天',
    value: () => {
      const end = new Date()
      const start = new Date()
      start.setDate(start.getDate() - 29)
      return [start, end]
    }
  }
]
</script>
