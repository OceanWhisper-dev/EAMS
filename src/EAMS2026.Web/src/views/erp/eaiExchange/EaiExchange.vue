<script setup lang="ts">
import { ref, computed, watch, onMounted, onUnmounted, nextTick } from 'vue'
import { ElMessage } from 'element-plus'
import { eaiExchangeApi, type EaiVouchInfo, type EaiVouchNodeInfo } from '@/api/eaiExchange'
import { PERM } from '@/permissions'
import { useAuthStore } from '@/stores/auth'
import EaiFilterPanel from './EaiFilterPanel.vue'
import EaiReplacePanel from './EaiReplacePanel.vue'
import EaiQueryTestPanel from './EaiQueryTestPanel.vue'
import EaiImportTestPanel from './EaiImportTestPanel.vue'
import EaiLogPanel from './EaiLogPanel.vue'

/**
 * U8 EAI 数据交换工作台（Web 化迁移自 WinForms 工具 EAIExchange_0.3）
 * 组合面：账套/单据选择（UFMeta 元数据驱动）+ 5 功能区 Tab 编排；
 * 区间数据流：查询测试/日志 → send-to-import 事件 → 导入测试区带入 XML。
 */
defineOptions({ name: 'EaiExchange' })

const auth = useAuthStore()
// 配置/查询/导入三个分区的显隐走按钮级权限码；执行按钮在各面板内用 v-permission 控制
const canConfig = computed(() => auth.hasPermission(PERM['erp_eai:config']))

// ==================== 账套 / 单据 ====================
const senderAccounts = ref<string[]>([])
const accId = ref('')
const vouchs = ref<EaiVouchInfo[]>([])
const vouchName = ref('')
const nodes = ref<EaiVouchNodeInfo[]>([])
const loadingMeta = ref(false)

const currentVouch = computed(() => vouchs.value.find(v => v.vouchName === vouchName.value))

async function loadSenderAccounts() {
  try {
    const res = await eaiExchangeApi.getSenderAccounts()
    senderAccounts.value = res.data ?? []
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取 EAI 账套失败')
  }
}

async function loadVouchs() {
  vouchs.value = []
  vouchName.value = ''
  nodes.value = []
  if (!accId.value) return
  loadingMeta.value = true
  try {
    const res = await eaiExchangeApi.getVouchs(accId.value)
    vouchs.value = res.data ?? []
    if (vouchs.value.length === 0) ElMessage.warning(`账套 ${accId.value} 的 EAI 目录为空`)
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取 EAI 单据目录失败')
  } finally {
    loadingMeta.value = false
  }
}

async function loadNodes() {
  nodes.value = []
  if (!accId.value || !vouchName.value) return
  try {
    const res = await eaiExchangeApi.getNodes(accId.value, vouchName.value)
    nodes.value = res.data ?? []
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取单据节点映射失败')
  }
}

watch(accId, () => { void loadVouchs() })
watch(vouchName, () => { void loadNodes() })

onMounted(async () => {
  await loadSenderAccounts()
  if (senderAccounts.value.length > 0) accId.value = senderAccounts.value[0]
  else ElMessage.warning('EAI_SenderAccount 无外部账套，请检查 U8 数据源配置')
})

// ==================== 滚动置顶提示（meta-card 滚出视口后，窗口右上角悬浮 账套/单据 只读文字） ====================
const rootRef = ref<HTMLElement | null>(null)
const floating = ref(false)
/** 悬浮条距窗口顶部 = 滚动容器（el-main）顶边 + 4px，落在标签栏下方 */
const pillTop = ref(96)
let pillObserver: IntersectionObserver | null = null

onMounted(async () => {
  await nextTick()
  const cardEl = rootRef.value?.querySelector<HTMLElement>('.meta-card')
  if (!cardEl) return
  // 向上寻找滚动容器（el-main，overflowY 为 auto/scroll）
  let parent = cardEl.parentElement
  while (parent && parent !== document.body) {
    const oy = getComputedStyle(parent).overflowY
    if (oy === 'auto' || oy === 'scroll') break
    parent = parent.parentElement
  }
  if (!parent || parent === document.body) return
  pillTop.value = parent.getBoundingClientRect().top + 4
  pillObserver = new IntersectionObserver(entries => {
    floating.value = !entries[0].isIntersecting
  }, { root: parent, threshold: 0 })
  pillObserver.observe(cardEl)
})

