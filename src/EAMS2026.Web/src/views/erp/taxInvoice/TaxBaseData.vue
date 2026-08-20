<template>
  <div class="tax-base-data">
    <el-card>
      <el-tabs v-model="activeTab">
        <!-- ============ 商品税收编码 ============ -->
        <el-tab-pane label="商品税收编码" name="goods">
          <el-form inline>
            <el-form-item label="关键字">
              <el-input v-model="goodsQuery.keyword" placeholder="编码/名称模糊" clearable style="width: 180px" @keyup.enter="loadGoods" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadGoods">查询</el-button>
            </el-form-item>
            <el-form-item style="float: right; margin-right: 0">
              <el-button type="success" @click="openGoodsDialog()">新增</el-button>
              <el-upload
                :auto-upload="false"
                :show-file-list="false"
                accept=".xlsx"
                :on-change="(f: UploadFile) => goodsFile = f.raw ?? null"
              >
                <el-button>选择导入文件</el-button>
              </el-upload>
              <el-button v-if="goodsFile" type="success" :loading="importing" @click="importGoods">导入商品编码</el-button>
            </el-form-item>
          </el-form>
          <el-alert type="info" :closable="false" style="margin-bottom: 8px">
            导入表头：存货分类编码 | 存货分类名称 | 税收分类编码
          </el-alert>
          <el-table :data="goodsRows" border v-loading="goodsLoading">
            <el-table-column prop="cinvccode" label="存货分类编码" width="140" />
            <el-table-column prop="cinvcname" label="存货分类名称" min-width="200" />
            <el-table-column prop="goodsTaxCode" label="税收分类编码" min-width="200" />
            <el-table-column label="操作" width="130" align="center">
              <template #default="scope">
                <el-button size="small" type="primary" link @click="openGoodsDialog(scope.row)">编辑</el-button>
                <el-button size="small" type="danger" link @click="removeGoods(scope.row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
          <el-pagination
            v-model:current-page="goodsQuery.page"
            v-model:page-size="goodsQuery.pageSize"
            :page-sizes="[10, 20, 50]"
            :total="goodsTotal"
            layout="total, sizes, prev, pager, next"
            @size-change="loadGoods"
            @current-change="loadGoods"
            class="pagination"
          />
        </el-tab-pane>

        <!-- ============ 客户开票信息 ============ -->
        <el-tab-pane label="客户开票信息" name="customer">
          <el-form inline>
            <el-form-item label="关键字">
              <el-input v-model="custQuery.keyword" placeholder="客户名称/税号模糊" clearable style="width: 200px" @keyup.enter="loadCustomers" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadCustomers">查询</el-button>
            </el-form-item>
            <el-form-item style="float: right; margin-right: 0">
              <el-button type="success" @click="openCustDialog()">新增</el-button>
              <el-upload
                :auto-upload="false"
                :show-file-list="false"
                accept=".xlsx"
                :on-change="(f: UploadFile) => custFile = f.raw ?? null"
              >
                <el-button>选择导入文件</el-button>
              </el-upload>
              <el-button v-if="custFile" type="success" :loading="importing" @click="importCustomers">导入客户信息</el-button>
            </el-form-item>
          </el-form>
          <el-alert type="info" :closable="false" style="margin-bottom: 8px">
            导入表头：客户名称 | 纳税人识别号 | 简码 | 地址 | 电话 | 开户银行 | 银行账号 | 邮箱 | 是否默认地址 | 客户分类
          </el-alert>
          <el-table :data="custRows" border v-loading="custLoading">
            <el-table-column prop="customerName" label="客户名称" min-width="160" show-overflow-tooltip />
            <el-table-column prop="taxpayerId" label="纳税人识别号" width="150" />
            <el-table-column prop="address" label="地址" min-width="150" show-overflow-tooltip />
            <el-table-column prop="phone" label="电话" width="110" />
            <el-table-column prop="bankName" label="开户银行" width="130" show-overflow-tooltip />
            <el-table-column prop="bankAccountNumber" label="银行账号" width="150" show-overflow-tooltip />
            <el-table-column prop="email" label="邮箱" width="130" show-overflow-tooltip />
            <el-table-column prop="isDefaultAddress" label="默认地址" width="90" align="center" />
            <el-table-column prop="customerCategoryName" label="客户分类" width="110" show-overflow-tooltip />
            <el-table-column label="操作" width="130" align="center">
              <template #default="scope">
                <el-button size="small" type="primary" link @click="openCustDialog(scope.row)">编辑</el-button>
                <el-button size="small" type="danger" link @click="removeCustomer(scope.row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
          <el-pagination
            v-model:current-page="custQuery.page"
            v-model:page-size="custQuery.pageSize"
            :page-sizes="[10, 20, 50]"
            :total="custTotal"
            layout="total, sizes, prev, pager, next"
            @size-change="loadCustomers"
            @current-change="loadCustomers"
            class="pagination"
          />
        </el-tab-pane>
      </el-tabs>
    </el-card>

    <!-- 商品税收编码 新增/编辑弹窗 -->
    <el-dialog v-model="goodsDialogVisible" :title="goodsForm.cinvccode ? '编辑商品税收编码' : '新增商品税收编码'" width="480px">
      <el-form :model="goodsForm" label-width="110px">
        <el-form-item label="存货分类编码" required>
          <el-input v-model="goodsForm.cinvccode" :disabled="!!goodsForm.cinvccode" placeholder="如 0002" />
        </el-form-item>
        <el-form-item label="存货分类名称">
          <el-input v-model="goodsForm.cinvcname" />
        </el-form-item>
        <el-form-item label="税收分类编码" required>
          <el-input v-model="goodsForm.goodsTaxCode" placeholder="如 1090101000000000000" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="goodsDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveGoods">保存</el-button>
      </template>
    </el-dialog>

    <!-- 客户开票信息 新增/编辑弹窗 -->
    <el-dialog v-model="custDialogVisible" :title="custForm.autoid ? '编辑客户开票信息' : '新增客户开票信息'" width="560px">
      <el-form :model="custForm" label-width="130px">
        <el-form-item label="客户名称" required>
          <el-input v-model="custForm.customerName" />
        </el-form-item>
        <el-form-item label="纳税人识别号">
          <el-input v-model="custForm.taxpayerId" />
        </el-form-item>
        <el-form-item label="简码">
          <el-input v-model.number="custForm.shortCode" />
        </el-form-item>
        <el-form-item label="地址">
          <el-input v-model="custForm.address" />
        </el-form-item>
        <el-form-item label="电话">
          <el-input v-model="custForm.phone" />
        </el-form-item>
        <el-form-item label="开户银行">
          <el-input v-model="custForm.bankName" />
        </el-form-item>
        <el-form-item label="银行账号">
          <el-input v-model="custForm.bankAccountNumber" />
        </el-form-item>
        <el-form-item label="邮箱">
          <el-input v-model="custForm.email" />
        </el-form-item>
        <el-form-item label="是否默认地址">
          <el-input v-model="custForm.isDefaultAddress" placeholder="是/否" />
        </el-form-item>
        <el-form-item label="客户分类">
          <el-input v-model="custForm.customerCategoryName" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="custDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveCustomer">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, watch } from 'vue'
