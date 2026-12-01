<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { eaiExchangeApi, type EaiLogRow } from '@/api/eaiExchange'

/**
 * 交换日志区（对齐旧 Form1 tabLog）
 * · 分页查询：日期范围（默认本月）+ 单据 + 操作类型 + 关键字（请求/响应 XML 模糊）
 * · 行操作：查看全文（对话框）、回放导入（请求/响应均可带入导入测试区）
 */
const emit = defineEmits<{ sendToImport: [xml: string] }>()

const dateRange = ref<[Date, Date] | null>(null)
const vouchName = ref('')
const proc = ref('')
const keyword = ref('')
const rows = ref<EaiLogRow[]>([])
const total = ref(0)
const page = ref(1)
const pageSize = ref(20)
const loading = ref(false)

const detailVisible = ref(false)
const detail = ref<EaiLogRow | null>(null)

const procOptions = ['Query', 'Add', 'Delete', 'Edit']

async function load() {
  loading.value = true
  try {
    const params: Record<string, unknown> = {
      page: page.value,
      pageSize: pageSize.value,
      vouchName: vouchName.value || undefined,
      proc: proc.value || undefined,
      keyword: keyword.value || undefined
    }
    if (dateRange.value) {
      // 本地日期 yyyy-MM-dd（toISOString 会按 UTC 偏移跨日，导致止日少一天）
      const fmt = (d: Date) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`
      params.dateFrom = fmt(dateRange.value[0])
      params.dateTo = fmt(dateRange.value[1])
    }
    const res = await eaiExchangeApi.getLogs(params)
    rows.value = res.data?.rows ?? []
    total.value = res.data?.total ?? 0
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取日志失败')
  } finally {
    loading.value = false
  }
}

function search() {
  page.value = 1
  void load()
}

function reset() {
  dateRange.value = null
  vouchName.value = ''
  proc.value = ''
  keyword.value = ''
  search()
}

async function showDetail(row: EaiLogRow) {
  try {
    const res = await eaiExchangeApi.getLog(row.id)
    detail.value = res.data ?? row
  } catch {
    detail.value = row // 列表行已含全文，失败时兜底
  }
  detailVisible.value = true
}

function replay(row: EaiLogRow, column: 'logImport' | 'logResult') {
  const xml = (column === 'logImport' ? row.logImport : row.logResult) ?? ''
  if (!xml.trim()) {
    ElMessage.warning('该日志无对应内容')
    return
  }
  emit('sendToImport', xml)
}

onMounted(() => {
  // 默认本月（对齐旧工具初始日期范围）
  const now = new Date()
  dateRange.value = [new Date(now.getFullYear(), now.getMonth(), 1), now]
  void load()
})
</script>

<template>
  <div>
    <div class="toolbar">
      <el-date-picker
        v-model="dateRange"
        type="daterange"
        start-placeholder="开始日期"
        end-placeholder="结束日期"
        style="width: 260px"
      />
      <el-input v-model="vouchName" placeholder="单据名" clearable style="width: 160px" />
      <el-select v-model="proc" placeholder="操作类型" clearable style="width: 120px">
        <el-option v-for="p in procOptions" :key="p" :label="p" :value="p" />
      </el-select>
      <el-input v-model="keyword" placeholder="XML 关键字模糊" clearable style="width: 200px" />
      <el-button type="primary" @click="search">查询</el-button>
      <el-button @click="reset">重置</el-button>
    </div>

    <el-table v-loading="loading" :data="rows" border size="small">
      <el-table-column label="时间" width="170">
        <template #default="{ row }">{{ new Date(row.logDate).toLocaleString('zh-CN') }}</template>
      </el-table-column>
      <el-table-column prop="logProc" label="操作" width="80" />
      <el-table-column prop="logVouch" label="单据" min-width="140" show-overflow-tooltip />
      <el-table-column label="操作" width="200" fixed="right">
        <template #default="{ row }">
          <el-button link type="primary" @click="showDetail(row)">全文</el-button>
          <el-button link type="success" @click="replay(row, 'logImport')">请求回放</el-button>
          <el-button link type="success" @click="replay(row, 'logResult')">结果回放</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-pagination
      v-model:current-page="page"
      v-model:page-size="pageSize"
      :total="total"
      :page-sizes="[20, 50, 100]"
      layout="total, sizes, prev, pager, next"
      style="margin-top: 10px; justify-content: flex-end"
      @current-change="load"
      @size-change="search"
    />

    <el-dialog v-model="detailVisible" :title="`日志 #${detail?.id ?? ''} — ${detail?.logVouch ?? ''}（${detail?.logProc ?? ''}）`" width="70%" top="5vh">
      <template v-if="detail">
        <el-divider content-position="left">请求 XML</el-divider>
        <el-input :model-value="detail.logImport" type="textarea" :rows="10" readonly class="xml-box" />
        <el-divider content-position="left">响应 XML</el-divider>
        <el-input :model-value="detail.logResult ?? ''" type="textarea" :rows="10" readonly class="xml-box" />
      </template>
    </el-dialog>
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
  margin-bottom: 10px;
}
.xml-box :deep(textarea) {
  font-family: Consolas, Monaco, monospace;
  font-size: 12px;
  white-space: pre;
}
</style>
