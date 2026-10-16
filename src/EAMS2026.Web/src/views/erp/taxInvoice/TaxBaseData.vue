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
              <el-button @click="openColumnMapDialog('goods')">列名映射</el-button>
              <el-button :loading="repairing" @click="repairGoodsU8">检查修复 U8</el-button>
              <el-button v-permission="'erp_tax:batch-invoice:base-data:clear'" type="danger" plain @click="clearGoods">清空</el-button>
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
              <el-button @click="openColumnMapDialog('customer')">列名映射</el-button>
              <el-button :loading="repairing" @click="repairCustomerU8">检查修复 U8</el-button>
              <el-button v-permission="'erp_tax:batch-invoice:base-data:clear'" type="danger" plain @click="clearCustomers">清空</el-button>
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
          <el-table :data="custRows" border v-loading="custLoading" class="cust-table">
            <el-table-column prop="customerName" label="客户名称" min-width="160" />
            <el-table-column prop="taxpayerId" label="纳税人识别号" width="150" />
            <el-table-column prop="address" label="地址" min-width="150" />
            <el-table-column prop="phone" label="电话" width="110" />
            <el-table-column prop="bankName" label="开户银行" width="130" />
            <el-table-column prop="bankAccountNumber" label="银行账号" width="150" />
            <el-table-column prop="email" label="邮箱" width="130" />
            <el-table-column prop="isDefaultAddress" label="默认地址" width="90" align="center" />
            <el-table-column prop="customerCategoryName" label="客户分类" width="110" />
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

    <!-- 列名映射配置弹窗 -->
    <el-dialog v-model="columnMapVisible" :title="columnMapType === 'goods' ? '商品税收编码导入列名映射' : '客户开票信息导入列名映射'" width="560px">
      <el-alert type="info" :closable="false" style="margin-bottom: 10px">
        左侧为目标字段，右侧为导入 Excel 表头中的列名。若列名不一致，请在此修改后保存。
      </el-alert>
      <el-form label-width="160px" style="max-height: 50vh; overflow-y: auto">
        <el-form-item v-for="(col, field) in columnMapForm" :key="field" :label="field">
          <el-input v-model="columnMapForm[field]" placeholder="Excel 表头列名" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="columnMapVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveColumnMap">保存</el-button>
      </template>
    </el-dialog>

    <!-- 检查修复 U8 未修复列表弹窗 -->
    <el-dialog v-model="unrepairVisible" :title="unrepairTitle" width="720px">
      <el-alert type="warning" :closable="false" style="margin-bottom: 10px">
        以下 {{ unrepairRows.length }} 项未能修复（U8 中未找到或更新失败），可修正本地基础数据后重新执行检查修复。
      </el-alert>
      <el-table :data="unrepairRows" border max-height="45vh" size="small">
        <el-table-column prop="key" label="主键" min-width="150" show-overflow-tooltip />
        <el-table-column prop="expected" label="本地期望值" min-width="180" show-overflow-tooltip />
        <el-table-column prop="u8Current" label="U8 当前值" min-width="150" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.u8Current || '—' }}</template>
        </el-table-column>
        <el-table-column prop="reasonText" label="原因" min-width="160" show-overflow-tooltip />
      </el-table>
      <template #footer>
        <el-button @click="exportUnrepair">导出 Excel</el-button>
        <el-button type="primary" @click="unrepairVisible = false">关闭</el-button>
      </template>
    </el-dialog>

    <!-- 导入错误列表弹窗（与检查修复 U8 交互一致：表格 + 可导出） -->
    <el-dialog v-model="importErrorVisible" :title="importErrorTitle" width="720px">
      <el-alert type="warning" :closable="false" style="margin-bottom: 10px">
        以下 {{ importErrorRows.length }} 条记录存在问题，可修正后重新导入。
      </el-alert>
      <el-table :data="importErrorRows" border max-height="45vh" size="small">
        <el-table-column type="index" label="#" width="60" />
        <el-table-column prop="content" label="错误内容" min-width="400" show-overflow-tooltip />
      </el-table>
      <template #footer>
        <el-button @click="exportImportErrors">导出 Excel</el-button>
        <el-button type="primary" @click="importErrorVisible = false">关闭</el-button>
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
  type TaxCustomerInfo,
  type TaxU8RepairItem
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
const repairing = ref(false)

// 检查修复 U8 未修复列表弹窗
const unrepairVisible = ref(false)
const unrepairTitle = ref('')
const unrepairRows = ref<TaxU8RepairItem[]>([])

// 导入错误列表弹窗（与检查修复 U8 交互一致：表格 + 可导出）
const importErrorVisible = ref(false)
const importErrorTitle = ref('')
const importErrorRows = ref<{ content: string }[]>([])

// 列名映射配置
const columnMapVisible = ref(false)
const columnMapType = ref<'goods' | 'customer'>('goods')
const columnMapForm = ref<Record<string, string>>({})

async function openColumnMapDialog(type: 'goods' | 'customer') {
  columnMapType.value = type
  columnMapVisible.value = true
  columnMapForm.value = {}
  saving.value = true
  try {
    const res = await taxBatchInvoiceApi.getBaseDataColumnMap(type)
    columnMapForm.value = res.data ?? {}
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取列名映射失败')
  } finally {
    saving.value = false
  }
}

async function saveColumnMap() {
  saving.value = true
  try {
    await taxBatchInvoiceApi.saveBaseDataColumnMap(columnMapType.value, columnMapForm.value)
    columnMapVisible.value = false
    ElMessage.success('列名映射已保存')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存列名映射失败')
  } finally {
    saving.value = false
  }
}

