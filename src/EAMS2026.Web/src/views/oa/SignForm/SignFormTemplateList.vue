<template>
  <div class="sign-form-templates">
    <el-card shadow="never">
      <template #header>
        <div class="header-row">
          <span>显示模板</span>
          <el-button type="primary" size="small" @click="showDialog(null)">+ 新建模板</el-button>
        </div>
      </template>
      <el-table :data="list" v-loading="loading" stripe style="width:100%">
        <el-table-column prop="templateCode" label="模板编码" width="150" />
        <el-table-column prop="templateName" label="模板名称" width="150" />
        <el-table-column prop="category" label="分类" width="100">
          <template #default="{ row }"><el-tag size="small">{{ row.category }}</el-tag></template>
        </el-table-column>
        <el-table-column prop="version" label="版本" width="60" />
        <el-table-column label="启用" width="60">
          <template #default="{ row }">{{ row.isEnabled ? '✅' : '❌' }}</template>
        </el-table-column>
        <el-table-column label="系统" width="60">
          <template #default="{ row }">{{ row.isSystem ? '✅' : '' }}</template>
        </el-table-column>
        <el-table-column prop="updatedAt" label="更新时间" width="170">
          <template #default="{ row }">{{ fmt(row.updatedAt) }}</template>
        </el-table-column>
        <el-table-column label="操作" width="200" fixed="right">
          <template #default="{ row }">
            <el-button type="primary" link size="small" @click="openDesigner(row)">设计</el-button>
            <el-button type="primary" link size="small" @click="showDialog(row)">编辑</el-button>
            <el-button type="danger" link size="small" @click="handleDelete(row)" :disabled="row.isSystem">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 编辑弹窗 -->
    <el-dialog v-model="dialogVisible" :title="editing ? '编辑模板' : '新建模板'" width="800px">
      <el-form :model="form" label-width="100px" size="small">
        <el-form-item label="模板编码" v-if="!editing" required>
          <el-input v-model="form.templateCode" placeholder="英文编码如 invoice" />
        </el-form-item>
        <el-form-item label="模板名称" required>
          <el-input v-model="form.templateName" placeholder="如 开票申请" />
        </el-form-item>
        <el-form-item label="分类">
          <el-select v-model="form.category" style="width:200px">
            <el-option label="财务" value="finance" />
            <el-option label="采购" value="purchase" />
            <el-option label="价格" value="price" />
            <el-option label="物流" value="logistics" />
            <el-option label="其他" value="other" />
          </el-select>
        </el-form-item>
        <el-form-item label="启用">
          <el-switch v-model="form.isEnabled" />
        </el-form-item>
        <el-form-item label="字段配置(JSON)">
          <el-input v-model="form.fieldsConfig" type="textarea" :rows="10" class="json-editor" />
        </el-form-item>
        <el-form-item label="布局配置(JSON)">
          <el-input v-model="form.layoutConfig" type="textarea" :rows="4" class="json-editor" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleSave" :loading="saving">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage, ElMessageBox } from 'element-plus'
import { signFormApi } from '@/api/signForm'

const router = useRouter()

const loading = ref(false)
const saving = ref(false)
const list = ref<any[]>([])
const dialogVisible = ref(false)
const editing = ref<any>(null)

const form = ref({
  templateCode: '', templateName: '', category: 'other', isEnabled: true,
  fieldsConfig: '{}', layoutConfig: '{}'
})

function fmt(d: string) { return d ? d.slice(0, 16).replace('T', ' ') : '' }

async function loadData() {
  loading.value = true
  try {
    const res = await signFormApi.getTemplates()
    list.value = res.data || []
    // Also fetch disabled templates
    const allRes = await signFormApi.getAllTemplates?.()
    const all = allRes?.data || list.value
    if (all.length > list.value.length) list.value = all
  } catch { /* ignore */ }
  finally { loading.value = false }
}

async function handleSave() {
  if (!form.value.templateName) { ElMessage.warning('请输入模板名称'); return }
  saving.value = true
  try {
    if (editing.value) {
      await signFormApi.updateTemplate(editing.value.templateCode, {
        templateName: form.value.templateName,
        category: form.value.category,
        fieldsConfig: form.value.fieldsConfig,
        layoutConfig: form.value.layoutConfig,
        isEnabled: form.value.isEnabled
      })
      ElMessage.success('模板已更新')
    } else {
      if (!form.value.templateCode) { ElMessage.warning('请输入模板编码'); return }
      await signFormApi.createTemplate({ ...form.value })
      ElMessage.success('模板已创建')
    }
    dialogVisible.value = false
    loadData()
  } catch { /* ignore */ }
  finally { saving.value = false }
}

function showDialog(row: any) {
  editing.value = row
  if (row) {
    form.value = {
      templateCode: row.templateCode,
      templateName: row.templateName,
      category: row.category || 'other',
      isEnabled: row.isEnabled,
      fieldsConfig: row.fieldsConfig || '{}',
      layoutConfig: row.layoutConfig || '{}'
    }
  } else {
    form.value = { templateCode: '', templateName: '', category: 'other', isEnabled: true, fieldsConfig: '{}', layoutConfig: '{}' }
  }
  dialogVisible.value = true
}

function openDesigner(row: any) {
  router.push(`/oa/sign-templates/designer/${row.templateCode}`)
}

async function handleDelete(row: any) {
  try {
    await ElMessageBox.confirm(`确定删除模板"${row.templateName}"？`, '确认')
    await signFormApi.deleteTemplate(row.templateCode)
    ElMessage.success('已删除')
    loadData()
  } catch { /* ignore */ }
}

onMounted(loadData)
</script>

<style scoped>
.header-row { display: flex; justify-content: space-between; align-items: center; }
.json-editor textarea { font-family: 'Consolas', monospace; font-size: 13px; }
</style>
