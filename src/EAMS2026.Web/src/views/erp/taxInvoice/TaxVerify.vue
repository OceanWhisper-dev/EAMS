<template>
  <div class="tax-verify">
    <el-card>
      <el-form :model="query" inline>
        <el-form-item label="数电票号码">
          <el-input v-model="query.sdphm" placeholder="20位数电票号码" clearable style="width: 220px" />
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

      <el-table :data="rows" v-loading="loading" border highlight-current-row @row-click="handleRowClick">
        <el-table-column prop="sdphm" label="数电票号码" width="200" />
        <el-table-column prop="kprq" label="开票日期" width="110">
          <template #default="scope">{{ formatDate(scope.row.kprq) }}</template>
        </el-table-column>
        <el-table-column prop="gfmc" label="购方名称" min-width="180" show-overflow-tooltip />
        <el-table-column prop="jshj" label="价税合计" width="120" align="right">
          <template #default="scope">{{ formatMoney(scope.row.jshj) }}</template>
        </el-table-column>
        <el-table-column prop="bz" label="备注" min-width="220" show-overflow-tooltip />
        <el-table-column prop="vmVerificationJe" label="已核销金额" width="120" align="right">
          <template #default="scope">{{ formatMoney(scope.row.vmVerificationJe) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="140" align="center">
          <template #default="scope">
            <el-button type="primary" link @click="loadVerify(scope.row)">核销处理</el-button>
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

    <!-- 核销处理对话框 -->
    <el-dialog v-model="verifyVisible" title="核销处理" width="1080px" top="6vh">
      <template v-if="selectedTax">
        <el-descriptions :column="4" border class="mb-16">
          <el-descriptions-item label="数电票号码" :span="2">{{ selectedTax.sdphm }}</el-descriptions-item>
          <el-descriptions-item label="开票日期">{{ formatDate(selectedTax.kprq) }}</el-descriptions-item>
          <el-descriptions-item label="价税合计">{{ formatMoney(selectedTax.jshj) }}</el-descriptions-item>
          <el-descriptions-item label="购方名称" :span="3">{{ selectedTax.gfmc }}</el-descriptions-item>
          <el-descriptions-item label="备注" :span="4">{{ selectedTax.bz }}</el-descriptions-item>
        </el-descriptions>

        <el-tabs v-model="activeTab">
          <!-- ============ 按税票（原视图） ============ -->
          <el-tab-pane label="按税票查看" name="refs">
            <el-table :data="refErps" v-loading="refLoading" border show-summary :summary-method="refSummary">
              <el-table-column label="核销" width="120" align="center">
                <template #default="scope">
                  <el-switch
                    :model-value="scope.row.verified"
                    @change="(v: boolean) => handleToggleVerification(scope.row, v)"
                  />
                </template>
              </el-table-column>
              <el-table-column prop="erpVouchType" label="类型" width="80" align="center">
                <template #default="scope">
                  <el-tag :type="scope.row.erpVouchType === 'F' ? 'primary' : 'warning'" size="small">
                    {{ scope.row.erpVouchType === 'F' ? '发货单' : '红冲' }}
                  </el-tag>
                </template>
              </el-table-column>
              <el-table-column prop="erpCode" label="ERP单据号" width="190" />
              <el-table-column prop="erpCusName" label="ERP客户" min-width="160" show-overflow-tooltip />
              <el-table-column prop="erpJe" label="ERP金额" width="120" align="right">
                <template #default="scope">{{ formatMoney(scope.row.erpJe) }}</template>
              </el-table-column>
              <el-table-column prop="erpDate" label="ERP日期" width="110">
                <template #default="scope">{{ formatDate(scope.row.erpDate) }}</template>
              </el-table-column>
              <el-table-column prop="taxErpCode" label="备注代码" width="160" show-overflow-tooltip />
              <el-table-column label="操作" width="90" align="center">
                <template #default="scope">
                  <el-button type="danger" link @click="handleDelete(scope.row)">删除</el-button>
                </template>
              </el-table-column>
            </el-table>
            <el-empty v-if="!refLoading && refErps.length === 0" description="暂无ERP关联记录" />
          </el-tab-pane>

          <!-- ============ 按发货单聚合（批量核对/核销） ============ -->
          <el-tab-pane label="按发货单聚合" name="group">
            <div v-loading="groupLoading">
              <el-alert
                type="info"
                :closable="false"
                class="mb-16"
                :title="`关联税票 ${group.taxes.length} 张，发货单 ${group.dispatches.length} 张；勾选后批量核销/取消，金额仅提示不阻断`"
              />
              <el-empty v-if="!groupLoading && group.dispatches.length === 0" description="无发货单关联" />

              <el-collapse v-if="group.dispatches.length > 0">
                <el-collapse-item
                  v-for="dp in group.dispatches"
                  :key="dp.erpMainId"
                  :name="dp.erpMainId"
                >
                  <template #title>
                    <div class="dp-title">
                      <el-tag :type="dp.erpVouchType === 'F' ? 'primary' : 'warning'" size="small" class="mr-8">
                        {{ dp.erpVouchType === 'F' ? '发货单' : '红冲' }}
                      </el-tag>
                      <span class="dp-code">{{ dp.erpCode }}</span>
                      <span class="dp-cus">{{ dp.erpCusName }}</span>
                      <span class="dp-money">单据金额 {{ formatMoney(dp.erpJe) }}</span>
                      <span class="dp-money" :class="verifiedDiffClass(dp)">已核销 {{ formatMoney(dp.verifiedJe) }}</span>
                      <el-tag :type="allVerified(dp) ? 'success' : 'warning'" size="small">
                        {{ allVerified(dp) ? '已全额核销' : `${verifiedCount(dp)}/${dp.relations.length} 已核销` }}
                      </el-tag>
                    </div>
                  </template>

                  <!-- 发货单关联的全部税票 -->
                  <el-table :data="dp.relations" size="small" border>
                    <el-table-column label="核销" width="90" align="center">
                      <template #default="scope">
                        <el-checkbox v-model="scope.row._sel" />
                      </template>
                    </el-table-column>
                    <el-table-column prop="taxSdphm" label="数电票号码" width="200" />
                    <el-table-column prop="taxJshj" label="税票价税合计" width="130" align="right">
                      <template #default="scope">{{ formatMoney(scope.row.taxJshj) }}</template>
                    </el-table-column>
                    <el-table-column label="核销状态" width="110" align="center">
                      <template #default="scope">
                        <el-tag :type="scope.row.verified ? 'success' : 'danger'" size="small">
                          {{ scope.row.verified ? '已核销' : '未核销' }}
                        </el-tag>
                      </template>
                    </el-table-column>
                    <el-table-column label="操作" width="90" align="center">
                      <template #default="scope">
                        <el-button
                          :type="scope.row.verified ? 'warning' : 'success'"
                          size="small"
                          @click="handleToggleRelation(dp, scope.row)"
                        >
                          {{ scope.row.verified ? '取消' : '核销' }}
                        </el-button>
                      </template>
                    </el-table-column>
                  </el-table>

                  <!-- 发货单明细（含存货型号） -->
                  <div v-if="dp.details && dp.details.length > 0" class="dp-details">
                    <div class="dp-details-title">发货单明细</div>
                    <el-table :data="dp.details" size="small" border>
                      <el-table-column prop="cInvCode" label="存货编码" width="110" />
                      <el-table-column prop="cInvName" label="存货名称" min-width="160" show-overflow-tooltip />
                      <el-table-column prop="cInvStd" label="型号" min-width="120" show-overflow-tooltip />
                      <el-table-column prop="iQuantity" label="数量" width="100" align="right" />
                      <el-table-column prop="iSum" label="金额" width="120" align="right">
                        <template #default="scope">{{ formatMoney(scope.row.iSum) }}</template>
                      </el-table-column>
                    </el-table>
                  </div>

                  <div class="dp-actions">
                    <el-checkbox
                      :model-value="allSelected(dp)"
                      :indeterminate="partialSelected(dp)"
                      @change="(v: string | number | boolean) => toggleSelectAll(dp, v === true)"
                    >
                      全选
                    </el-checkbox>
                    <el-button size="small" type="success" :disabled="selectedCount(dp) === 0" @click="batchVerifyDispatch(dp, true)">
                      批量核销所选（{{ selectedCount(dp) }}）
                    </el-button>
                    <el-button size="small" type="warning" :disabled="selectedCount(dp) === 0" @click="batchVerifyDispatch(dp, false)">
                      批量取消所选（{{ selectedCount(dp) }}）
                    </el-button>
                  </div>
                </el-collapse-item>
              </el-collapse>
            </div>
          </el-tab-pane>

          <!-- ============ 按发货单搜索（勾选核销） ============ -->
          <el-tab-pane label="按发货单搜索" name="dispatchSearch">
            <div v-loading="dispatchLoading">
              <el-alert
                type="info"
                :closable="false"
                class="mb-16"
                title="按发货单号/客户信息搜索发货单，勾选后与当前税票进行核销"
              />
              <el-form :model="dispatchQuery" inline class="mb-16">
                <el-form-item label="发货单号">
                  <el-input v-model="dispatchQuery.cdlCode" placeholder="发货单号" clearable style="width: 180px" @keyup.enter="handleDispatchQuery" />
                </el-form-item>
                <el-form-item label="客户信息">
                  <el-input v-model="dispatchQuery.cusName" placeholder="客户名称/编码" clearable style="width: 200px" @keyup.enter="handleDispatchQuery" />
                </el-form-item>
                <el-form-item>
                  <el-button type="primary" @click="handleDispatchQuery">查询</el-button>
                  <el-button @click="resetDispatchQuery">重置</el-button>
                </el-form-item>
              </el-form>

              <el-table :data="dispatchRows" size="small" border @selection-change="onDispatchSelectionChange">
                <el-table-column type="selection" width="50" :selectable="dispatchSelectable" />
                <el-table-column prop="cdlCode" label="发货单号" width="170" />
                <el-table-column prop="ccusName" label="客户名称" min-width="160" show-overflow-tooltip />
                <el-table-column label="日期" width="110">
                  <template #default="scope">{{ formatDate(scope.row.ddate) }}</template>
                </el-table-column>
                <el-table-column prop="erpJe" label="单据金额" width="120" align="right">
                  <template #default="scope">{{ formatMoney(scope.row.erpJe) }}</template>
                </el-table-column>
                <el-table-column label="状态" width="100" align="center">
                  <template #default="scope">
                    <el-tag v-if="scope.row.verified" type="warning" size="small">已核销</el-tag>
                    <el-tag v-else-if="scope.row.cDefine12" type="success" size="small">已开票</el-tag>
                    <el-tag v-else type="info" size="small">未开票</el-tag>
                  </template>
                </el-table-column>
              </el-table>
              <el-empty v-if="!dispatchLoading && dispatchRows.length === 0" description="未查询到发货单" />

              <div class="dp-actions">
                <el-button size="small" type="success" :disabled="dispatchSelected.length === 0" @click="verifySelectedDispatches(true)">
                  核销所选发货单（{{ dispatchSelected.length }}）
                </el-button>
              </div>

              <el-pagination
                v-model:current-page="dispatchQuery.page"
                v-model:page-size="dispatchQuery.pageSize"
                :page-sizes="[10, 20, 50]"
                :total="dispatchTotal"
                layout="total, sizes, prev, pager, next"
                @size-change="handleDispatchQuery"
                @current-change="handleDispatchQuery"
                class="pagination"
              />
            </div>
          </el-tab-pane>
        </el-tabs>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, h } from 'vue'
