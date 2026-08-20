<template>
  <div class="tax-dispatch">
    <el-card>
      <!-- 查询区 -->
      <el-form :model="query" inline>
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
        <el-form-item style="float: right; margin-right: 0">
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
      </el-form>

      <!-- 勾选表：未开票发货单，明细行（idlsid）级；手工录入发票流水号的行即勾选行 -->
      <el-table
        :data="rows"
        v-loading="loading"
        border
        :row-class-name="rowClassName"
      >
        <el-table-column label="发票流水号" width="150" fixed="left">
          <template #default="scope">
            <el-input
              v-model="scope.row.taxAutoid"
              placeholder="手工录入"
              size="small"
              clearable
              @input="handleTaxAutoidInput(scope.row)"
            />
          </template>
        </el-table-column>
        <el-table-column prop="cdlcode" label="发货单号" width="150" />
        <el-table-column prop="ddate" label="发货日期" width="105">
          <template #default="scope">{{ formatDate(scope.row.ddate) }}</template>
        </el-table-column>
        <el-table-column prop="ccuscode" label="客户编码" width="100" />
        <el-table-column prop="ccusname" label="客户名称" min-width="170" show-overflow-tooltip />
        <el-table-column prop="ccusperson" label="联系人" width="90" />
        <el-table-column prop="cPersonName" label="客户经理" width="95" />
        <el-table-column prop="cinvcode" label="存货编码" width="110" />
        <el-table-column prop="cinvname" label="存货" min-width="150" show-overflow-tooltip />
        <el-table-column prop="cinvstd" label="型号" width="110" />
        <el-table-column prop="iquantity" label="数量" width="90" align="right" />
        <el-table-column prop="iTaxUnitPrice" label="含税单价" width="105" align="right">
          <template #default="scope">{{ formatMoney(scope.row.iTaxUnitPrice) }}</template>
        </el-table-column>
        <el-table-column prop="iSum" label="金额" width="115" align="right">
          <template #default="scope">{{ formatMoney(scope.row.iSum) }}</template>
        </el-table-column>
        <el-table-column prop="itaxrate" label="税率" width="75" align="right">
          <template #default="scope">{{ scope.row.itaxrate != null ? scope.row.itaxrate + '%' : '' }}</template>
        </el-table-column>
        <el-table-column prop="goodsTaxCode" label="税收分类编码" width="120" />
        <el-table-column prop="taxpayerID" label="纳税人识别号" width="150" />
        <el-table-column label="标记" width="150" align="center">
          <template #default="scope">
            <el-tag v-if="isGenerated(scope.row.idlsid)" type="warning" size="small">已生成</el-tag>
            <el-tag v-if="scope.row.isZk" type="danger" size="small">折扣质疑</el-tag>
          </template>
        </el-table-column>
      </el-table>

      <el-pagination
        v-model:current-page="query.page"
        v-model:page-size="query.pageSize"
        :page-sizes="[10, 20, 50]"
        :total="total"
        layout="total, sizes, prev, pager, next"
        @size-change="handleQuery"
        @current-change="handleQuery"
        class="pagination"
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
import { ref, computed, onMounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { taxBatchInvoiceApi, type UninvoicedDispatchRow, type TaxTemplate } from '@/api/taxBatchInvoice'
import { PERM } from '@/permissions'

const router = useRouter()
const authStore = useAuthStore()
const hasPermission = (code: string) => authStore.hasPermission(code)

const loading = ref(false)
const generating = ref(false)
const query = ref({
  cusName: '',
  cdlcode: '',
  page: 1,
  pageSize: 20
})
const queryDateRange = ref<[string, string] | null>(null)
const rows = ref<UninvoicedDispatchRow[]>([])
const total = ref(0)
// 勾选行 = 手工录入了发票流水号的行（金税平台按流水号归并开票）
const selectedRows = computed(() => rows.value.filter(r => r.taxAutoid && r.taxAutoid.trim().length > 0))
// 勾选明细中的折扣质疑行数（computed 避免模板内 filter 重复执行）
const zkRowCount = computed(() => selectedRows.value.filter(r => r.isZk).length)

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

/** 行样式：已生成 → 黄底；折扣质疑 → 红底（警示不阻断） */
function rowClassName({ row }: { row: UninvoicedDispatchRow }) {
  if (isGenerated(row.idlsid)) return 'row-generated'
  if (row.isZk) return 'row-zk'
  return ''
}
function isGenerated(idlsid: number) {
  return generatedIdlsids.value.has(idlsid)
}

/** 发票流水号输入触发：无需额外处理，勾选行由 computed(selectedRows) 实时推导 */
function handleTaxAutoidInput(_row: UninvoicedDispatchRow) {
  // no-op：selectedRows 基于 taxAutoid 自动计算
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
  query.value = { cusName: '', cdlcode: '', page: 1, pageSize: 20 }
  queryDateRange.value = null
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
  await handleQuery()
  await loadTemplates()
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
.pagination { margin-top: 16px; justify-content: flex-end; }

:deep(.el-table .row-generated) {
  background-color: #fdf6ec !important;  /* 已生成警示黄 */
}
:deep(.el-table .row-zk) {
  background-color: #fef0f0 !important;  /* 折扣质疑红 */
}
</style>