onUnmounted(() => {
  pillObserver?.disconnect()
  pillObserver = null
})

// ==================== Tab 编排 + 跨区传递 ====================
const activeTab = ref('filters')
const importXml = ref('')
/** 每次带入自增：即使 XML 与上次相同也强制触发导入面板刷新 */
const importSeq = ref(0)

/** 查询测试/日志区把 XML 带入导入测试区（对齐旧工具 log2Import/GetLast） */
function sendToImport(xml: string) {
  importXml.value = xml
  importSeq.value++
  activeTab.value = 'import'
}
</script>

<template>
  <div ref="rootRef" class="eai-exchange">
    <el-card shadow="never" class="meta-card">
      <div class="meta-bar">
        <span class="meta-label">EAI 账套</span>
        <el-select v-model="accId" placeholder="选择账套" style="width: 160px" :loading="loadingMeta">
          <el-option v-for="a in senderAccounts" :key="a" :label="a" :value="a" />
        </el-select>
        <span class="meta-label">单据</span>
        <el-select v-model="vouchName" placeholder="选择单据" style="width: 260px" :disabled="!accId">
          <el-option
            v-for="v in vouchs"
            :key="v.vouchName"
            :label="v.vouchDisplay ? `${v.vouchDisplay}（${v.vouchName}）` : v.vouchName"
            :value="v.vouchName"
          />
        </el-select>
        <span v-if="currentVouch" class="vouch-family">{{ currentVouch.vouchFamily }}</span>
      </div>
    </el-card>

    <!-- 滚动置顶提示：meta-card 滚出视口后，窗口右上角（标签栏下方）悬浮只读文字，无外框、不占内容流；滚回顶部隐藏 -->
    <Teleport to="body">
      <div v-show="floating" class="eai-floating-pill" :style="{ top: pillTop + 'px' }">
        账套：{{ accId || '—' }} / 单据：{{ currentVouch?.vouchDisplay || vouchName || '—' }}
      </div>
    </Teleport>

    <el-card shadow="never" class="content-card">
      <el-tabs v-model="activeTab">
        <el-tab-pane v-if="canConfig" label="查询条件" name="filters" lazy>
          <EaiFilterPanel :acc-id="accId" :vouch-name="vouchName" :nodes="nodes" :editable="canConfig" />
        </el-tab-pane>
        <el-tab-pane v-if="canConfig" label="值替换" name="replaces" lazy>
          <EaiReplacePanel :acc-id="accId" :vouch-name="vouchName" :nodes="nodes" :editable="canConfig" />
        </el-tab-pane>
        <el-tab-pane label="查询测试" name="query" lazy>
          <EaiQueryTestPanel
            :acc-id="accId"
            :vouch-name="vouchName"
            @send-to-import="sendToImport"
          />
        </el-tab-pane>
        <el-tab-pane label="导入测试" name="import" lazy>
          <EaiImportTestPanel
            :acc-id="accId"
            :vouch-name="vouchName"
            :sender-accounts="senderAccounts"
            :xml="importXml"
            :xml-seq="importSeq"
          />
        </el-tab-pane>
        <el-tab-pane label="交换日志" name="logs" lazy>
          <EaiLogPanel @send-to-import="sendToImport" />
        </el-tab-pane>
      </el-tabs>
    </el-card>
  </div>
</template>

<style scoped>
.eai-exchange {
  padding: 10px;
}
.meta-card {
  margin-bottom: 10px;
}
/* 窗口右上角悬浮只读文字（Teleport 到 body）：无外框无底色，白色描边阴影保证与底层内容重叠时可读；
   不占内容流，不遮挡标签页与页面控件；pointer-events 穿透，不挡鼠标 */
.eai-floating-pill {
  position: fixed;
  right: 16px;
  z-index: 1500;
  font-size: 12px;
  font-weight: 600;
  color: #303133;
  white-space: nowrap;
  text-shadow: 0 0 3px #fff, 0 0 3px #fff, 0 0 3px #fff;
  pointer-events: none;
}
.meta-bar {
  display: flex;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.meta-label {
  font-size: 13px;
  font-weight: 500;
}
.vouch-family {
  font-size: 12px;
  color: #909399;
}
.content-card :deep(.el-tabs__content) {
  overflow: auto;
}
</style>
