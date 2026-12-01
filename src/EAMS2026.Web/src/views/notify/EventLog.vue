<template>
  <div class="notify-events">
    <el-card>
      <template #header v-if="!embedded">
        <div class="card-header">
          <span>通知列表</span>
          <span class="header-hint">可见范围：本人（主管按数据权限规则可见管辖范围）</span>
        </div>
      </template>

      <!-- 筛选工具条 -->
      <div class="toolbar">
        <el-radio-group v-model="feature" @change="onFeatureChange">
          <el-radio-button label="">全部</el-radio-button>
          <el-radio-button label="phone">来电</el-radio-button>
          <el-radio-button label="bill">单据告警</el-radio-button>
        </el-radio-group>
        <el-select v-model="filter.type" placeholder="事件类型" clearable style="width: 240px" @change="doQuery(1)">
          <el-option label="来电 (phone.ring)" value="phone.ring" />
          <el-option label="外呼 (phone.outbound)" value="phone.outbound" />
          <el-option label="接通 (phone.answered)" value="phone.answered" />
          <el-option label="单据打印后修改 (告警)" value="erp.bill.modified-after-print" />
        </el-select>
        <el-select v-model="filter.status" placeholder="送达状态" clearable style="width: 150px" @change="doQuery(1)">
          <el-option label="待推送 (pending)" value="pending" />
          <el-option label="已推送未确认 (delivered)" value="delivered" />
          <el-option label="已确认 (acked)" value="acked" />
          <el-option label="推送失败 (failed)" value="failed" />
        </el-select>
        <el-input
          v-if="mode !== 'bill'"
          v-model="filter.phone"
          placeholder="来电号码（模糊）"
          clearable
          style="width: 180px"
          @keyup.enter="doQuery(1)"
          @clear="doQuery(1)"
        />
        <el-input
          v-if="mode !== 'phone'"
          v-model="filter.code"
          placeholder="单据号（模糊）"
          clearable
          style="width: 180px"
          @keyup.enter="doQuery(1)"
          @clear="doQuery(1)"
        />
        <el-button type="primary" :icon="Search" @click="doQuery(1)">查询</el-button>
        <el-button @click="resetFilter">重置</el-button>
      </div>

      <!-- 列表（列集随功能分段切换：全部=通用列 / 来电=通话列 / 单据告警=单据列） -->
      <el-table v-loading="loading" :data="items" border stripe size="small">
        <el-table-column prop="id" label="#" width="60" align="center" />
        <el-table-column label="类型" width="130">
          <template #default="{ row }">
            <el-tag :type="typeTagType(row.type)" size="small">{{ typeLabel(row.type) }}</el-tag>
          </template>
        </el-table-column>

        <!-- 全部：标题（通话/单据细节切对应分段查看） -->
        <el-table-column v-if="mode === 'all'" prop="title" label="标题" min-width="240" show-overflow-tooltip />

        <!-- 来电列集 -->
        <template v-if="mode === 'phone'">
          <el-table-column prop="title" label="标题" min-width="200" show-overflow-tooltip />
          <el-table-column label="来电号码" width="130">
            <template #default="{ row }">{{ phoneOf(row) || '—' }}</template>
          </el-table-column>
          <el-table-column label="通话结果" width="100" align="center">
            <template #default="{ row }">
              <el-tag :type="resultTagType(row)" size="small">{{ resultLabel(row) }}</el-tag>
            </template>
          </el-table-column>
          <el-table-column label="时长" width="80" align="center">
            <template #default="{ row }">{{ durationText(row) }}</template>
          </el-table-column>
          <el-table-column label="录音" width="80" align="center">
            <template #default="{ row }">
              <el-button v-if="recordingOf(row)" link type="primary" :loading="playingId === row.id" @click="playRecording(row)">播放</el-button>
              <span v-else>—</span>
            </template>
          </el-table-column>
        </template>

        <!-- 单据告警列集（字段取自 payload；修改记录点"打开"弹窗，字段级明细见 notify_bill_modlog） -->
        <template v-if="mode === 'bill'">
          <el-table-column label="单据号" width="170" show-overflow-tooltip>
            <template #default="{ row }">{{ billOf(row).billCode || '—' }}</template>
          </el-table-column>
          <el-table-column label="客户" min-width="150" show-overflow-tooltip>
            <template #default="{ row }">{{ billOf(row).cusName || '—' }}</template>
          </el-table-column>
          <el-table-column label="业务员" width="100">
            <template #default="{ row }">{{ billOf(row).salesman || '—' }}</template>
          </el-table-column>
          <el-table-column label="修改人" width="100">
            <template #default="{ row }">{{ billOf(row).modifier || '—' }}</template>
          </el-table-column>
          <el-table-column label="修改简述" min-width="260" show-overflow-tooltip>
            <template #default="{ row }">{{ billOf(row).modsSummary || '—' }}</template>
          </el-table-column>
          <el-table-column label="修改时间" width="155">
            <template #default="{ row }">{{ formatDateTime(billOf(row).modifyTime) }}</template>
          </el-table-column>
          <el-table-column label="打印时间" width="155">
            <template #default="{ row }">{{ formatDateTime(billOf(row).printTime) }}</template>
          </el-table-column>
        </template>

        <el-table-column prop="createdAt" label="时间" width="160">
          <template #default="{ row }">{{ formatTime(row.createdAt) }}</template>
        </el-table-column>
        <el-table-column label="送达状态" min-width="220">
          <template #default="{ row }">
            <el-tag v-if="row.hasUnconfirmed" type="warning" size="small" class="status-tag">未全部确认</el-tag>
            <span class="delivery-summary">{{ row.deliverySummary || '无投递记录' }}</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="90" align="center">
          <template #default="{ row }">
            <el-button
              v-if="isBillRow(row) || row.clickUrl"
              link
              type="primary"
              @click="isBillRow(row) ? openModDialog(row) : openUrl(row)"
            >打开</el-button>
          </template>
        </el-table-column>
      </el-table>

      <!-- 单据修改记录对话框（功能二：该单全部字段级修改记录，按单据聚合） -->
      <el-dialog v-model="modDlg.visible" :title="'修改记录：' + modDlg.code" width="760px" @closed="modDlg.items = []">
        <el-table v-loading="modDlg.loading" :data="modDlg.items" border stripe size="small" max-height="420">
          <el-table-column label="修改时间" width="155">
            <template #default="{ row }">{{ formatDateTime(row.modTime) }}</template>
          </el-table-column>
          <el-table-column label="修改人" width="100">
            <template #default="{ row }">{{ row.modifier || '—' }}</template>
          </el-table-column>
          <el-table-column prop="label" label="字段" width="190" show-overflow-tooltip />
          <el-table-column label="旧值" min-width="130" show-overflow-tooltip>
            <template #default="{ row }">{{ row.oldValue || '(空)' }}</template>
          </el-table-column>
          <el-table-column label="新值" min-width="130" show-overflow-tooltip>
            <template #default="{ row }">{{ row.newValue || '(空)' }}</template>
          </el-table-column>
        </el-table>
        <el-empty v-if="!modDlg.loading && modDlg.items.length === 0" description="暂无修改记录" :image-size="60" />
        <template #footer>
          <el-button @click="modDlg.visible = false">关闭</el-button>
          <el-button v-if="modDlg.clickUrl" type="primary" @click="openModBill()">查看单据</el-button>
        </template>
      </el-dialog>

      <!-- 录音播放对话框（blob 拉取携带 JWT，避免 audio 标签无法带鉴权头） -->
      <el-dialog v-model="player.visible" title="通话录音" width="420px" @closed="closePlayer">
        <div v-if="player.loading" v-loading="true" class="player-loading" />
        <template v-else>
          <audio v-if="player.url" :src="player.url" controls autoplay class="player-audio" />
          <el-empty v-else description="录音加载失败" :image-size="50" />
        </template>
      </el-dialog>

      <!-- 分页 -->
      <el-pagination
        v-model:current-page="page"
        v-model:page-size="pageSize"
        :total="total"
        :page-sizes="[20, 50, 100]"
        layout="total, sizes, prev, pager, next"
        class="pager"
        @current-change="doQuery()"
        @size-change="doQuery(1)"
      />
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import { ElMessage } from 'element-plus'
import { Search } from '@element-plus/icons-vue'
import { useAuthStore } from '@/stores/auth'
import { listNotifyEvents, listBillMods, type NotifyEventLogItem, type BillModLogItem } from '@/api/notifyAdmin'

