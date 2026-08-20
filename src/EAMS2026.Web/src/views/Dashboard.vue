<template>
  <div class="dashboard">
    <el-row :gutter="20">
      <el-col v-for="widget in widgets" :key="widget.widgetKey" :span="widget.layoutConfig?.span ?? 24">
        <el-card shadow="hover" class="widget-card">
          <template #header>
            <div class="widget-header">
              <el-icon v-if="widget.config?.icon" :size="18"><component :is="widget.config.icon" /></el-icon>
              <span>{{ widget.widgetName }}</span>
            </div>
          </template>

          <div v-if="widget.widgetType === 'stat_card'" class="stat-widget">
            <div class="stat-value">{{ widget.data?.value ?? '-' }}</div>
          </div>

          <div v-else-if="widget.widgetType === 'info_card'" class="welcome-widget">
            <h3>欢迎使用 EAMS2026 企业管理系统</h3>
            <p>当前登录用户：{{ authStore.employeeName || authStore.username }}</p>
            <p>拥有角色：{{ authStore.roles.join(', ') || '无' }}</p>
          </div>

          <div v-else-if="widget.widgetType === 'list'" class="list-widget">
            <el-table v-if="widget.data?.value?.length" :data="widget.data.value" size="small" border>
              <el-table-column prop="username" label="操作人" width="100" />
              <el-table-column prop="module" label="模块" width="100" />
              <el-table-column prop="operationType" label="操作类型" width="100" />
              <el-table-column prop="description" label="描述" />
              <el-table-column prop="createdAt" label="时间" width="180" />
            </el-table>
            <el-empty v-else description="暂无数据" />
          </div>

          <div v-else-if="widget.widgetType === 'quick_links'" class="quick-links-widget">
            <el-row :gutter="16">
              <el-col :span="6" v-for="link in widget.config?.links" :key="link.path">
                <router-link :to="link.path" class="quick-link-item">
                  <el-icon :size="24"><component :is="widget.config?.icon || 'Link'" /></el-icon>
                  <span>{{ link.label }}</span>
                </router-link>
              </el-col>
            </el-row>
          </div>

          <div v-else-if="widget.widgetType === 'chart'" class="chart-widget">
            <!-- B7 修复：图表容器带 data-key 属性，渲染后由 renderCharts 定位并 echarts.init -->
            <div v-for="(cfg, idx) in chartConfigs(widget)" :key="idx" class="chart-box" :data-chart-key="widget.widgetKey + '-' + idx" style="height: 300px;"></div>
            <el-empty v-if="!chartConfigs(widget).length" description="图表组件未配置" />
          </div>

          <div v-else class="default-widget">
            <pre>{{ JSON.stringify(widget.data, null, 2) }}</pre>
          </div>
        </el-card>
      </el-col>
    </el-row>

    <el-empty v-if="!widgets.length && !loading" description="暂无仪表盘组件，请联系管理员配置" />
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, onUnmounted, nextTick, watch } from 'vue'
import * as echarts from 'echarts'
import { useAuthStore } from '@/stores/auth'
import { dashboardApi } from '@/api/dashboard'

const authStore = useAuthStore()
const loading = ref(false)
const widgets = ref<any[]>([])
let refreshTimers: ReturnType<typeof setInterval>[] = []
// B7 修复：echarts 实例按 widgetKey+序号 管理，随组件卸载统一 dispose（原代码只收集 DOM ref 从不初始化）
const chartInstances: Record<string, echarts.ECharts> = {}

/**
 * 从 widget 配置提取图表定义。
 * 支持两种配置形态：
 *   1. config.charts: [{ title, chartType, xField, yField }] —— 多图
 *   2. config.{title, chartType, xField, yField} —— 单图
 * 数据统一取 widget.data?.value（数据源执行结果，行数组）。
 */
function chartConfigs(widget: any): any[] {
  const cfg = widget?.config || {}
  const list = Array.isArray(cfg.charts) && cfg.charts.length ? cfg.charts : [cfg]
  return list.filter((c: any) => c && (c.chartType || c.type))
}