import { ElMessage, ElMessageBox, ElCheckbox } from 'element-plus'
import { taxInvoiceApi } from '@/api/taxInvoice'
import type {
  TaxVerificationViewRow, TaxRefErp,
  TaxVerifyGroupDto, TaxVerifyGroupDispatchDto, TaxVerifyGroupRelationDto,
  TaxDispatchSearchRowDto
} from '@/api/taxInvoice'

const loading = ref(false)
const query = ref({
  sdphm: '',
  gfmc: '',
  verified: false as boolean | undefined,
  page: 1,
  pageSize: 20
})
const queryDateRange = ref<[string, string] | null>(null)
const rows = ref<TaxVerificationViewRow[]>([])
const total = ref(0)

const verifyVisible = ref(false)
const refLoading = ref(false)
const groupLoading = ref(false)
const selectedTax = ref<TaxVerificationViewRow | null>(null)
const refErps = ref<TaxRefErp[]>([])
const activeTab = ref('refs')
const group = ref<TaxVerifyGroupDto>({ taxes: [], dispatches: [] })

// 发货单搜索 tab（按发货单号/客户信息搜索，勾选后与当前税票核销）
const dispatchLoading = ref(false)
const dispatchQuery = ref({ cdlCode: '', cusName: '', page: 1, pageSize: 10 })
const dispatchRows = ref<TaxDispatchSearchRowDto[]>([])
const dispatchTotal = ref(0)
const dispatchSelected = ref<TaxDispatchSearchRowDto[]>([])

