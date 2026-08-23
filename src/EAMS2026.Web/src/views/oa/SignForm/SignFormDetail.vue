<template>
  <div class="sign-form-detail" v-loading="loading">
    <!-- 顶部操作栏 -->
    <el-card shadow="never" class="detail-header-card">
      <div class="header-row">
        <div class="header-info">
          <h2>{{ detail?.title || '签呈详情' }}</h2>
          <div class="meta">
            <el-tag :type="statusTag" size="small">{{ statusLabel }}</el-tag>
            <span class="sep">|</span>
            <span>单号：{{ detail?.formNo }}</span>
            <span class="sep">|</span>
            <span>提案人：{{ detail?.proposerName }}</span>
            <span class="sep">|</span>
            <span>创建时间：{{ fmt(detail?.createdAt) }}</span>
          </div>
        </div>
        <div class="header-actions">
          <el-button v-if="detail?.status === 'Draft' && authStore.hasPermission(PERM['oa-signform:create'])" type="primary" @click="handleSubmit">提交审批</el-button>
          <el-button v-if="detail?.status === 'Draft' && authStore.hasPermission(PERM['oa-signform:create'])" @click="goEdit">编辑</el-button>
          <el-button v-if="detail?.status === 'Pending' && authStore.hasPermission(PERM['oa-signform:approve'])" type="success"
            @click="approveDialogVisible = true">审批通过</el-button>
          <el-button v-if="detail?.status === 'Pending' && authStore.hasPermission(PERM['oa-signform:approve'])" type="danger"
            @click="rejectDialogVisible = true">驳回</el-button>
          <el-button v-if="detail?.status === 'Pending' && authStore.hasPermission(PERM['oa-signform:create'])" @click="handleWithdraw">撤回</el-button>
          <el-button v-if="authStore.hasPermission(PERM['oa-signform:view'])" type="primary" @click="openPrintDialog">🖨️ 打印</el-button>
          <el-button v-if="authStore.hasPermission(PERM['oa-signform:view'])" @click="openPrintLog">📋 打印记录</el-button>
        </div>
      </div>
    </el-card>

    <!-- 签呈内容 — DEMO 布局只读展示 -->
    <el-card shadow="never" class="demo-body-card">
      <DynamicFormRenderer
        v-model="contentData"
        :template-code="detail?.templateCode || 'basic'"
        :readonly="true"
      />
    </el-card>

    <!-- 审批流记录 -->
    <el-card shadow="never" class="detail-body-card">
      <template #header><span>审批记录</span></template>
      <el-timeline v-if="detail?.flowRecords && detail.flowRecords.length > 0">
        <el-timeline-item v-for="f in detail!.flowRecords" :key="f.id" :timestamp="fmt(f.operatedAt)"
          :type="flowItemType(f.action)">
          <div>
            <strong>{{ f.userName }}</strong>
            <el-tag size="small" style="margin-left:8px">{{ flowActionLabel(f) }}</el-tag>
            <p v-if="f.comment" class="comment">{{ f.comment }}</p>
          </div>
        </el-timeline-item>
      </el-timeline>
      <span v-else class="muted">暂无审批记录</span>
    </el-card>

    <!-- 审批附件 -->
    <el-card shadow="never" class="detail-body-card">
      <template #header><span>审批附件</span></template>
      <div v-if="attachments.length === 0" class="muted">暂无附件</div>
      <div v-for="att in attachments" :key="att.id" class="attach-item">
        <el-icon><Document /></el-icon>
        <a href="#" @click.prevent="handleDownload(att)" class="attach-link">{{ att.fileName }}</a>
        <span class="attach-meta">({{ (att.fileSize / 1024).toFixed(1) }}KB)</span>
      </div>
    </el-card>

    <!-- ===== 弹窗 ===== -->
    <el-dialog v-model="approveDialogVisible" title="审批通过" width="500px">
      <el-form>
        <el-form-item label="审批意见">
          <el-input v-model="approveForm.comment" type="textarea" :rows="3" />
        </el-form-item>
        <el-form-item label="签字人">
          <el-input v-model="approveForm.signatory" placeholder="签字人姓名" />
        </el-form-item>
        <el-form-item label="附件（图片/PDF）">
          <el-upload ref="approveUploadRef" :auto-upload="false" :file-list="approveFiles" multiple accept="image/*,.pdf"
            :on-change="(f: UploadFile) => { if (f.raw) approveFiles.push(f.raw) }" :on-remove="(f: UploadFile) => { if (f.raw) { const i = approveFiles.indexOf(f.raw); if(i>-1) approveFiles.splice(i,1) } }">
            <el-button size="small" type="primary">选择文件</el-button>
            <template #tip><div style="font-size:12px;color:#999">可上传图片或PDF，单个最大20MB</div></template>
          </el-upload>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="approveDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleApprove" :loading="processing">确认通过</el-button>
      </template>
    </el-dialog>

    <el-dialog v-model="rejectDialogVisible" title="驳回签呈" width="500px">
      <el-form>
        <el-form-item label="驳回原因" required>
          <el-input v-model="rejectForm.comment" type="textarea" :rows="3" placeholder="请填写驳回原因" />
        </el-form-item>
        <el-form-item label="附件（图片/PDF）">
          <el-upload ref="rejectUploadRef" :auto-upload="false" :file-list="rejectFiles" multiple accept="image/*,.pdf"
            :on-change="(f: UploadFile) => { if (f.raw) rejectFiles.push(f.raw) }" :on-remove="(f: UploadFile) => { if (f.raw) { const i = rejectFiles.indexOf(f.raw); if(i>-1) rejectFiles.splice(i,1) } }">
            <el-button size="small" type="primary">选择文件</el-button>
            <template #tip><div style="font-size:12px;color:#999">可上传图片或PDF，单个最大20MB</div></template>
          </el-upload>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="rejectDialogVisible = false">取消</el-button>
        <el-button type="danger" @click="handleReject" :loading="processing">确认驳回</el-button>
      </template>
    </el-dialog>

    <!-- 打印模板选择 -->
    <el-dialog v-model="printDialogVisible" title="选择打印模板" width="500px">
      <el-radio-group v-model="selectedPrintTplId" class="print-tpl-list">
        <el-radio v-for="t in printTemplates" :key="t.id" :value="t.id" style="display:flex;margin-bottom:8px">
          <div><strong>{{ t.templateName }}</strong><el-tag v-if="t.isDefault" size="small" type="success" style="margin-left:8px">默认</el-tag></div>
        </el-radio>
      </el-radio-group>
      <div v-if="printTemplates.length === 0" style="text-align:center;color:#999;padding:20px 0">暂无可用打印模板</div>
      <template #footer>
        <el-button @click="printDialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handlePrintPreview" :disabled="!selectedPrintTplId">预览并打印</el-button>
      </template>
    </el-dialog>

    <!-- A4 预览 -->
    <el-dialog v-model="previewVisible" title="打印预览" fullscreen top="0">
      <iframe :srcdoc="previewHtml" sandbox="" style="width:100%;height:calc(100vh - 100px);border:none"></iframe>
      <template #footer>
        <el-button @click="previewVisible = false">关闭</el-button>
        <el-button type="primary" @click="doPrint">🖨️ 打印</el-button>
      </template>
    </el-dialog>

    <!-- 打印日志 -->
    <el-dialog v-model="logVisible" title="打印记录" width="500px">
      <el-table :data="printLogs" size="small" stripe style="width:100%">
        <el-table-column prop="templateName" label="模板" />
        <el-table-column prop="printedByName" label="打印人" width="100" />
        <el-table-column prop="printedAt" label="时间" width="170"><template #default="{row}">{{fmt(row.printedAt)}}</template></el-table-column>
      </el-table>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import type { UploadFile } from 'element-plus'
