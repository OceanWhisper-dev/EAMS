<template>
  <div class="sign-form-edit">
    <el-card shadow="never">
      <template #header>
        <div class="edit-header">
          <span>{{ isEdit ? '编辑签呈' : '新建签呈' }}</span>
        </div>
      </template>

      <div v-loading="loading" class="edit-body">
        <!-- 由 DynamicFormRenderer 渲染完整的 DEMO 布局 + 字段，规则由模板配置驱动 -->
        <DynamicFormRenderer
          ref="rendererRef"
          v-model="contentData"
          :template-code="form.templateCode || 'basic'"
          @customer-ref="showCustomerPicker"
          @customer-enter="handleRefEnter"
        />
      </div>

      <!-- 底部操作栏 -->
      <div class="form-actions">
        <el-button type="primary" @click="handleSave" :loading="saving">
          {{ isEdit ? '保存修改' : '保存草稿' }}
        </el-button>
        <el-button @click="handleCancel">取消</el-button>
      </div>
    </el-card>

    <!-- 参照弹窗（客户/商品/单位） -->
    <el-dialog v-model="refPickerVisible" :title="refDialogTitle" width="600px">
      <el-input v-model="refKeyword" placeholder="输入名称/编码" clearable
        @keyup.enter="handleRefEnter(refKeyword)" style="margin-bottom:12px" />
      <el-table :data="refList" stripe highlight-current-row @row-click="selectRefRow" v-loading="refLoading">
        <el-table-column :prop="refDialogType === 'product' ? 'invCode' : 'cusCode'" label="编码" width="120" />
        <el-table-column :prop="refDialogType === 'product' ? 'invName' : 'cusAbbreviation'" label="名称" min-width="160" />
        <el-table-column :prop="refDialogType === 'product' ? 'invName' : 'cusName'" label="全称" min-width="160" v-if="refDialogType !== 'product'" />
        <el-table-column prop="cusRegion" label="地区" width="100" v-if="refDialogType === 'customer'" />
        <el-table-column prop="invStd" label="规格" width="120" v-if="refDialogType === 'product'" />
        <el-table-column prop="comUnitName" label="单位" width="80" v-if="refDialogType === 'product'" />
      </el-table>
      <template #footer>
        <el-button @click="refPickerVisible = false">关闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