async function handleDispatchQuery() {
  dispatchLoading.value = true
  try {
    const res = await taxInvoiceApi.searchDispatches({
      cdlCode: dispatchQuery.value.cdlCode || undefined,
      cusName: dispatchQuery.value.cusName || undefined,
      page: dispatchQuery.value.page,
      pageSize: dispatchQuery.value.pageSize
    })
    dispatchRows.value = res.data!.items
    dispatchTotal.value = res.data!.total
  } finally {
    dispatchLoading.value = false
  }
}

function resetDispatchQuery() {
  dispatchQuery.value = { cdlCode: '', cusName: '', page: 1, pageSize: 10 }
  handleDispatchQuery()
}

function onDispatchSelectionChange(rows: TaxDispatchSearchRowDto[]) {
  dispatchSelected.value = rows
}

/** 仅未开票且未核销的发货单可勾选核销（已开票/已核销禁用） */
function dispatchSelectable(row: TaxDispatchSearchRowDto) {
  return !row.cDefine12 && !row.verified
}

async function verifySelectedDispatches(verification: boolean) {
  if (!selectedTax.value || dispatchSelected.value.length === 0) return
  const items = dispatchSelected.value.map(d => ({
    taxId: selectedTax.value!.id,
    erpMainId: d.dlid,
    vouchType: 'F',
    verification
  }))
  try {
    const res = await taxInvoiceApi.batchVerify(items)
    ElMessage.success(`${verification ? '核销' : '取消'}完成：成功 ${res.data!.success} / ${res.data!.total}`)
    dispatchSelected.value = []
    handleDispatchQuery()
    refreshGroup()
  } catch {
    // 拦截器已提示
  }
}