import { signFormApi, attachmentApi, type SignFormDetailDto, type AttachmentItem } from '@/api/signForm'
import { useAuthStore } from '@/stores/auth'
import { Document } from '@element-plus/icons-vue'
import DynamicFormRenderer from './components/DynamicFormRenderer.vue'
import { PERM } from '@/permissions'
import { sanitizeContentData, sanitizePrintHtml } from '@/utils/sanitize'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()
const loading = ref(false)
const processing = ref(false)
const detail = ref<SignFormDetailDto | null>(null)
const contentData = ref<Record<string, any>>({})
const attachments = ref<AttachmentItem[]>([])

// 打印相关
const printDialogVisible = ref(false)
const printTemplates = ref<any[]>([])
const selectedPrintTplId = ref<number>(0)
const previewVisible = ref(false)
const previewHtml = ref('')
const logVisible = ref(false)
const printLogs = ref<any[]>([])

// 弹窗
const approveDialogVisible = ref(false)
const rejectDialogVisible = ref(false)

const approveForm = ref({ comment: '', signatory: '' })
const rejectForm = ref({ comment: '' })

// 审批附件上传
const approveFiles = ref<File[]>([])
const rejectFiles = ref<File[]>([])
const approveUploadRef = ref<any>(null)
const rejectUploadRef = ref<any>(null)