// ---------- 检查修复 U8 cinvdefine5（以本地为准覆盖写，与保存/导入回写原则一致） ----------
async function repairGoodsU8() {
  try {
    await ElMessageBox.confirm(
      '将检查 U8 存货档案：把本地商品税收编码覆盖写回 U8 存货档案 cinvdefine5（以本地为准，有值也覆盖）。\nU8 中不存在的存货分类仅统计提示，不修改。是否继续？',
      '检查修复 U8',
      { type: 'warning', confirmButtonText: '开始检查修复', cancelButtonText: '取消' }
    )
  } catch {
    return
  }
  repairing.value = true
  try {
    const res = await taxBatchInvoiceApi.repairGoodsU8()
    const { repaired = 0, mismatch = 0, unrepaired = [] } = res.data ?? {}
    ElMessage.success(`U8 检查修复完成：回填 ${repaired} 条，未修复 ${mismatch} 条`)
    showUnrepair(unrepaired, '商品税收编码检查修复 U8 未修复列表')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '检查修复 U8 失败')
  } finally {
    repairing.value = false
  }
}

// ---------- 检查修复 U8 Customer（以本地为准覆盖写；匹配 0 行/同名仅统计不覆盖） ----------
async function repairCustomerU8() {
  try {
    await ElMessageBox.confirm(
      '将检查 U8 客户档案 Customer：按客户名称匹配，把本地客户开票信息（税号/地址/电话/开户行/账号/邮箱）覆盖写回 U8（以本地为准，有值也覆盖）。\n同名客户将全部更新；匹配不到的客户仅统计提示，不修改。是否继续？',
      '检查修复 U8',
      { type: 'warning', confirmButtonText: '开始检查修复', cancelButtonText: '取消' }
    )
  } catch {
    return
  }
  repairing.value = true
  try {
    const res = await taxBatchInvoiceApi.repairCustomerU8()
    const { repaired = 0, mismatch = 0, unrepaired = [] } = res.data ?? {}
    ElMessage.success(`U8 检查修复完成：回填 ${repaired} 条，未修复 ${mismatch} 条`)
    showUnrepair(unrepaired, '客户开票信息检查修复 U8 未修复列表')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '检查修复 U8 失败')
  } finally {
    repairing.value = false
  }
}

// 展示未修复明细（有未修复项才弹窗）
function showUnrepair(list: TaxU8RepairItem[], title: string) {
  if (!list || list.length === 0) return
  unrepairRows.value = list
  unrepairTitle.value = title
  unrepairVisible.value = true
}

// 导出未修复列表为 Excel
async function exportUnrepair() {
  try {
    const XLSX = await import('xlsx')
    const headers = ['主键', '本地期望值', 'U8 当前值', '原因']
    const dataRows = unrepairRows.value.map(r => [r.key, r.expected, r.u8Current ?? '', r.reasonText])
    const ws = XLSX.utils.aoa_to_sheet([headers, ...dataRows])
    const wb = XLSX.utils.book_new()
    XLSX.utils.book_append_sheet(wb, ws, '未修复列表')
    XLSX.writeFile(wb, `U8未修复列表_${new Date().toISOString().slice(0, 10)}.xlsx`)
    ElMessage.success('导出成功')
  } catch (e) {
    ElMessage.error('导出失败')
    console.warn('[TaxBaseData] 导出未修复列表失败', e)
  }
}

// 导出导入错误列表为 Excel
async function exportImportErrors() {
  try {
    const XLSX = await import('xlsx')
    const headers = ['序号', '错误内容']
    const dataRows = importErrorRows.value.map((r, i) => [i + 1, r.content])
    const ws = XLSX.utils.aoa_to_sheet([headers, ...dataRows])
    const wb = XLSX.utils.book_new()
    XLSX.utils.book_append_sheet(wb, ws, '导入错误')
    XLSX.writeFile(wb, `导入错误列表_${new Date().toISOString().slice(0, 10)}.xlsx`)
    ElMessage.success('导出成功')
  } catch (e) {
    ElMessage.error('导出失败')
    console.warn('[TaxBaseData] 导出导入错误列表失败', e)
  }
}

// ---------- 清空基础数据（仅税票管理员，需输入 CLEAR 二次确认） ----------
async function clearGoods() {
  await doClear('goods', '商品税收编码')
}

async function clearCustomers() {
  await doClear('customer', '客户开票信息')
}

async function doClear(type: 'goods' | 'customer', label: string) {
  try {
    const input = await ElMessageBox.prompt(
      `确定清空全部${label}吗？此操作不可恢复！\n请输入 CLEAR 确认：`,
      '清空确认',
      { type: 'warning', confirmButtonText: '确认清空', cancelButtonText: '取消', inputPlaceholder: 'CLEAR' }
    )
    if ((input.value ?? '').trim().toUpperCase() !== 'CLEAR') {
      ElMessage.warning('确认标记不正确，未执行清空')
      return
    }
  } catch {
    return
  }
  try {
    const res = await taxBatchInvoiceApi.clearBaseData(type, 'CLEAR')
    const deleted = res.data ?? 0
    ElMessage.success(`已清空${label}，共删除 ${deleted} 条`)
    if (type === 'goods') await loadGoods()
    else await loadCustomers()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '清空失败')
  }
}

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
    // 与检查修复 U8 交互一致：弹窗表格展示全部错误 + 可导出 Excel
    importErrorRows.value = errors.map(content => ({ content }))
    importErrorTitle.value = `${label}（${errors.length} 条问题）`
    importErrorVisible.value = true
    ElMessage.warning(summary)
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

/* 客户开票信息列表：单元格内容自动换行（长文本不省略、不悬浮提示） */
.cust-table :deep(.cell) {
  white-space: normal;
  word-break: break-all;
  line-height: 1.4;
}
</style>