// 关系行的本地勾选状态（_sel），后端不下发
type RelWithSel = TaxVerifyGroupRelationDto & { _sel?: boolean }

function formatDate(v: string | null) {
  return v ? v.slice(0, 10) : ''
}

function formatMoney(v: number | null) {
  return v != null ? v.toLocaleString('zh-CN', { minimumFractionDigits: 2, maximumFractionDigits: 2 }) : ''
}

function rels(dp: TaxVerifyGroupDispatchDto): RelWithSel[] {
  // 性能修复：原实现每次调用都 map 拷贝整个 relations 数组，而模板中
  // selectedCount/allSelected/partialSelected 每行渲染多次调用 rels()，数据量大时反复重建数组。
  // _sel 已在数据加载时统一初始化为 false，后续均为原地修改，直接返回原数组引用即可。
  return dp.relations as RelWithSel[]
}

function verifiedCount(dp: TaxVerifyGroupDispatchDto) {
  return dp.relations.filter(r => r.verified).length
}

function allVerified(dp: TaxVerifyGroupDispatchDto) {
  return dp.relations.length > 0 && verifiedCount(dp) === dp.relations.length
}

function verifiedDiffClass(dp: TaxVerifyGroupDispatchDto) {
  const diff = (dp.erpJe ?? 0) - (dp.verifiedJe ?? 0)
  return diff === 0 ? 'dp-eq' : 'dp-diff'
}

function selectedCount(dp: TaxVerifyGroupDispatchDto) {
  return rels(dp).filter(r => r._sel).length
}

function allSelected(dp: TaxVerifyGroupDispatchDto) {
  const rs = rels(dp)
  return rs.length > 0 && rs.every(r => r._sel)
}

function partialSelected(dp: TaxVerifyGroupDispatchDto) {
  const rs = rels(dp)
  return rs.some(r => r._sel) && !allSelected(dp)
}

function toggleSelectAll(dp: TaxVerifyGroupDispatchDto, checked: boolean) {
  for (const r of dp.relations as RelWithSel[]) r._sel = checked
}