async function uploadAttachments(signFormId: number, files: File[]) {
  for (const file of files) {
    try {
      await attachmentApi.upload(signFormId, file)
    } catch { /* 单个文件上传失败不影响其他 */ }
  }
}

async function handleDownload(att: AttachmentItem) {
  try {
    const blob = await attachmentApi.downloadBlob(att.id)
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = att.fileName
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    URL.revokeObjectURL(url)
  } catch { ElMessage.error('下载失败') }
}

const statusLabel = computed(() => {
  const map: Record<string, string> = { Draft: '草稿', Pending: '待审批', Approved: '已审批', Rejected: '已驳回' }
  return map[detail.value?.status || ''] || detail.value?.status || ''
})

const statusTag = computed(() => {
  const map: Record<string, string> = { Draft: 'info', Pending: 'warning', Approved: 'success', Rejected: 'danger' }
  return map[detail.value?.status || ''] || 'info'
})

function fmt(d: string | null | undefined) {
  if (!d) return '-'
  return d.slice(0, 16).replace('T', ' ')
}

function flowActionLabel(f: any) {
  const map: Record<string, string> = {
    submit: '提交审批', approve: '审批通过', reject: '驳回',
    withdraw: '撤回', manual_approve: '纸质录入'
  }
  return map[f.action] || f.action
}

function flowItemType(action: string) {
  if (action === 'approve' || action === 'manual_approve') return 'primary'
  if (action === 'reject') return 'danger'
  return 'info'
}

async function loadDetail() {
  const id = Number(route.params.id)
  if (!id || isNaN(id)) return
  loading.value = true
  try {
    const res = await signFormApi.getDetail(id)
    detail.value = res.data ?? null
    contentData.value = (sanitizeContentData(JSON.parse(detail.value?.contentData || '{}')) ?? {}) as Record<string, any>
    // 使用 DB 中真实的公司编码，覆盖 contentData 中的占位值
    if (detail.value?.companyCode) {
      contentData.value.companyCode = detail.value.companyCode
    }
    // 加载审批附件列表
    const attRes = await attachmentApi.list(id)
    attachments.value = attRes.data || []
  } catch { /* ignore */ }
  finally { loading.value = false }
}

function goEdit() {
  router.push(`/oa/sign-forms/${detail.value!.id}/edit`)
}

async function handleSubmit() {
  try {
    await signFormApi.submit(detail.value!.id)
    ElMessage.success('签呈已提交审批')
    loadDetail()
  } catch { /* ignore */ }
}

async function handleApprove() {
  processing.value = true
  try {
    await signFormApi.approve(detail.value!.id, approveForm.value)
    // 上传审批附件
    if (approveFiles.value.length > 0) {
      await uploadAttachments(detail.value!.id, approveFiles.value)
    }
    ElMessage.success('签呈已审批通过')
    approveDialogVisible.value = false
    approveForm.value = { comment: '', signatory: '' }
    approveFiles.value = []
    loadDetail()
  } catch { /* ignore */ }
  finally { processing.value = false }
}

async function handleReject() {
  if (!rejectForm.value.comment) {
    ElMessage.warning('请填写驳回原因')
    return
  }
  processing.value = true
  try {
    await signFormApi.reject(detail.value!.id, rejectForm.value)
    // 上传审批附件
    if (rejectFiles.value.length > 0) {
      await uploadAttachments(detail.value!.id, rejectFiles.value)
    }
    ElMessage.success('签呈已驳回')
    rejectDialogVisible.value = false
    rejectForm.value = { comment: '' }
    rejectFiles.value = []
    loadDetail()
  } catch { /* ignore */ }
  finally { processing.value = false }
}