import { ElMessage, ElMessageBox, type UploadFile } from 'element-plus'
import {
  taxBatchInvoiceApi,
  type TaxGoodsTaxCode,
  type TaxCustomerInfo
} from '@/api/taxBatchInvoice'

const activeTab = ref('goods')

// 商品税收编码
const goodsLoading = ref(false)
const goodsRows = ref<TaxGoodsTaxCode[]>([])
const goodsTotal = ref(0)
const goodsQuery = ref({ keyword: '', page: 1, pageSize: 20 })
const goodsFile = ref<File | null>(null)
const goodsDialogVisible = ref(false)
const goodsForm = ref<TaxGoodsTaxCode>({ cinvccode: '', cinvcname: '', goodsTaxCode: '' })

// 客户开票信息
const custLoading = ref(false)
const custRows = ref<TaxCustomerInfo[]>([])
const custTotal = ref(0)
const custQuery = ref({ keyword: '', page: 1, pageSize: 20 })
const custFile = ref<File | null>(null)
const custDialogVisible = ref(false)
const custForm = ref<TaxCustomerInfo>({
  autoid: 0,
  customerName: '',
  taxpayerId: '',
  shortCode: null,
  address: '',
  phone: '',
  bankName: '',
  bankAccountNumber: '',
  email: '',
  isDefaultAddress: '',
  customerCategoryName: ''
})

const importing = ref(false)
const saving = ref(false)

async function loadGoods() {
  goodsLoading.value = true
  try {
    const res = await taxBatchInvoiceApi.listGoods(
      goodsQuery.value.keyword || undefined,
      goodsQuery.value.page,
      goodsQuery.value.pageSize
    )
    goodsRows.value = res.data!.items
    goodsTotal.value = res.data!.total
  } finally {
    goodsLoading.value = false
  }
}

