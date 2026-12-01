<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Search } from '@element-plus/icons-vue'
import {
  queryPhoneCall, searchCustomers, addDirectory, removeDirectory, addNote, queryCallHistory,
  type PhoneCallResult, type PhoneCustomer, type PhoneCallHistory
} from '@/api/phoneCall'

const route = useRoute()
const phoneInput = ref((route.query.phone as string) || '')
const result = ref<PhoneCallResult | null>(null)
const error = ref('')

// 号码簿：客户搜索与绑定
const customerKw = ref('')
const customerOptions = ref<PhoneCustomer[]>([])
const binding = ref(false)

// 来电备注
const noteSummary = ref('')
const noteText = ref('')
const savingNote = ref(false)

// 折叠状态：发货单/订单默认展开；来电备注默认收起
const billsCollapse = ref(['dispatch', 'order'])
const notesCollapse = ref<string[]>([])

// 以往来电信息（按钮查询）
const history = ref<PhoneCallHistory[]>([])
const loadingHistory = ref(false)

function formatDate(v?: string | null) {
  return v ? String(v).slice(0, 10) : '-'
}

function formatDateTime(v?: string | null) {
  return v ? String(v).replace('T', ' ').slice(0, 16) : '-'
}

async function doQuery() {
  const phone = phoneInput.value.trim()
  if (!phone) return
  error.value = ''
  history.value = []
  try {
    const res = await queryPhoneCall(phone)
    result.value = res.data ?? null
    if (res.data && !res.data.customer) error.value = `号码 ${phone} 未匹配到客户（可在下方号码簿绑定客户）`
  } catch (e: any) {
    error.value = e?.message || '查询失败'
    result.value = null
  }
}

// ---------- 以往来电信息 / 最近来电显示 ----------
async function loadHistory() {
  const phone = phoneInput.value.trim()
  if (!phone) return
  loadingHistory.value = true
  try {
    const res = await queryCallHistory(phone, 30)
    history.value = res.data ?? []
  } catch (e: any) {
    ElMessage.error(e?.message || '以往来电查询失败')
  } finally {
    loadingHistory.value = false
  }
}

function assigneeText(row: { extid?: string | null; assignee?: string | null } | null | undefined) {
  if (!row?.extid) return '-'
  return row.assignee ? `${row.extid}（${row.assignee}）` : row.extid
}

function resultText(r?: string | null) {
  const map: Record<string, string> = { 'in-call': '通话中', answered: '已接通', missed: '未接听', transferred: '已转接' }
  return r ? map[r] || r : '-'
}

function formatEventTime(v?: string | null) {
  return v ? new Date(v).toLocaleString('zh-CN', { hour12: false }) : '-'
}

async function searchCustomer() {
  const kw = customerKw.value.trim()
  if (!kw) return
  try {
    const res = await searchCustomers(kw)
    customerOptions.value = res.data ?? []
  } catch (e: any) {
    ElMessage.error(e?.message || '客户搜索失败')
  }
}

async function bindCustomer(cus: PhoneCustomer) {
  binding.value = true
  try {
    await addDirectory(phoneInput.value.trim(), cus.cusCode)
    ElMessage.success(`已绑定 ${cus.cusName}`)
    customerKw.value = ''
    customerOptions.value = []
    await doQuery()
  } finally {
    binding.value = false
  }
}

async function unbind(id: number) {
  try {
    await ElMessageBox.confirm('解绑后该号码不再优先匹配此客户（档案电话匹配仍生效）。确定解绑？', '解绑确认', {
      confirmButtonText: '解绑', cancelButtonText: '取消', type: 'warning'
    })
  } catch {
    return
  }
  await removeDirectory(id)
  ElMessage.success('已解绑')
  await doQuery()
}

async function saveNote() {
  if (!noteSummary.value.trim() && !noteText.value.trim()) {
    ElMessage.warning('摘要/备注至少填写一项')
    return
  }
  savingNote.value = true
  try {
    await addNote(phoneInput.value.trim(), noteSummary.value.trim(), noteText.value.trim())
    ElMessage.success('备注已保存')
    noteSummary.value = ''
    noteText.value = ''
    await doQuery()
  } finally {
    savingNote.value = false
  }
}

onMounted(() => {
  if (phoneInput.value) doQuery()
})
</script>