// embedded=true：作为消息中心 Tab 内嵌（隐藏页头卡片标题）
defineProps<{ embedded?: boolean }>()

const loading = ref(false)
const items = ref<NotifyEventLogItem[]>([])
const total = ref(0)
const page = ref(1)
const pageSize = ref(20)
const filter = reactive({ type: '', status: '', phone: '', code: '' })

// 功能维度切换（全部 / 来电 / 单据告警）——两个功能的消息分开显示
const FEATURE_TYPES: Record<string, string[]> = {
  phone: ['phone.ring', 'phone.answered', 'phone.outbound'],
  bill: ['erp.bill.modified-after-print']
}
const feature = ref('')
// 列表模式：all（通用列）/ phone（通话列集）/ bill（单据列集）
const mode = computed(() => feature.value || 'all')

function onFeatureChange() {
  // 功能与事件类型互斥时清空类型，避免条件矛盾出空结果
  if (feature.value && filter.type && !(FEATURE_TYPES[feature.value] ?? []).includes(filter.type)) {
    filter.type = ''
  }
  // 筛选条件与功能互斥：隐藏输入框的残留值会产生矛盾条件（bill 不带来电号码，phone 不带单据号）
  if (feature.value === 'bill') filter.phone = ''
  if (feature.value === 'phone') filter.code = ''
  doQuery(1)
}

