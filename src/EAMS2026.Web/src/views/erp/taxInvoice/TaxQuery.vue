<template>
  <div class="tax-query">
    <el-card>
      <el-form :model="query" inline>
        <el-form-item label="数电票号码">
          <el-input v-model="query.sdphm" placeholder="20位数电票号码" clearable style="width: 220px" />
        </el-form-item>
        <el-form-item label="发票号码">
          <el-input v-model="query.fphm" placeholder="发票号码" clearable style="width: 160px" />
        </el-form-item>
        <el-form-item label="购方名称">
          <el-input v-model="query.gfmc" placeholder="购方名称" clearable style="width: 160px" />
        </el-form-item>
        <el-form-item label="开票日期">
          <el-date-picker
            v-model="queryDateRange"
            type="daterange"
            range-separator="至"
            start-placeholder="开始日期"
            end-placeholder="结束日期"
            value-format="YYYY-MM-DD"
          />
        </el-form-item>
        <el-form-item label="核销状态">
          <el-select v-model="query.verified" placeholder="全部" clearable style="width: 120px">
            <el-option label="已核销" :value="true" />
            <el-option label="未核销" :value="false" />
          </el-select>
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleQuery">查询</el-button>
          <el-button @click="resetQuery">重置</el-button>
        </el-form-item>
      </el-form>

      <el-table :data="rows" v-loading="loading" border @row-dblclick="handleRowDblClick">
        <el-table-column prop="sdphm" label="数电票号码" width="200" />
        <el-table-column prop="fphm" label="发票号码" width="130" />
        <el-table-column prop="kprq" label="开票日期" width="110">
          <template #default="scope">{{ formatDate(scope.row.kprq) }}</template>
        </el-table-column>
        <el-table-column prop="gfmc" label="购方名称" min-width="180" show-overflow-tooltip />
        <el-table-column prop="total" label="价税合计" width="110" align="right">
          <template #default="scope">{{ formatMoney(scope.row.total) }}</template>
        </el-table-column>
        <el-table-column prop="hjje" label="金额" width="110" align="right">
          <template #default="scope">{{ formatMoney(scope.row.hjje) }}</template>
        </el-table-column>
        <el-table-column prop="hjse" label="税额" width="100" align="right">
          <template #default="scope">{{ formatMoney(scope.row.hjse) }}</template>
        </el-table-column>
        <el-table-column prop="bz" label="备注" min-width="200" show-overflow-tooltip />
        <el-table-column prop="verified" label="核销" width="80" align="center">
          <template #default="scope">
            <el-tag :type="scope.row.verified ? 'success' : 'danger'" size="small">
              {{ scope.row.verified ? '已核销' : '未核销' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column prop="kpr" label="开票人" width="90" />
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

    <!-- 税票详情 -->
    <el-dialog v-model="detailVisible" title="税票详情" width="900px">
      <template v-if="detail">
        <el-descriptions :column="4" border class="mb-16">
          <el-descriptions-item label="数电票号码" :span="2">{{ detail.main.sdphm }}</el-descriptions-item>
          <el-descriptions-item label="发票号码">{{ detail.main.fphm }}</el-descriptions-item>
          <el-descriptions-item label="开票日期">{{ formatDate(detail.main.kprq) }}</el-descriptions-item>
          <el-descriptions-item label="购方名称" :span="2">{{ detail.main.gfmc }}</el-descriptions-item>
          <el-descriptions-item label="购方税号" :span="2">{{ detail.main.gfsh }}</el-descriptions-item>
          <el-descriptions-item label="价税合计">{{ formatMoney(detail.main.jshj) }}</el-descriptions-item>
          <el-descriptions-item label="金额">{{ formatMoney(detail.main.hjje) }}</el-descriptions-item>
          <el-descriptions-item label="税额">{{ formatMoney(detail.main.hjse) }}</el-descriptions-item>
          <el-descriptions-item label="备注" :span="5">{{ detail.main.bz }}</el-descriptions-item>
        </el-descriptions>

        <h4>明细</h4>
        <el-table :data="detail.details" border size="small">
          <el-table-column prop="spmc" label="商品名称" min-width="180" show-overflow-tooltip />
          <el-table-column prop="ggxh" label="规格型号" width="120" />
          <el-table-column prop="jldw" label="单位" width="70" />
          <el-table-column prop="sl" label="数量" width="90" align="right" />
          <el-table-column prop="dj" label="单价" width="100" align="right" />
          <el-table-column prop="je" label="金额" width="110" align="right" />
          <el-table-column prop="slv" label="税率" width="80" align="right">
            <template #default="scope">{{ scope.row.slv != null ? (scope.row.slv * 100).toFixed(2) + '%' : '' }}</template>
          </el-table-column>
          <el-table-column prop="se" label="税额" width="100" align="right" />
        </el-table>

        <h4>ERP关联</h4>
        <el-table :data="detail.taxRefErps" border size="small">
          <el-table-column prop="erpVouchType" label="类型" width="70" align="center">
            <template #default="scope">
              <el-tag size="small">{{ scope.row.erpVouchType === 'F' ? '发货单' : '红冲' }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column prop="erpCode" label="ERP单据号" width="180" />
          <el-table-column prop="erpCusName" label="ERP客户" min-width="150" show-overflow-tooltip />
          <el-table-column prop="erpJe" label="ERP金额" width="110" align="right">
            <template #default="scope">{{ formatMoney(scope.row.erpJe) }}</template>
          </el-table-column>
          <el-table-column prop="verified" label="核销" width="80" align="center">
            <template #default="scope">
              <el-tag :type="scope.row.verified ? 'success' : 'danger'" size="small">
                {{ scope.row.verified ? '已核销' : '未核销' }}
              </el-tag>
            </template>
          </el-table-column>
        </el-table>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { taxInvoiceApi } from '@/api/taxInvoice'
import type { TaxInvoiceViewRow, TaxInvoiceDetailDto } from '@/api/taxInvoice'

const router = useRouter()
const loading = ref(false)
const query = ref({
  sdphm: '',
  fphm: '',
  gfmc: '',
  verified: undefined as boolean | undefined,
  page: 1,
  pageSize: 20
})
const queryDateRange = ref<[string, string] | null>(null)
const rows = ref<TaxInvoiceViewRow[]>([])
const total = ref(0)

const detailVisible = ref(false)
const detail = ref<TaxInvoiceDetailDto | null>(null)

function formatDate(v: string | null) {
  return v ? v.slice(0, 10) : ''
}

function formatMoney(v: number | null) {
  return v != null ? v.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : ''
}

async function handleQuery() {
  loading.value = true
  try {
    const res = await taxInvoiceApi.queryInvoices({
      sdphm: query.value.sdphm || undefined,
      fphm: query.value.fphm || undefined,
      gfmc: query.value.gfmc || undefined,
      kprqFrom: queryDateRange.value?.[0],
      kprqTo: queryDateRange.value?.[1],
      verified: query.value.verified,
      page: query.value.page,
      pageSize: query.value.pageSize
    })
    rows.value = res.data!.items
    total.value = res.data!.total
  } finally {
    loading.value = false
  }
}

function resetQuery() {
  query.value = { sdphm: '', fphm: '', gfmc: '', verified: undefined, page: 1, pageSize: 20 }
  queryDateRange.value = null
  handleQuery()
}

async function handleRowDblClick(row: TaxInvoiceViewRow) {
  const res = await taxInvoiceApi.getTaxInvoice(row.taxId)
  detail.value = res.data!
  detailVisible.value = true
}

onMounted(handleQuery)
</script>

<style scoped>
.mb-16 { margin-bottom: 16px; }
.pagination { margin-top: 16px; justify-content: flex-end; }
h4 { margin: 12px 0 8px; }
</style>
