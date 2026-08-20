<template>
  <div class="sign-form-list">
    <!-- 搜索栏 -->
    <el-card shadow="never" class="search-card">
      <el-form :inline="true" :model="query" size="small" @keyup.enter="search">
        <el-form-item label="签呈号">
          <el-input v-model="query.formNo" placeholder="单号" clearable style="width:130px" />
        </el-form-item>
        <el-form-item label="关键词">
          <el-input v-model="query.keyword" placeholder="事由/提案人" clearable style="width:150px" />
        </el-form-item>
        <el-form-item label="类型">
          <el-select v-model="query.templateCode" placeholder="全部类型" clearable style="width:120px">
            <el-option v-for="t in templates" :key="t.templateCode" :label="t.templateName" :value="t.templateCode" />
          </el-select>
        </el-form-item>
        <el-form-item label="状态">
          <el-select v-model="query.status" placeholder="全部状态" clearable style="width:100px">
            <el-option label="草稿" value="Draft" />
            <el-option label="待审批" value="Pending" />
            <el-option label="已审批" value="Approved" />
            <el-option label="已驳回" value="Rejected" />
          </el-select>
        </el-form-item>
        <el-form-item label="区域">
          <el-select v-model="query.region" placeholder="全部" clearable style="width:100px">
            <el-option label="本地" value="local" />
            <el-option label="外地" value="remote" />
          </el-select>
        </el-form-item>
        <el-form-item label="TO">
          <el-input v-model="query.receiver" placeholder="接收人" clearable style="width:120px" />
        </el-form-item>
        <el-form-item label="ATT">
          <el-input v-model="query.attender" placeholder="经办人" clearable style="width:120px" />
        </el-form-item>
        <el-form-item label="客户信息">
          <el-input v-model="query.customerInfo" placeholder="客户名称" clearable style="width:130px" />
        </el-form-item>
        <el-form-item label="提案原因">
          <el-input v-model="query.reasonType" placeholder="提案原因" clearable style="width:130px" />
        </el-form-item>
        <el-form-item label="日期">
          <el-date-picker v-model="dateRange" type="daterange" range-separator="至" start-placeholder="开始"
            end-placeholder="结束" value-format="YYYY-MM-DD" style="width:210px" />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="search">查询</el-button>
          <el-button @click="resetQuery">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <!-- 操作栏 -->
    <div class="action-bar">
      <el-button type="primary" @click="goCreate">+ 新建签呈</el-button>
    </div>

    <!-- 表格 -->
    <el-card shadow="never">
      <el-table :data="list" v-loading="loading" stripe style="width:100%" @row-click="goDetail" max-height="calc(100vh - 320px)">
        <el-table-column prop="companyCode" label="签呈号" width="160" fixed sortable />
        <el-table-column prop="customerInfo" label="客户简称" width="160" show-overflow-tooltip resizable sortable />
        <el-table-column prop="region" label="区域" width="70" resizable sortable />
        <el-table-column prop="reasonType" label="提案原因" min-width="160" show-overflow-tooltip resizable sortable />
        <el-table-column label="日期" width="100" resizable sortable>
          <template #default="{ row }">{{ row.formDate || formatDate(row.createdAt) }}</template>
        </el-table-column>
        <el-table-column prop="proposerName" label="提案人" width="90" resizable sortable />
        <el-table-column prop="receiver" label="TO" width="120" show-overflow-tooltip resizable sortable />
        <el-table-column prop="attender" label="ATT" width="120" show-overflow-tooltip resizable sortable />
        <el-table-column label="操作" width="180" fixed="right">
          <template #default="{ row }">
            <el-button v-if="authStore.hasPermission(PERM['oa-signform:view'])" type="primary" link size="small" @click.stop="goDetail(row)">查看</el-button>
            <el-button v-if="authStore.hasPermission(PERM['oa-signform:create'])" type="primary" link size="small" @click.stop="handleCopy(row)">复制</el-button>
            <el-button v-if="row.status === 'Draft' && authStore.hasPermission(PERM['oa-signform:delete'])" type="danger" link size="small"
              @click.stop="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>

      <!-- 分页 -->
      <div class="pagination-wrap">
        <el-pagination v-model:current-page="query.page" v-model:page-size="query.pageSize"
          :page-sizes="[10, 20, 50, 100]" :total="total" layout="total, sizes, prev, pager, next, jumper"
          @size-change="loadData" @current-change="loadData" />
      </div>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, reactive } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { signFormApi, type SignFormTemplateDto, type SignFormListItemDto } from '@/api/signForm'