async function loadCustomers() {
  custLoading.value = true
  try {
    const res = await taxBatchInvoiceApi.listCustomers(
      custQuery.value.keyword || undefined,
      custQuery.value.page,
      custQuery.value.pageSize
    )
    custRows.value = res.data!.items
    custTotal.value = res.data!.total
  } finally {
    custLoading.value = false
  }
}

// ---------- 商品增删改 ----------
function openGoodsDialog(row?: TaxGoodsTaxCode) {
  goodsForm.value = row ? { ...row } : { cinvccode: '', cinvcname: '', goodsTaxCode: '' }
  goodsDialogVisible.value = true
}

async function saveGoods() {
  if (!goodsForm.value.cinvccode || !goodsForm.value.goodsTaxCode) {
    ElMessage.warning('请填写存货分类编码与税收分类编码')
    return
  }
  saving.value = true
  try {
    await taxBatchInvoiceApi.saveGoods(goodsForm.value)
    goodsDialogVisible.value = false
    await loadGoods()
    ElMessage.success('已保存')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存失败')
  } finally {
    saving.value = false
  }
}

async function removeGoods(row: TaxGoodsTaxCode) {
  try {
    await ElMessageBox.confirm(`确定删除商品税收编码「${row.cinvccode}」吗？`, '删除确认', { type: 'warning' })
  } catch {
    return
  }
  try {
    await taxBatchInvoiceApi.deleteGoods(row.cinvccode)
    await loadGoods()
    ElMessage.success('已删除')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '删除失败')
  }
}

// ---------- 客户增删改 ----------
function openCustDialog(row?: TaxCustomerInfo) {
  custForm.value = row ? { ...row } : {
    autoid: 0, customerName: '', taxpayerId: '', shortCode: null, address: '',
    phone: '', bankName: '', bankAccountNumber: '', email: '', isDefaultAddress: '', customerCategoryName: ''
  }
  custDialogVisible.value = true
}

async function saveCustomer() {
  if (!custForm.value.customerName) {
    ElMessage.warning('请填写客户名称')
    return
  }
  saving.value = true
  try {
    await taxBatchInvoiceApi.saveCustomer(custForm.value)
    custDialogVisible.value = false
    await loadCustomers()
    ElMessage.success('已保存')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存失败')
  } finally {
    saving.value = false
  }
}

async function removeCustomer(row: TaxCustomerInfo) {
  try {
    await ElMessageBox.confirm(`确定删除客户「${row.customerName}」吗？`, '删除确认', { type: 'warning' })
  } catch {
    return
  }
  try {
    await taxBatchInvoiceApi.deleteCustomer(row.autoid)
    await loadCustomers()
    ElMessage.success('已删除')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '删除失败')
  }
}

// ---------- Excel 导入 ----------
function showImportResult(res: any, label: string) {
  const d = res?.data
  if (!d) return
  // TD-IMPORT 修复：详细提示（新增/已有/失败 + 失败原因明细）
  const summary = `${label}：共 ${d.total ?? 0} 条，新增 ${d.inserted ?? 0} 条，已有 ${d.updated ?? 0} 条，失败 ${d.failed ?? 0} 条`
  const errors: string[] = d.errors ?? []
  if (errors.length > 0) {
    ElMessageBox.alert(`${summary}\n\n失败原因：\n${errors.slice(0, 10).map(e => `· ${e}`).join('\n')}`, '导入结果', { type: errors.length > 0 ? 'warning' : 'success', confirmButtonText: '知道了' })
  } else {
    ElMessage.success(summary)
  }
}

async function importGoods() {
  if (!goodsFile.value) return
  importing.value = true
  try {
    const res = await taxBatchInvoiceApi.importBaseData(goodsFile.value, 'goods')
    showImportResult(res, '商品编码导入完成')
    goodsFile.value = null
    await loadGoods()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '导入失败')
  } finally {
    importing.value = false
  }
}

async function importCustomers() {
  if (!custFile.value) return
  importing.value = true
  try {
    const res = await taxBatchInvoiceApi.importBaseData(custFile.value, 'customer')
    showImportResult(res, '客户信息导入完成')
    custFile.value = null
    await loadCustomers()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '导入失败')
  } finally {
    importing.value = false
  }
}

watch(activeTab, tab => {
  if (tab === 'goods' && goodsRows.value.length === 0) loadGoods()
  if (tab === 'customer' && custRows.value.length === 0) loadCustomers()
})

onMounted(async () => {
  await loadGoods()
})
</script>

<style scoped>
.pagination { margin-top: 16px; justify-content: flex-end; }
</style>
