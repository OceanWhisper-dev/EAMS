<template>
  <el-row v-if="charts.length" :gutter="16" class="chart-area">
    <el-col v-for="(chart, idx) in charts" :key="chart.title" :span="24">
      <el-card>
        <template #header>{{ chart.title }}</template>
        <div :ref="setChartRef(idx)" style="width:100%;height:400px;"></div>
      </el-card>
    </el-col>
  </el-row>
</template>

<script setup lang="ts">
import { watch, onBeforeUnmount, nextTick } from 'vue'
import * as echarts from 'echarts'

/** 图表配置（与后端 ReportChartDto 对齐） */
interface ChartDef {
  title: string
  chartType: string
  xField?: string | null
  yFields?: string | null
  [key: string]: unknown
}

const props = defineProps<{
  charts: ChartDef[]
  rows: Record<string, unknown>[]
}>()

const chartEls: (HTMLElement | null)[] = []
const instances: echarts.ECharts[] = []

/** 按索引绑定图表 DOM（title 可能重复，避免按 title 查 DOM） */
function setChartRef(idx: number) {
  // 参数用 unknown 兼容 Vue 的 VNodeRef 签名（Element | ComponentPublicInstance | null）
  return (el: unknown) => {
    chartEls[idx] = (el as HTMLElement | null)
  }
}

function renderAll() {
  chartEls.forEach((el, idx) => {
    const chart = props.charts[idx]
    if (!el || !chart) return
    // 复用已有 ECharts 实例，避免重复创建/销毁
    const myChart = instances[idx] || echarts.init(el)
    instances[idx] = myChart

    const option: Record<string, unknown> = {
      title: { text: chart.title, left: 'center' },
      tooltip: { trigger: 'axis' }
    }
    // yFields 是 JSON 数组字符串，如 "["金额"]"，解析取第一个作为数据字段
    let yField = ''
    try {
      const parsed = JSON.parse(chart.yFields as string)
      yField = Array.isArray(parsed) && parsed.length > 0 ? parsed[0] : ''
    } catch {
      yField = chart.yFields as string
    }
    const xField = chart.xField
    if (!xField || !yField) return

    const categories = props.rows.map(r => r[xField])
    const values = props.rows.map(r => Number(r[yField]) || 0)

    if (chart.chartType === 'pie') {
      option.series = [{
        type: 'pie',
        data: categories.map((name, i) => ({ name, value: values[i] })),
        radius: '50%'
      }]
    } else {
      option.xAxis = { type: 'category', data: categories }
      option.yAxis = { type: 'value' }
      option.series = [{
        type: chart.chartType,
        data: values,
        smooth: chart.chartType === 'line'
      }]
    }
    myChart.setOption(option as echarts.EChartsOption)
  })
}

// 图表配置或数据变化后，等 DOM 渲染完成再初始化
// Q2 修复：加防抖（150ms）合并频繁 rows 变化（如分页/排序连续触发），
//   避免每次变化都全量 renderAll 造成重复重绘；卸载时清理定时器防泄漏。
let renderTimer: ReturnType<typeof setTimeout> | null = null
watch(
  () => [props.charts, props.rows],
  () => {
    if (renderTimer) clearTimeout(renderTimer)
    renderTimer = setTimeout(async () => {
      renderTimer = null
      await nextTick()
      renderAll()
    }, 150)
  },
  { deep: true, immediate: true }
)

// 组件卸载时统一销毁实例，避免内存泄漏 / resize 监听残留
onBeforeUnmount(() => {
  if (renderTimer) { clearTimeout(renderTimer); renderTimer = null }
  instances.forEach(inst => inst?.dispose())
  instances.length = 0
  chartEls.length = 0
})
</script>

<style scoped>
.chart-area {
  margin-top: 16px;
}
</style>