function typeLabel(t: string) {
  if (t === 'phone.ring') return '来电'
  if (t === 'phone.answered') return '接通'
  if (t === 'phone.outbound') return '外呼'
  return t === 'erp.bill.modified-after-print' ? '打印后修改' : t
}
function typeTagType(t: string) {
  return t === 'erp.bill.modified-after-print' ? 'danger' : 'info'
}
function phoneOf(row: NotifyEventLogItem) {
  try {
    return row.payload ? (JSON.parse(row.payload) as { phone?: string }).phone ?? null : null
  } catch {
    return null
  }
}
function formatTime(v: string) {
  return v ? new Date(v).toLocaleString('zh-CN', { hour12: false }) : '-'
}
function formatDateTime(v?: string | null) {
  return v ? new Date(v).toLocaleString('zh-CN', { hour12: false }) : '—'
}

// ---------- 单据告警 payload ----------
interface BillPayload {
  billCode?: string
  cusName?: string
  deptName?: string
  salesman?: string
  modifier?: string
  modifyTime?: string
  printTime?: string
  modsSummary?: string
}

function billOf(row: NotifyEventLogItem): BillPayload {
  try {
    return row.payload ? (JSON.parse(row.payload) as BillPayload) : {}
  } catch {
    return {}
  }
}

function isBillRow(row: NotifyEventLogItem) {
  return row.type === 'erp.bill.modified-after-print'
}

// ---------- 单据修改记录对话框 ----------
const modDlg = reactive({ visible: false, loading: false, code: '', clickUrl: '', items: [] as BillModLogItem[] })

async function openModDialog(row: NotifyEventLogItem) {
  const bill = billOf(row)
  modDlg.code = bill.billCode || ''
  modDlg.clickUrl = row.clickUrl || ''
  modDlg.visible = true
  modDlg.loading = true
  try {
    const res = await listBillMods(modDlg.code)
    modDlg.items = res.data?.items ?? []
  } catch {
    modDlg.items = []
  } finally {
    modDlg.loading = false
  }
}