<template>
  <div class="phone-call-page">
    <el-card shadow="never">
      <template #header>
        <div class="card-header">
          <span>来电信息</span>
          <el-input
            v-model="phoneInput"
            placeholder="输入来电号码查询"
            style="width: 260px"
            clearable
            @keyup.enter="doQuery"
          >
            <template #append>
              <el-button :icon="Search" @click="doQuery" />
            </template>
          </el-input>
        </div>
      </template>

      <el-alert
        v-if="error"
        :title="error"
        type="warning"
        :closable="false"
        show-icon
        class="mb16"
      />

      <template v-if="result">
        <!-- 客户信息 -->
        <h4 class="section-title">
          客户信息
          <el-tag v-if="result.matchedBy" size="small" type="info">{{ result.matchedBy }}</el-tag>
        </h4>
        <el-descriptions v-if="result.customer" :column="3" border size="small">
          <el-descriptions-item label="客户编码">{{ result.customer.cusCode }}</el-descriptions-item>
          <el-descriptions-item label="客户名称">{{ result.customer.cusName }}</el-descriptions-item>
          <el-descriptions-item label="简称">{{ result.customer.cusAbbName || '-' }}</el-descriptions-item>
          <el-descriptions-item label="座机">{{ result.customer.cusPhone || '-' }}</el-descriptions-item>
          <el-descriptions-item label="手机">{{ result.customer.cusHand || '-' }}</el-descriptions-item>
          <el-descriptions-item label="联系人">{{ result.customer.cusPerson || '-' }}</el-descriptions-item>
          <el-descriptions-item label="地址" :span="2">{{ result.customer.cusAddress || '-' }}</el-descriptions-item>
          <el-descriptions-item label="业务员">{{ result.customer.salesPerson || '-' }}</el-descriptions-item>
        </el-descriptions>

        <!-- 关联客户（联系人相同视为同一客户） -->
        <template v-if="result.relatedCustomers.length">
          <h4 class="section-title">关联客户（联系人：{{ result.customer?.cusPerson }}）</h4>
          <el-table :data="result.relatedCustomers" size="small" border stripe>
            <el-table-column prop="cusCode" label="客户编码" width="140" />
            <el-table-column prop="cusName" label="客户名称" min-width="200" />
            <el-table-column prop="cusAbbName" label="简称" width="120">
              <template #default="{ row }">{{ row.cusAbbName || '-' }}</template>
            </el-table-column>
            <el-table-column prop="cusPhone" label="座机" width="120">
              <template #default="{ row }">{{ row.cusPhone || '-' }}</template>
            </el-table-column>
            <el-table-column prop="cusHand" label="手机" width="130">
              <template #default="{ row }">{{ row.cusHand || '-' }}</template>
            </el-table-column>
            <el-table-column prop="salesPerson" label="业务员" width="100">
              <template #default="{ row }">{{ row.salesPerson || '-' }}</template>
            </el-table-column>
          </el-table>
        </template>

        <!-- 号码簿 -->
        <h4 class="section-title">号码簿</h4>
        <el-table v-if="result.directory.length" :data="result.directory" size="small" border>
          <el-table-column prop="cusCode" label="客户编码" width="140" />
          <el-table-column prop="cusName" label="客户名称" min-width="200">
            <template #default="{ row }">{{ row.cusName || row.cusCode }}</template>
          </el-table-column>
          <el-table-column prop="cusPerson" label="联系人" width="110">
            <template #default="{ row }">{{ row.cusPerson || '-' }}</template>
          </el-table-column>
          <el-table-column prop="remark" label="备注" min-width="140">
            <template #default="{ row }">{{ row.remark || '-' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="80" fixed="right">
            <template #default="{ row }">
              <el-button link type="danger" @click="unbind(row.id)">解绑</el-button>
            </template>
          </el-table-column>
        </el-table>
        <div v-else class="dir-empty">
          <span class="dir-empty-text">未绑定客户</span>
          <el-input
            v-model="customerKw"
            placeholder="按编码/名称/简称搜索客户"
            style="width: 260px"
            clearable
            @keyup.enter="searchCustomer"
          />
          <el-button type="primary" :loading="binding" @click="searchCustomer">搜索</el-button>
        </div>
        <el-table
          v-if="customerOptions.length"
          :data="customerOptions"
          size="small"
          border
          class="customer-search-table"
        >
          <el-table-column prop="cusCode" label="客户编码" width="140" />
          <el-table-column prop="cusName" label="客户名称" min-width="200" />
          <el-table-column prop="cusPerson" label="联系人" width="110">
            <template #default="{ row }">{{ row.cusPerson || '-' }}</template>
          </el-table-column>
          <el-table-column prop="cusPhone" label="座机" width="120">
            <template #default="{ row }">{{ row.cusPhone || '-' }}</template>
          </el-table-column>
          <el-table-column label="操作" width="80" fixed="right">
            <template #default="{ row }">
              <el-button link type="primary" :loading="binding" @click="bindCustomer(row)">绑定</el-button>
            </template>
          </el-table-column>
        </el-table>

        <!-- 发货单/订单（行级：每行一个存货；可折叠，默认展开） -->
        <el-collapse v-model="billsCollapse" class="bill-collapse">
          <el-collapse-item name="dispatch">
            <template #title>近期发货单（{{ result.dispatches.length }}）</template>
            <el-table v-if="result.dispatches.length" :data="result.dispatches" size="small" border stripe>
              <el-table-column prop="dlCode" label="发货单号" width="170" />
              <el-table-column prop="dlCusName" label="客户" min-width="140">
                <template #default="{ row }">{{ row.dlCusName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="dlDate" label="发货日期" width="110">
                <template #default="{ row }">{{ formatDate(row.dlDate) }}</template>
              </el-table-column>
              <el-table-column prop="invName" label="存货" min-width="160">
                <template #default="{ row }">{{ row.invName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="quantity" label="数量" width="90" align="right" />
              <el-table-column prop="personName" label="业务员" width="100">
                <template #default="{ row }">{{ row.personName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="taxInvoiceNo" label="金税票号" width="160">
                <template #default="{ row }">{{ row.taxInvoiceNo || '-' }}</template>
              </el-table-column>
              <el-table-column prop="verifier" label="审核人" width="100">
                <template #default="{ row }">{{ row.verifier || '-' }}</template>
              </el-table-column>
            </el-table>
            <el-empty v-else description="无发货单" :image-size="50" />
          </el-collapse-item>

          <el-collapse-item name="order">
            <template #title>近期销售订单（{{ result.orders.length }}）</template>
            <el-table v-if="result.orders.length" :data="result.orders" size="small" border stripe>
              <el-table-column prop="soCode" label="订单号" width="170" />
              <el-table-column prop="soCusName" label="客户" min-width="140">
                <template #default="{ row }">{{ row.soCusName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="soDate" label="订单日期" width="110">
                <template #default="{ row }">{{ formatDate(row.soDate) }}</template>
              </el-table-column>
              <el-table-column prop="invName" label="存货" min-width="160">
                <template #default="{ row }">{{ row.invName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="quantity" label="数量" width="90" align="right" />
              <el-table-column prop="personName" label="业务员" width="100">
                <template #default="{ row }">{{ row.personName || '-' }}</template>
              </el-table-column>
              <el-table-column prop="verifier" label="审核人" width="100">
                <template #default="{ row }">{{ row.verifier || '-' }}</template>
              </el-table-column>
            </el-table>
            <el-empty v-else description="无销售订单" :image-size="50" />
          </el-collapse-item>
        </el-collapse>

        <!-- 来电备注（可折叠，默认收起；含最近一次来电信息 + 以往来电查询） -->
        <el-collapse v-model="notesCollapse" class="notes-collapse">
          <el-collapse-item name="notes" title="来电备注">
            <!-- 最近一次来电信息（默认显示：来电时间/来电号码/接听人+备注） -->
            <template v-if="result.lastCall">
              <el-descriptions :column="4" border size="small" class="last-call">
                <el-descriptions-item label="来电时间">{{ formatEventTime(result.lastCall?.createdAt) }}</el-descriptions-item>
                <el-descriptions-item label="来电号码">{{ result.lastCall?.phone || '-' }}</el-descriptions-item>
                <el-descriptions-item label="接听人">{{ assigneeText(result.lastCall) }}</el-descriptions-item>
                <el-descriptions-item label="结果">
                  {{ resultText(result.lastCall?.result) }}
                  <span v-if="result.lastCall?.duration != null"> / {{ result.lastCall?.duration }} 秒</span>
                </el-descriptions-item>
              </el-descriptions>
              <div v-if="result.lastCall?.noteSummary || result.lastCall?.noteText" class="last-call-note">
                <b>备注：</b>{{ [result.lastCall?.noteSummary, result.lastCall?.noteText].filter(Boolean).join(' ') }}
              </div>
            </template>
            <div v-else class="last-call-empty">未找到来电记录</div>

            <div class="note-form">
              <el-input v-model="noteSummary" placeholder="摘要（如：询问发货时间）" style="width: 300px" clearable />
              <el-input v-model="noteText" placeholder="备注" style="width: 300px" clearable />
              <el-button type="primary" :loading="savingNote" @click="saveNote">保存备注</el-button>
            </div>
            <el-table v-if="result.notes.length" :data="result.notes" size="small" border stripe class="note-table">
              <el-table-column prop="createdAt" label="时间" width="140">
                <template #default="{ row }">{{ formatDateTime(row.createdAt) }}</template>
              </el-table-column>
              <el-table-column prop="cusName" label="客户" min-width="160">
                <template #default="{ row }">{{ row.cusName || row.cusCode || '-' }}</template>
              </el-table-column>
              <el-table-column prop="summary" label="摘要" min-width="180">
                <template #default="{ row }">{{ row.summary || '-' }}</template>
              </el-table-column>
              <el-table-column prop="note" label="备注" min-width="180">
                <template #default="{ row }">{{ row.note || '-' }}</template>
              </el-table-column>
            </el-table>
            <el-empty v-else description="暂无来电备注" :image-size="50" />

            <!-- 以往来电信息 -->
            <h5 class="sub-title">以往来电信息</h5>
            <div class="history-bar">
              <el-button size="small" type="primary" :loading="loadingHistory" @click="loadHistory">查询</el-button>
              <span class="dir-empty-text">最多 30 条，新→旧</span>
            </div>
            <el-table v-if="history.length" :data="history" size="small" border stripe class="note-table">
              <el-table-column label="时间" width="140">
                <template #default="{ row }">{{ formatEventTime(row.createdAt) }}</template>
              </el-table-column>
              <el-table-column label="方向" width="70">
                <template #default="{ row }">{{ row.type === 'phone.outbound' ? '呼出' : '呼入' }}</template>
              </el-table-column>
              <el-table-column label="号码" width="130">
                <template #default="{ row }">{{ row.phone || '-' }}</template>
              </el-table-column>
              <el-table-column label="接听人" width="110">
                <template #default="{ row }">{{ assigneeText(row) }}</template>
              </el-table-column>
              <el-table-column label="结果" width="110">
                <template #default="{ row }">
                  {{ resultText(row.result) }}
                  <span v-if="row.duration != null"> / {{ row.duration }} 秒</span>
                </template>
              </el-table-column>
              <el-table-column label="录音" width="70">
                <template #default="{ row }">{{ row.hasRecording ? '有' : '无' }}</template>
              </el-table-column>
            </el-table>
            <el-empty v-else description="暂无以往来电记录" :image-size="50" />
          </el-collapse-item>
        </el-collapse>
      </template>
      <el-empty v-else-if="!error" description="等待来电查询…（从 Windows 弹窗点击进入会自动带号码）" :image-size="80" />
    </el-card>
  </div>
</template>

<style scoped>
.phone-call-page { padding: 12px; }
.card-header { display: flex; justify-content: space-between; align-items: center; }
.section-title { margin: 14px 0 8px; font-size: 14px; color: var(--el-text-color-primary); display: flex; align-items: center; gap: 8px; }
.mb16 { margin-bottom: 16px; }
.dir-empty { display: flex; align-items: center; gap: 8px; }
.dir-empty-text { font-size: 13px; color: var(--el-text-color-secondary); }
.customer-search-table { margin-top: 8px; }
.note-form { display: flex; align-items: center; gap: 8px; margin-bottom: 8px; }
.note-table { margin-top: 4px; }
.bill-collapse, .notes-collapse { margin: 10px 0; }
.last-call { margin-bottom: 4px; }
.last-call-note { margin: 6px 0 10px; font-size: 13px; color: var(--el-text-color-primary); }
.last-call-empty { margin: 0 0 10px; font-size: 13px; color: var(--el-text-color-secondary); }
.sub-title { margin: 14px 0 6px; font-size: 13px; color: var(--el-text-color-primary); }
.history-bar { display: flex; align-items: center; gap: 8px; margin-bottom: 6px; }
</style>