/** 渲染单个图表：按 ChartPanel 相同的配置→option 逻辑（pie 用 data 映射，line/bar 用 x/y 字段） */
function renderChart(widget: any, key: string, chart: any) {
  const el = document.querySelector<HTMLElement>(`[data-chart-key="${key}"]`)
  if (!el) return
  const rows = Array.isArray(widget.data?.value) ? widget.data.value : []
  const chartType = chart.chartType || chart.type || 'bar'

  const option: Record<string, unknown> = {
    title: chart.title ? { text: chart.title, left: 'center' } : undefined,
    tooltip: { trigger: 'axis' }
  }
  let yField = ''
  try {
    const parsed = JSON.parse(chart.yFields as string)
    yField = Array.isArray(parsed) && parsed.length > 0 ? parsed[0] : ''
  } catch {
    yField = chart.yFields as string
  }
  const xField = chart.xField
  if (!xField || !yField || rows.length === 0) {
    option.title = { text: chart.title || '图表数据缺失', left: 'center' }
    option.xAxis = { type: 'category', data: [] }
    option.yAxis = { type: 'value' }
    option.series = [{ type: chartType, data: [] }]
  } else {
    const categories = rows.map((r: any) => r[xField])
    const values = rows.map((r: any) => Number(r[yField]) || 0)
    if (chartType === 'pie') {
      option.series = [{ type: 'pie', data: categories.map((name: any, i: number) => ({ name, value: values[i] })), radius: '50%' }]
    } else {
      option.xAxis = { type: 'category', data: categories }
      option.yAxis = { type: 'value' }
      option.series = [{ type: chartType, data: values, smooth: chartType === 'line' }]
    }
  }

  // B7：复用实例避免重复创建（refreshInterval 刷新时 setOption 增量更新）
  const inst = chartInstances[key] || echarts.init(el)
  chartInstances[key] = inst
  inst.setOption(option as echarts.EChartsOption)
}

/** 渲染全部 chart 组件（widget 数据或配置变化后调用） */
function renderCharts() {
  widgets.value.forEach(widget => {
    if (widget.widgetType !== 'chart') return
    chartConfigs(widget).forEach((chart, idx) => {
      renderChart(widget, `${widget.widgetKey}-${idx}`, chart)
    })
  })
}

async function fetchDashboard() {
  loading.value = true
  try {
    const res: any = await dashboardApi.getMyDashboard()
    widgets.value = res.data || []
    await nextTick()
    renderCharts() // B7：DOM 渲染完成后初始化 echarts
    setupRefreshTimers()
  } finally { loading.value = false }
}

// B7：widget 数据刷新（定时器）后同步重绘图表
watch(widgets, async () => {
  if (widgets.value.length) {
    await nextTick()
    renderCharts()
  }
}, { deep: true })

function setupRefreshTimers() {
  refreshTimers.forEach(t => clearInterval(t))
  refreshTimers = []

  widgets.value.forEach(widget => {
    if (widget.refreshInterval && widget.refreshInterval > 0) {
      const timer = setInterval(async () => {
        try {
          const res: any = await dashboardApi.getMyDashboard()
          const updated = (res.data || []).find((w: any) => w.widgetKey === widget.widgetKey)
          if (updated) {
            const index = widgets.value.findIndex(w => w.widgetKey === widget.widgetKey)
            if (index !== -1) widgets.value[index] = updated
          }
        } catch { /* ignore */ }
      }, widget.refreshInterval * 1000)
      refreshTimers.push(timer)
    }
  })
}

onMounted(fetchDashboard)
onUnmounted(() => {
  refreshTimers.forEach(t => clearInterval(t))
  // B7：统一销毁 echarts 实例，避免内存泄漏 / resize 监听残留
  Object.values(chartInstances).forEach(inst => inst?.dispose())
})
</script>

<style scoped>
.dashboard { padding: 0; }
.widget-card { margin-bottom: 20px; }
.widget-header { display: flex; align-items: center; gap: 8px; font-size: 16px; font-weight: 500; }
.stat-widget { text-align: center; padding: 20px 0; }
.stat-value { font-size: 36px; font-weight: bold; color: #409eff; }
.chart-box { width: 100%; }
</style>