function openModBill() {
  if (modDlg.clickUrl) window.open(modDlg.clickUrl, '_blank')
}
function openUrl(row: NotifyEventLogItem) {
  if (row.clickUrl) window.open(row.clickUrl, '_blank')
}

// ---------- 通话结果 / 时长 / 录音 ----------
interface CallPayload {
  result?: string
  duration?: number
  recording?: string
}

function payloadOf(row: NotifyEventLogItem): CallPayload {
  try {
    return row.payload ? (JSON.parse(row.payload) as CallPayload) : {}
  } catch {
    return {}
  }
}

function resultLabel(row: NotifyEventLogItem) {
  const r = payloadOf(row).result
  if (r === 'answered') return '已接'
  if (r === 'in-call') return '通话中'
  if (r === 'missed') return '未接'
  return '振铃中'
}

function resultTagType(row: NotifyEventLogItem) {
  const r = payloadOf(row).result
  if (r === 'answered') return 'success'
  if (r === 'in-call') return 'warning'
  if (r === 'missed') return 'danger'
  return 'info'
}

function durationText(row: NotifyEventLogItem) {
  const d = payloadOf(row).duration
  if (d == null || d < 0) return '—'
  const m = Math.floor(d / 60)
  const s = d % 60
  return m > 0 ? `${m}分${s}秒` : `${s}秒`
}

function recordingOf(row: NotifyEventLogItem) {
  return payloadOf(row).recording
}

// 录音播放：blob 拉取（fetch 手动带 JWT——audio 标签无法带鉴权头）
const player = reactive({ visible: false, loading: false, url: '' })
const playingId = ref<number | null>(null)

async function playRecording(row: NotifyEventLogItem) {
  playingId.value = row.id
  player.loading = true
  player.visible = true
  try {
    const authStore = useAuthStore()
    const resp = await fetch(`/api/notify/events/recording/${row.id}`, {
      headers: { Authorization: `Bearer ${authStore.token}` }
    })
    if (!resp.ok) throw new Error(`HTTP ${resp.status}`)
    if (player.url) URL.revokeObjectURL(player.url)
    player.url = URL.createObjectURL(await resp.blob())
  } catch {
    player.url = ''
    ElMessage.error('录音加载失败')
  } finally {
    player.loading = false
    playingId.value = null
  }
}

function closePlayer() {
  if (player.url) {
    URL.revokeObjectURL(player.url)
    player.url = ''
  }
}

async function doQuery(targetPage?: number) {
  if (targetPage) page.value = targetPage
  loading.value = true
  try {
    const res = await listNotifyEvents({
      type: filter.type || undefined,
      status: filter.status || undefined,
      phone: filter.phone.trim() || undefined,
      billCode: filter.code.trim() || undefined,
      feature: feature.value || undefined,
      page: page.value,
      pageSize: pageSize.value
    })
    items.value = res.data?.items ?? []
    total.value = res.data?.total ?? 0
  } catch {
    // error handled by interceptor
  } finally {
    loading.value = false
  }
}

function resetFilter() {
  feature.value = ''
  filter.type = ''
  filter.status = ''
  filter.phone = ''
  filter.code = ''
  doQuery(1)
}

onMounted(() => doQuery(1))
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.header-hint {
  font-size: 13px;
  color: #909399;
}
.toolbar {
  display: flex;
  gap: 10px;
  margin-bottom: 12px;
  flex-wrap: wrap;
}
.status-tag {
  margin-right: 6px;
}
.delivery-summary {
  font-size: 12px;
  color: #606266;
}
.pager {
  margin-top: 12px;
  justify-content: flex-end;
}
.player-loading {
  min-height: 80px;
}
.player-audio {
  width: 100%;
}
</style>