async function handleQuery() {
  loading.value = true
  try {
    const res = await taxInvoiceApi.queryVerifications({
      sdphm: query.value.sdphm || undefined,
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
  query.value = { sdphm: '', gfmc: '', verified: undefined, page: 1, pageSize: 20 }
  queryDateRange.value = null
  handleQuery()
}

function handleRowClick(row: TaxVerificationViewRow) {
  loadVerify(row)
}

async function loadVerify(row: TaxVerificationViewRow) {
  selectedTax.value = row
  verifyVisible.value = true
  activeTab.value = 'refs'
  // 并行加载：单票关联 + 全连通聚合
  refLoading.value = true
  groupLoading.value = true
  try {
    const [refRes, groupRes] = await Promise.all([
      taxInvoiceApi.getTaxRefErps(row.id),
      taxInvoiceApi.getVerifyGroup(row.id)
    ])
    refErps.value = refRes.data!
    group.value = groupRes.data!
    // 初始化本地勾选状态
    for (const dp of group.value.dispatches) {
      for (const r of dp.relations as RelWithSel[]) r._sel = false
    }
  } catch {
    // 拦截器已提示
  } finally {
    refLoading.value = false
    groupLoading.value = false
  }
}

async function handleToggleVerification(row: TaxRefErp, verified: boolean) {
  try {
    await taxInvoiceApi.updateVerification(row.taxId, {
      erpMainId: row.erpMainId,
      vouchType: row.erpVouchType,
      verification: verified
    })
    row.verified = verified
    ElMessage.success(verified ? '核销成功' : '已取消核销')
    refreshGroup()
  } catch {
    // 拦截器已弹出错误提示
  }
}

/** 「按税票查看」合计行：行首全选核销项复选框 + ERP金额合计 */
function refSummary({ columns }: { columns: { property?: string }[] }) {
  const total = refErps.value.length
  const verifiedCount = refErps.value.filter(r => r.verified).length
  const allVerified = total > 0 && verifiedCount === total
  const sumJe = refErps.value.reduce((acc, r) => acc + (r.erpJe ?? 0), 0)
  return columns.map((col, index) => {
    if (index === 0) {
      return h(ElCheckbox, {
        modelValue: allVerified,
        indeterminate: verifiedCount > 0 && !allVerified,
        disabled: total === 0,
        onChange: (v: string | number | boolean) => handleToggleAll(v === true)
      }, { default: () => '全选' })
    }
    if (col.property === 'erpJe') return formatMoney(sumJe)
    return ''
  })
}

/** 合计行全选：批量核销/取消全部ERP关联行 */
async function handleToggleAll(checked: boolean) {
  if (refErps.value.length === 0) return
  const items = refErps.value.map(r => ({
    taxId: r.taxId,
    erpMainId: r.erpMainId,
    vouchType: r.erpVouchType,
    verification: checked
  }))
  try {
    const res = await taxInvoiceApi.batchVerify(items)
    ElMessage.success(`${checked ? '批量核销' : '批量取消'}完成：成功 ${res.data!.success} / ${res.data!.total}`)
    for (const r of refErps.value) r.verified = checked
    refreshGroup()
  } catch {
    // 拦截器已提示
  }
}

async function handleToggleRelation(dp: TaxVerifyGroupDispatchDto, row: RelWithSel) {
  try {
    await taxInvoiceApi.updateVerification(row.taxId, {
      erpMainId: dp.erpMainId,
      vouchType: dp.erpVouchType,
      verification: !row.verified
    })
    row.verified = !row.verified
    row._sel = false
    ElMessage.success(row.verified ? '核销成功' : '已取消核销')
    refreshGroup()
  } catch {
    // 拦截器已提示
  }
}

async function batchVerifyDispatch(dp: TaxVerifyGroupDispatchDto, verification: boolean) {
  const items = rels(dp)
    .filter(r => r._sel)
    .map(r => ({ taxId: r.taxId, erpMainId: dp.erpMainId, vouchType: dp.erpVouchType, verification }))
  if (items.length === 0) return
  try {
    const res = await taxInvoiceApi.batchVerify(items)
    ElMessage.success(`${verification ? '批量核销' : '批量取消'}完成：成功 ${res.data!.success} / ${res.data!.total}`)
    refreshGroup()
  } catch {
    // 拦截器已提示
  }
}

async function refreshGroup() {
  if (!selectedTax.value) return
  groupLoading.value = true
  try {
    const res = await taxInvoiceApi.getVerifyGroup(selectedTax.value.id)
    group.value = res.data!
    for (const dp of group.value.dispatches) {
      for (const r of dp.relations as RelWithSel[]) r._sel = false
    }
  } finally {
    groupLoading.value = false
  }
}

async function handleDelete(row: TaxRefErp) {
  try {
    await ElMessageBox.confirm(
      `确定删除税票「${row.fphm}」与ERP单据「${row.erpCode}」的关联？`,
      '确认删除',
      { type: 'warning' }
    )
  } catch {
    return
  }
  await taxInvoiceApi.deleteTaxRefErp(row.taxId, row.erpMainId)
  refErps.value = refErps.value.filter(r => r.id !== row.id)
  ElMessage.success('删除成功')
}

onMounted(handleQuery)
</script>

<style scoped>
.mb-16 { margin-bottom: 16px; }
.pagination { margin-top: 16px; justify-content: flex-end; }
.dp-title { display: flex; align-items: center; gap: 12px; width: 100%; padding-right: 16px; }
.dp-code { font-weight: 600; }
.dp-cus { color: #606266; }
.dp-money { font-size: 12px; }
.dp-eq { color: #67c23a; }
.dp-diff { color: #e6a23c; }
.dp-actions { margin-top: 8px; display: flex; align-items: center; gap: 12px; }
.dp-details { margin-top: 12px; border-top: 1px dashed #dcdfe6; padding-top: 8px; }
.dp-details-title { font-size: 13px; color: #909399; margin-bottom: 6px; }
.mr-8 { margin-right: 8px; }
</style>