// R6 修复：显式声明组件名，保证 keep-alive include 按组件名匹配稳定
// （SignFormCreate 与 SignFormEdit 两个路由共用本组件，文件名推断名不可依赖）
defineOptions({ name: 'SignFormEdit' })
import { ref, reactive, watch, onMounted, computed } from 'vue'
import { useRouter, useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import { signFormApi } from '@/api/signForm'
import { useAuthStore } from '@/stores/auth'
import DynamicFormRenderer from './components/DynamicFormRenderer.vue'
import { sanitizeContentData } from '@/utils/sanitize'

const router = useRouter()
const route = useRoute()
const authStore = useAuthStore()
const isEdit = computed(() => !!route.params.id && route.params.id !== 'create')

const loading = ref(false)
const saving = ref(false)
const rendererRef = ref<InstanceType<typeof DynamicFormRenderer> | null>(null)

// ===== 表单数据 =====
const form = reactive({
  templateCode: '',
  title: '',
  companyCode: '',
  receiver: '',
  attender: '',
  ccList: ''
})

const contentData = ref<Record<string, any>>({
  date: new Date().toISOString().slice(0, 10),
  page: '1',
  brandContinued: '否',
  priceContinued: '否'
})

// ===== 客户参照 =====
const refPickerVisible = ref(false)
const refKeyword = ref('')
const refList = ref<any[]>([])
const refLoading = ref(false)

/** 参照对话框当前类型 */
const refDialogType = ref('customer')
const refDialogTitle = computed(() => {
  const map: Record<string, string> = { customer: '客户参照', product: '商品参照', unit: '单位参照' }
  return map[refDialogType.value] || '参照'
})

function generateCompanyCode() {
  const att = contentData.value.attender || form.attender || '未知'
  const region = (contentData.value.customerRegion || contentData.value.customerInfo || '').includes('济南') ? 'J' : 'W'
  // 使用 contentData 中的日期，如果没有则用今天
  const dateStr = contentData.value.date || new Date().toISOString().slice(0, 10)
  const ds = dateStr.replace(/-/g, '')
  // 保存前用 00 占位，保存后由后端分配真实流水号
  form.companyCode = `${att}${region}${ds}00`
  contentData.value.companyCode = form.companyCode
}

async function searchRef() {
  const kw = refKeyword.value || contentData.value.customerInfo
  if (!kw) return
  refLoading.value = true
  try {
    if (refDialogType.value === 'product' || refDialogType.value === 'unit') {
      const res = await signFormApi.queryProducts(kw, 1, 50)
      refList.value = res.data || []
    } else {
      const res = await signFormApi.queryCustomers(kw)
      refList.value = res.data || []
    }
  } catch (e: any) { console.error('参照数据查询失败:', e) }
  finally { refLoading.value = false }
}

function showCustomerPicker() {
  refDialogType.value = 'customer'
  refKeyword.value = contentData.value.customerInfo || ''
  refPickerVisible.value = true
  if (refKeyword.value) searchRef()
}

async function handleRefEnter(keyword: string) {
  if (!keyword) return
  refKeyword.value = keyword
  refLoading.value = true
  try {
    let list: any[] = []
    if (refDialogType.value === 'product' || refDialogType.value === 'unit') {
      const res = await signFormApi.queryProducts(keyword, 1, 50)
      list = res.data || []
    } else {
      const res = await signFormApi.queryCustomers(keyword)
      list = res.data || []
    }
    if (list.length === 1) {
      selectRefRow(list[0])
    } else if (list.length > 1) {
      refList.value = list
      refPickerVisible.value = true
    }
  } catch (e: any) { console.error('参照查询失败:', e) }
  finally { refLoading.value = false }
}

function selectRefRow(row: any) {
  // 根据对话框类型取正确的显示名称
  const name = refDialogType.value === 'product'
    ? (row.invName || row.invCode || '')
    : (row.cusAbbreviation || row.cusName || row.cusCode || '')
  const region = row.cusRegion || ''
  contentData.value.customerInfo = name
  contentData.value.customerRegion = region
  contentData.value.aboutText = `关于 ${name}(${region}) 政策申请`
  refPickerVisible.value = false
  generateCompanyCode()
}

// ===== 保存 / 加载 =====
function getContinuationJson(type: 'brand' | 'price'): string | undefined {
  const continued = contentData.value[type + 'Continued']
  if (!continued || continued === '否') return undefined
  return JSON.stringify({
    isContinued: true,
    lastPurchaseDate: contentData.value[type + 'LastDate'] || null,
    difference: contentData.value[type + 'Diff'] || ''
  })
}

async function handleSave() {
  // 自动生成标题
  const reason = contentData.value.aboutText || contentData.value.reasonType || ''
  form.title = reason ? `关于 ${reason} 申请` : '签呈申请'

  saving.value = true
  try {
    // 清理 contentData：去掉内部属性（_ 开头），序列化可保存的数据
    const saveData: Record<string, any> = {}
    Object.entries(contentData.value).forEach(([key, val]) => {
      if (key.startsWith('_')) return // 跳过内部属性
      saveData[key] = val
    })

    const payload = {
      templateCode: 'basic',
      title: form.title,
      contentData: JSON.stringify(saveData),
      companyCode: form.companyCode,
      customerInfo: contentData.value.customerInfo || '',
      receiver: contentData.value.receiver || '',
      attender: contentData.value.attender || '',
      ccList: contentData.value.ccList || '',
      brandContinuation: getContinuationJson('brand'),
      priceContinuation: getContinuationJson('price'),
      limitOrderNo: '',
      shippingAddress: '',
      freightPayer: '',
      proposerId: authStore.userId || 0,
      proposerName: authStore.employeeName || ''
    }

    if (isEdit.value) {
      const id = Number(route.params.id)
      // B4 修复：编辑分支与新建分支统一使用 saveData 清洗后的内容，
      // 原编辑分支直接 JSON.stringify(contentData.value) 会把 `_` 前缀内部字段入库
      await signFormApi.update(id, {
        title: form.title,
        contentData: JSON.stringify(saveData),
        companyCode: form.companyCode,
        customerInfo: contentData.value.customerInfo || '',
        receiver: contentData.value.receiver || '',
        attender: contentData.value.attender || '',
        ccList: contentData.value.ccList || '',
        brandContinuation: getContinuationJson('brand'),
        priceContinuation: getContinuationJson('price'),
        limitOrderNo: '',
        shippingAddress: '',
        freightPayer: ''
      })
      ElMessage.success('签呈更新成功')
    } else {
      const result = await signFormApi.create(payload)
      ElMessage.success(`签呈创建成功 (${result.data!.formNo})`)
    }
    router.push('/oa/sign-forms')
  } catch (e: any) {
    console.error('签呈保存失败:', e)
    // C4 修复：request 拦截器已统一弹错，避免重复提示（与详情页等其它页面行为一致）
    if (!e?.handledByInterceptor) {
      ElMessage.error('签呈保存失败: ' + (e.message || '未知错误'))
    }
  }
  finally { saving.value = false }
}

function handleCancel() {
  router.push('/oa/sign-forms')
}

async function loadEditData() {
  const id = Number(route.params.id)
  if (!id || isNaN(id)) return
  loading.value = true
  try {
    const detailRes = await signFormApi.getDetail(id)
    const detail = detailRes.data
    if (!detail) return
    form.templateCode = detail.templateCode
    form.title = detail.title
    form.companyCode = detail.companyCode
    // 与详情页一致：contentData 含富文本字段（reasonDesc 等），编辑加载同样需净化后再渲染（v-html 防御）
    contentData.value = (sanitizeContentData(JSON.parse(detail.contentData || '{}')) ?? {}) as Record<string, any>
    // 使用 DB 中真实的公司编码，覆盖 contentData 中的占位值
    if (detail.companyCode) {
      contentData.value.companyCode = detail.companyCode
    }
  } catch (e: any) { console.error('加载签呈数据失败:', e) }
  finally { loading.value = false }
}

onMounted(async () => {
  resetFormData()
})

// 路由变化时重置表单数据（防止从编辑切到新建时残留旧数据）
watch(() => route.params.id, () => {
  // 防回归：MainLayout keep-alive 会缓存本组件实例（SignFormEdit.vue 同时服务编辑/新建两个路由），
  // 跳转到其它带 :id 参数的路由时会被误触发重置表单。仅当停留在编辑/新建路由才处理。
  if (route.name !== 'SignFormEdit' && route.name !== 'SignFormCreate') return
  resetFormData()
})

// 日期变化时重新生成签呈编码
watch(() => contentData.value?.date, () => {
  generateCompanyCode()
})

function resetFormData() {
  if (isEdit.value) {
    loadEditData()
  } else {
    // 检查是否有复制数据（从全局变量读取，避免 sessionStorage 路由切换丢失）
    // window.__signFormCopyData 为跨页面复制传递的全局扩展，未在 Window 接口声明，as any 为全局扩展适配，暂不处理
    const copyData = (window as any).__signFormCopyData
    ;(window as any).__signFormCopyData = null
    if (copyData) {
      try {
        const copy = copyData
        contentData.value = JSON.parse(copy.contentData || '{}')
        form.templateCode = copy.templateCode || 'basic'
        form.title = copy.title || ''
        form.companyCode = copy.companyCode || ''
        form.receiver = copy.receiver || ''
        form.attender = copy.attender || ''
        form.ccList = copy.ccList || ''
        // 确保 contentData 中也有这些字段（handleSave 从 contentData 读取）
        if (contentData.value.receiver === undefined) contentData.value.receiver = form.receiver
        if (contentData.value.attender === undefined) contentData.value.attender = form.attender
        if (contentData.value.ccList === undefined) contentData.value.ccList = form.ccList
        // 补全缺失的默认值，复制时日期重置为今天
        if (contentData.value.tel === undefined) contentData.value.tel = '0531-88639870'
        contentData.value.date = new Date().toISOString().slice(0, 10)
        if (contentData.value.page === undefined) contentData.value.page = '1'
        if (contentData.value.brandContinued === undefined) contentData.value.brandContinued = '否'
        if (contentData.value.priceContinued === undefined) contentData.value.priceContinued = '否'
        if (contentData.value.aboutText === undefined) contentData.value.aboutText = ''
        generateCompanyCode()
        return
      } catch { /* 解析失败则走默认新建 */ }
    }
    // 默认新建
    contentData.value = {
      date: new Date().toISOString().slice(0, 10),
      page: '1',
      brandContinued: '否',
      priceContinued: '否',
      aboutText: '',
      companyCode: form.companyCode || '',
      // CC 默认值 = 当前登录用户员工姓名
      ccList: authStore.employeeName || '',
    }
    form.templateCode = ''
    form.title = ''
    form.companyCode = ''
    form.receiver = ''
    form.attender = ''
    form.ccList = contentData.value.ccList
    generateCompanyCode()
    // TO 默认值 = 联系人映射（receiver 类型）的第一项，异步加载不阻塞新建
    loadDefaultReceiver()
  }
}

/** 新建签呈时：TO 默认值取联系人映射 receiver 类型的第一个映射 */
async function loadDefaultReceiver() {
  try {
    const res = await signFormApi.getContactMappings('receiver')
    const list = Array.isArray(res?.data) ? res.data : []
    const first = list[0]
    if (!first) return
    const name = first.displayName || first.employeeName || first.manualName || ''
    if (name && !contentData.value.receiver) {
      contentData.value.receiver = name
      form.receiver = name
    }
  } catch { /* 静默失败，保持默认空值 */ }
}
</script>

<style scoped>
.edit-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  font-weight: 600;
}
.edit-body {
  padding: 8px 0;
}
.form-actions {
  margin-top: 20px;
  padding-top: 16px;
  border-top: 1px solid #ebeef5;
  display: flex;
  gap: 12px;
}
</style>
