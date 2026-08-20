<template>
  <div class="sign-form-settings">
    <el-card shadow="never">
      <template #header>
        <span>签呈默认值设置</span>
      </template>

      <el-form :model="form" label-width="120px" v-loading="loading">
        <el-form-item label="默认地址（Add）">
          <el-input v-model="form.sign_default_address" type="textarea" :rows="2" style="max-width:420px" />
        </el-form-item>
        <el-form-item label="默认传真（Fax）">
          <el-input v-model="form.sign_default_fax" style="max-width:220px" />
        </el-form-item>
        <el-form-item label="默认电话（Tel）">
          <el-input v-model="form.sign_default_tel" style="max-width:220px" />
        </el-form-item>
        <el-form-item>
          <el-button type="primary" @click="handleSave" :loading="saving">保存设置</el-button>
          <el-button @click="loadConfig">重置</el-button>
        </el-form-item>
      </el-form>
    </el-card>

    <el-card shadow="never" style="margin-top:20px">
      <template #header>
        <span>模板导入/导出</span>
      </template>
      <p style="font-size:13px;color:#999;margin:0 0 12px 0">导出签呈模板文件，或在导入前预览效果，确认后再应用。</p>
      <div style="display:flex;gap:12px;">
        <el-button @click="handleExport" :loading="exporting">导出模板</el-button>
        <el-button type="primary" @click="triggerImport">导入模板</el-button>
        <input ref="fileInputRef" type="file" accept=".json" style="display:none" @change="handleFileSelected" />
      </div>
    </el-card>

    <!-- 动态预览弹窗 — 与模板设计器"预览"标签页同套编译渲染（Vue 运行时编译） -->
    <el-dialog v-model="dynamicPreviewVisible" title="模板预览" width="900px" top="5vh">
      <div class="preview-full-page">
        <DynamicFormRenderer
          v-model="previewData"
          :inline-html="importHtml"
          :inline-css="importCss"
        />
      </div>
      <template #footer>
        <el-button @click="dynamicPreviewVisible = false">关闭</el-button>
        <el-button type="primary" @click="handleImportApply" :loading="importing">确认应用</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { sysConfigApi, templateApi } from '@/api/signForm'
import DynamicFormRenderer from './components/DynamicFormRenderer.vue'
import { clearTemplateCache } from './utils/templateLoader'

const loading = ref(false)
const saving = ref(false)
const exporting = ref(false)
const importing = ref(false)
const fileInputRef = ref<HTMLInputElement | null>(null)
/** 动态预览弹窗（运行时编译渲染，与模板设计器预览同套逻辑） */
const dynamicPreviewVisible = ref(false)
const previewData = ref<Record<string, any>>({})
const importData = ref<any>(null)
const importHtml = ref('')
const importCss = ref('')

const form = reactive({
  sign_default_address: '',
  sign_default_fax: '',
  sign_default_tel: ''
})

async function loadConfig() {
  loading.value = true
  try {
    const res = await sysConfigApi.getAll()
    const items = res.data || []
    const getVal = (key: string) => items.find((i: any) => i.configKey === key)?.configValue ?? ''
    form.sign_default_address = getVal('sign_default_address') || '济南市历城区'
    form.sign_default_fax = getVal('sign_default_fax') || '0531-88639863'
    form.sign_default_tel = getVal('sign_default_tel') || '0531-88639870'
  } catch { /* ignore */ }
  finally { loading.value = false }
}

async function handleSave() {
  saving.value = true
  try {
    await sysConfigApi.update('sign_default_address', form.sign_default_address)
    await sysConfigApi.update('sign_default_fax', form.sign_default_fax)
    await sysConfigApi.update('sign_default_tel', form.sign_default_tel)
    ElMessage.success('签呈默认值已保存')
  } catch { /* ignore */ }
  finally { saving.value = false }
}

// ===== 模板导入导出 =====

async function handleExport() {
  exporting.value = true
  try {
    const res = await templateApi.export()
    const data = res.data
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `sign-form-template-${new Date().toISOString().slice(0, 10)}.json`
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    URL.revokeObjectURL(url)
    ElMessage.success('模板已导出')
  } catch { ElMessage.error('导出失败') }
  finally { exporting.value = false }
}

function triggerImport() {
  fileInputRef.value?.click()
}

async function handleFileSelected(e: Event) {
  const input = e.target as HTMLInputElement
  const file = input?.files?.[0]
  if (!file) return

  try {
    const text = await file.text()
    const data = JSON.parse(text)
    if (!data.layoutHtml) { ElMessage.warning('无效的模板文件：缺少 layoutHtml'); return }

    importData.value = data

    // 渲染预览（直接用导入的 HTML/CSS，不碰数据库）— 动态预览（Vue 运行时编译，效果真实）
    importHtml.value = data.layoutHtml
    importCss.value = data.layoutCss || ''
    dynamicPreviewVisible.value = true
  } catch (e: any) {
    ElMessage.error('文件解析失败: ' + (e?.message || '格式错误'))
  } finally {
    if (input) input.value = ''
  }
}

async function handleImportApply() {
  if (!importData.value) return
  importing.value = true
  try {
    await templateApi.importApply(importData.value)
    // 应用成功后立即清除模板缓存，避免新建签呈/编辑表单仍读到旧布局（30 秒版本检查窗口内不会自行刷新）
    clearTemplateCache('basic')
    ElMessage.success('模板已应用')
    dynamicPreviewVisible.value = false
    importData.value = null
    importHtml.value = ''
    importCss.value = ''
  } catch (e: any) {
    // C4 修复：拦截器已统一弹窗（handledByInterceptor 标记），此处仅对本地异常提示，避免重复弹窗
    if (!(e as any)?.handledByInterceptor) {
      ElMessage.error('应用失败: ' + ((e as any)?.message || '未知错误'))
    }
  }
  finally { importing.value = false }
}

onMounted(() => loadConfig())
</script>

<style scoped>
.sign-form-settings {
  max-width: 600px;
  margin: 0 auto;
}

/* ===== 动态预览弹窗（与模板设计器"预览"页样式一致） ===== */
.preview-full-page {
  height: 100%;
  overflow-y: auto;
  padding: 16px;
  background: #f0f2f5;
}
.preview-full-page :deep(.sign-form-renderer) {
  background: #fff;
  padding: 20px;
  max-width: 210mm;
  margin: 0 auto;
  box-shadow: 0 1px 4px rgba(0,0,0,0.1);
}
</style>

