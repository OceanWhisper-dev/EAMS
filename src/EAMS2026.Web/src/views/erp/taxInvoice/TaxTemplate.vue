<template>
  <div class="tax-template">
    <el-card>
      <!-- 上传 -->
      <el-form inline>
        <el-form-item label="上传金税模板">
          <el-upload
            :auto-upload="false"
            :show-file-list="false"
            accept=".xlsx"
            :on-change="handleFileChange"
          >
            <el-button type="primary">选择模板 xlsx</el-button>
          </el-upload>
        </el-form-item>
        <el-form-item v-if="fileName">
          <span>{{ fileName }}</span>
          <el-button type="success" style="margin-left: 8px" :loading="uploading" @click="doUpload">上传并解析</el-button>
        </el-form-item>
      </el-form>

      <!-- 模板版本列表 -->
      <el-table :data="templates" border>
        <el-table-column prop="id" label="ID" width="70" />
        <el-table-column prop="name" label="模板名" min-width="140" />
        <el-table-column prop="versionNo" label="版本号" width="160" />
        <el-table-column prop="fileName" label="文件名" min-width="180" show-overflow-tooltip />
        <el-table-column prop="sheetCount" label="Sheet数" width="90" align="center" />
        <el-table-column label="生效" width="90" align="center">
          <template #default="scope">
            <el-tag v-if="scope.row.active" type="success" size="small">生效中</el-tag>
            <el-tag v-else type="info" size="small">停用</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="220" align="center">
          <template #default="scope">
            <el-button v-if="!scope.row.active" size="small" type="primary" link @click="activate(scope.row.id)">设为生效</el-button>
            <el-button size="small" type="warning" link @click="openMapping(scope.row)">列映射</el-button>
            <el-button size="small" type="danger" link @click="removeTemplate(scope.row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 列映射核对 -->
    <el-dialog v-model="mappingVisible" title="模板列映射核对" width="860px" top="4vh">
      <el-alert type="info" :closable="false" style="margin-bottom: 12px">
        已按字段字典自动匹配（AUTO）；未匹配列请人工选择结果集与字段，保存后生效。
      </el-alert>
      <el-table :data="currentMaps" border max-height="480">
        <el-table-column label="Sheet" width="190" align="center">
          <template #default="scope">{{ sheetNameOf(scope.row.sheetIndex) }}</template>
        </el-table-column>
        <el-table-column prop="templateColIdx" label="列号" width="70" align="center" />
        <el-table-column prop="templateCol" label="模板表头" min-width="160" show-overflow-tooltip />
        <el-table-column label="状态" width="90" align="center">
          <template #default="scope">
            <el-tag :type="scope.row.resultSet ? 'success' : 'danger'" size="small">
              {{ scope.row.resultSet ? '已映射' : '未映射' }}
            </el-tag>
          </template>
        </el-table-column>
        <el-table-column label="结果集" width="110" align="center">
          <template #default="scope">
            <el-select v-model="scope.row.resultSet" placeholder="结果集" clearable size="small">
              <el-option :value="1" label="1-发票明细" />
              <el-option :value="2" label="2-发票基本信息" />
              <el-option :value="3" label="3-销售方信息" />
            </el-select>
          </template>
        </el-table-column>
        <el-table-column label="源字段" min-width="180">
          <template #default="scope">
            <el-select
              v-model="scope.row.sourceField"
              placeholder="选择 SP 输出字段"
              clearable
              filterable
              size="small"
              style="width: 100%"
            >
              <el-option
                v-for="f in fieldDictOf(scope.row.resultSet)"
                :key="f.fieldName"
                :label="`${f.label} (${f.fieldName})`"
                :value="f.fieldName"
              />
            </el-select>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="mappingVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="saveMapping">保存映射</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox, type UploadFile } from 'element-plus'
import {
  taxBatchInvoiceApi,
  type TaxTemplate,
  type TaxTemplateColumnMap,
  type TaxFieldDict
} from '@/api/taxBatchInvoice'

const templates = ref<TaxTemplate[]>([])
const fileName = ref('')
const fileObj = ref<File | null>(null)
const uploading = ref(false)

const mappingVisible = ref(false)
const saving = ref(false)
const currentMaps = ref<TaxTemplateColumnMap[]>([])
const currentTemplateId = ref<number | null>(null)
const fieldDict = ref<TaxFieldDict[]>([])

function handleFileChange(uploadFile: UploadFile) {
  fileObj.value = uploadFile.raw ?? null
  fileName.value = uploadFile.name
}

async function loadTemplates() {
  const res = await taxBatchInvoiceApi.listTemplates()
  templates.value = res.data ?? []
}

async function loadFieldDict() {
  const res = await taxBatchInvoiceApi.listFieldDict()
  fieldDict.value = res.data ?? []
}

async function doUpload() {
  if (!fileObj.value) return
  uploading.value = true
  try {
    const res = await taxBatchInvoiceApi.uploadTemplate(fileObj.value)
    const draft = res.data!
    currentTemplateId.value = draft.id
    currentMaps.value = draft.columnMaps.map(m => ({ ...m }))
    mappingVisible.value = true
    fileName.value = ''
    fileObj.value = null
    await loadTemplates()
    ElMessage.success('模板解析完成，请核对列映射后保存')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '解析失败')
  } finally {
    uploading.value = false
  }
}

function openMapping(template: TaxTemplate) {
  currentTemplateId.value = template.id
  currentMaps.value = template.columnMaps.map(m => ({ ...m }))
  mappingVisible.value = true
}

function fieldDictOf(resultSet?: number | null) {
  if (!resultSet) return []
  return fieldDict.value.filter(f => f.resultSet === resultSet)
}

/** 业务 sheet 序号 → sheet 名（与模板 SheetNames 对齐；序号 1..N） */
function sheetNameOf(sheetIndex: number) {
  const t = templates.value.find(t => t.id === currentTemplateId.value)
  const names = t?.sheetNames ?? []
  return names[sheetIndex - 1] ?? `Sheet${sheetIndex}`
}

async function saveMapping() {
  if (!currentTemplateId.value) return
  saving.value = true
  try {
    const maps = currentMaps.value.map(m => ({
      templateId: currentTemplateId.value!,
      sheetIndex: m.sheetIndex,
      templateCol: m.templateCol,
      templateColIdx: m.templateColIdx,
      resultSet: m.resultSet ?? null,
      sourceField: m.sourceField ?? null,
      mapStatus: m.resultSet ? 'MANUAL' : 'AUTO'
    }))
    await taxBatchInvoiceApi.saveMapping(currentTemplateId.value, maps)
    mappingVisible.value = false
    await loadTemplates()
    ElMessage.success('列映射已保存')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存失败')
  } finally {
    saving.value = false
  }
}

async function activate(templateId: number) {
  await taxBatchInvoiceApi.activateTemplate(templateId)
  await loadTemplates()
  ElMessage.success('模板已设为生效版本')
}

async function removeTemplate(row: TaxTemplate) {
  try {
    await ElMessageBox.confirm(
      `确定删除模板「${row.name} (v${row.versionNo})」及其列映射吗？`,
      '删除确认',
      { type: 'warning', confirmButtonText: '删除', cancelButtonText: '取消' }
    )
  } catch {
    return // 用户取消
  }
  try {
    await taxBatchInvoiceApi.deleteTemplate(row.id)
    await loadTemplates()
    ElMessage.success('模板已删除')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '删除失败')
  }
}

onMounted(async () => {
  await loadTemplates()
  await loadFieldDict()
})
</script>