async function handleWithdraw() {
  try {
    await ElMessageBox.confirm('确定撤回该签呈？撤回后将回到草稿状态。', '确认撤回')
    await signFormApi.withdraw(detail.value!.id)
    ElMessage.success('签呈已撤回')
    loadDetail()
  } catch { /* ignore */ }
}

// ===== 打印流程 =====
async function openPrintDialog() {
  if (!detail.value) return
  try {
    const res = await signFormApi.getPrintTemplates(detail.value.templateCode)
    printTemplates.value = res.data || []
    const def = printTemplates.value.find((t: any) => t.isDefault)
    selectedPrintTplId.value = def?.id || printTemplates.value[0]?.id || 0
    printDialogVisible.value = true
  } catch { printTemplates.value = []; printDialogVisible.value = true }
}

async function handlePrintPreview() {
  if (!detail.value || !selectedPrintTplId.value) return
  try {
    const res = await signFormApi.renderPrintPreview(selectedPrintTplId.value, detail.value.id)
    // 打印预览接口可能直接返回 HTML 字符串，也可能返回 { success, data } 包装，混合返回类型需运行时判断，as any 为混合类型适配，暂不处理
    previewHtml.value = typeof res === 'string' ? res : (res as any)?.data || ''
    previewVisible.value = true
  } catch { ElMessage.warning('预览生成失败') }
}

async function doPrint() {
  if (!detail.value || !selectedPrintTplId.value) return
  try {
    await signFormApi.logPrint(selectedPrintTplId.value, detail.value.id)
    const w = window.open('', '_blank')
    if (!w) { ElMessage.warning('请允许弹出窗口'); return }
    // XSS 防御：打印预览 HTML 由后端返回（含富文本内容），写入新窗口前必须净化。
    // 【防回归警告】此处必须用打印专用 sanitizePrintHtml，禁止改回 sanitizeHtml：
    // 展示白名单不含 style/link 标签与 class/style 属性，会剥离打印模板全部样式，
    // 曾导致浏览器打印预览样式全无。安全底线（script/iframe/on*/危险协议）二者一致。
    w.document.write(sanitizePrintHtml(previewHtml.value))
    w.document.close()
    w.focus()
    setTimeout(() => { w.print() }, 300)
  } catch { /* ignore */ }
}

async function openPrintLog() {
  if (!detail.value) return
  try {
    const res = await signFormApi.getPrintLogs(detail.value.id)
    printLogs.value = res.data || []
    logVisible.value = true
  } catch { printLogs.value = []; logVisible.value = true }
}

onMounted(() => loadDetail())

// 路由参数变化时重新加载（从一条签呈切换到另一条）
watch(() => route.params.id, () => {
  // 防回归：MainLayout keep-alive 会缓存本组件实例，其 watch 监听全局 route.params.id；
  // 跳转到其它带 :id 参数的路由（如报表查看 erp/reports/view/:id）时会被误触发，
  // 曾导致用报表 id 请求签呈详情接口报 400「签呈不存在」。仅当停留在签呈详情页才加载。
  if (route.name !== 'SignFormDetail') return
  loadDetail()
})
</script>

<style scoped>
.detail-header-card {
  margin-bottom: 16px;
}
.header-row {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
}
.header-info h2 {
  margin: 0 0 8px;
  font-size: 18px;
}
.meta {
  font-size: 13px;
  color: #666;
}
.meta .sep {
  margin: 0 8px;
  color: #ccc;
}
.header-actions {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
  justify-content: flex-end;
}
.demo-body-card {
  margin-bottom: 16px;
}
.detail-body-card {
  margin-bottom: 16px;
}
.muted {
  color: #999;
}
.comment {
  margin: 4px 0 0;
  font-size: 13px;
  color: #666;
}
.attach-item {
  display: flex;
  align-items: center;
  gap: 6px;
  padding: 6px 0;
  border-bottom: 1px solid #f0f0f0;
}
.attach-item:last-child { border-bottom: none; }
.attach-link {
  color: #409eff;
  text-decoration: none;
  font-size: 14px;
}
.attach-link:hover { text-decoration: underline; }
.attach-meta {
  font-size: 12px;
  color: #999;
}
</style>