import { useAuthStore } from '@/stores/auth'
import { PERM } from '@/permissions'

const router = useRouter()
const authStore = useAuthStore()
const loading = ref(false)
const list = ref<SignFormListItemDto[]>([])
const total = ref(0)
const templates = ref<SignFormTemplateDto[]>([])
const dateRange = ref<string[]>([])

const query = reactive({
  keyword: '',
  status: '',
  templateCode: '',
  proposerId: undefined as number | undefined,
  dateFrom: '',
  dateTo: '',
  formNo: '',
  attender: '',
  receiver: '',
  customerInfo: '',
  reasonType: '',
  region: '',
  page: 1,
  pageSize: 20
})

function formatDate(d: string) {
  if (!d) return ''
  // 从 ISO 字符串取日期部分，避免时区偏移
  return d.slice(0, 10)
}

function statusLabel(s: string) {
  const map: Record<string, string> = { Draft: '草稿', Pending: '待审批', Approved: '已审批', Rejected: '已驳回' }
  return map[s] || s
}

function statusTag(s: string) {
  const map: Record<string, string> = { Draft: 'info', Pending: 'warning', Approved: 'success', Rejected: 'danger' }
  return map[s] || 'info'
}

async function loadTemplates() {
  try {
    const res = await signFormApi.getTemplates()
    templates.value = res.data || []
  } catch (e: any) { console.error('加载签呈模板失败:', e) }
}

async function loadData() {
  loading.value = true
  try {
    if (dateRange.value && dateRange.value.length === 2) {
      query.dateFrom = dateRange.value[0]
      query.dateTo = dateRange.value[1]
    } else {
      query.dateFrom = ''
      query.dateTo = ''
    }
    const res = await signFormApi.queryList({ ...query })
    list.value = res.data?.items ?? []
    total.value = res.data?.total ?? 0
  } catch (e: any) {
    console.error('加载签呈列表失败:', e)
    ElMessage.error('加载签呈列表失败')
  }
  finally { loading.value = false }
}

function search() {
  query.page = 1
  loadData()
}

function resetQuery() {
  query.keyword = ''
  query.status = ''
  query.templateCode = ''
  query.formNo = ''
  query.attender = ''
  query.receiver = ''
  query.customerInfo = ''
  query.reasonType = ''
  query.region = ''
  query.dateFrom = ''
  query.dateTo = ''
  dateRange.value = []
  query.page = 1
  loadData()
}

function goCreate() {
  router.push('/oa/sign-forms/create')
}

function goDetail(row: SignFormListItemDto) {
  router.push(`/oa/sign-forms/${row.id}`)
}

async function handleDelete(row: SignFormListItemDto) {
  try {
    await ElMessageBox.confirm(`确定删除签呈"${row.formNo}"？`, '确认删除')
    await signFormApi.delete(row.id)
    ElMessage.success('删除成功')
    loadData()
  } catch { /* ignore */ }
}

async function handleCopy(row: SignFormListItemDto) {
  try {
    const res = await signFormApi.getDetail(row.id)
    // 用全局变量传递复制数据，避免 sessionStorage 在路由切换时被清除
    // window.__signFormCopyData 为跨页面复制传递的全局扩展，未在 Window 接口声明，as any 为全局扩展适配，暂不处理
    ;(window as any).__signFormCopyData = res.data
    router.push('/oa/sign-forms/create')
  } catch { /* ignore */ }
}

onMounted(() => {
  // 默认搜索当月
  const now = new Date()
  const firstDay = new Date(now.getFullYear(), now.getMonth(), 1)
  const fmt = (d: Date) => {
    const y = d.getFullYear()
    const m = String(d.getMonth() + 1).padStart(2, '0')
    const day = String(d.getDate()).padStart(2, '0')
    return `${y}-${m}-${day}`
  }
  dateRange.value = [fmt(firstDay), fmt(now)]
  query.dateFrom = dateRange.value[0]
  query.dateTo = dateRange.value[1]
  loadTemplates()
  loadData()
})
</script>

<style scoped>
.search-card {
  margin-bottom: 16px;
}
.search-card :deep(.el-form-item) {
  margin-bottom: 6px;
}
.action-bar {
  margin-bottom: 12px;
}
.pagination-wrap {
  margin-top: 16px;
  display: flex;
  justify-content: flex-end;
}
</style>