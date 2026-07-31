<template>
  <div class="template-designer">
    <!-- 顶部工具栏 -->
    <div class="designer-toolbar">
      <span class="toolbar-title">
        <el-tag size="small" type="info">模板设计</el-tag>
        {{ templateName || templateCode || '新建模板' }}
      </span>
      <div style="flex:1" />
      <el-button size="small" type="primary" @click="handleSave" :loading="saving">保存模板</el-button>
    </div>

    <!-- 标签页：布局模板 / 样式 / 预览 -->
    <el-tabs v-model="activeTab" class="designer-tabs">
      <el-tab-pane label="布局模板" name="layout">
        <div class="html-editor-layout">
          <div class="html-editor-header">
            <span class="editor-label">layout_html — 布局模板（Vue 模板语法）</span>
            <div style="display:flex;gap:8px;">
              <el-button size="small" @click="loadDefaultLayout">恢复默认</el-button>
            </div>
          </div>
          <div class="html-editor-body">
            <MonacoEditor v-model="editLayoutHtml" language="html" />
          </div>
        </div>
      </el-tab-pane>

      <el-tab-pane label="样式" name="css">
        <div class="html-editor-layout">
          <div class="html-editor-header">
            <span class="editor-label">layout_css — 自定义样式</span>
            <el-button size="small" @click="loadDefaultCss">恢复默认</el-button>
          </div>
          <div class="html-editor-body">
            <MonacoEditor v-model="editLayoutCss" language="css" />
          </div>
        </div>
      </el-tab-pane>

      <el-tab-pane label="预览" name="preview">
        <div class="preview-full-page">
          <DynamicFormRenderer v-model="previewData" :template-code="templateCode || 'basic'" />
        </div>
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import { signFormApi } from '@/api/signForm'
import DynamicFormRenderer from './components/DynamicFormRenderer.vue'
import MonacoEditor from './components/MonacoEditor.vue'
import { DEFAULT_LAYOUT_HTML, DEFAULT_LAYOUT_CSS } from './utils/defaultLayout'

const route = useRoute()
const router = useRouter()

const templateCode = ref('')
const templateName = ref('')
const saving = ref(false)
const activeTab = ref('layout')

// ===== 预览数据 =====
const previewData = ref<Record<string, any>>({})

// ===== HTML / CSS 编辑 =====
const editLayoutHtml = ref('')
const editLayoutCss = ref('')
const originalHtml = ref('')
const originalCss = ref('')
/** 数据库中的字段配置 JSON（原样保留，保存时不覆盖） */
const originalFieldsConfig = ref('')
/** 数据库中的布局配置 JSON（原样保留，保存时不覆盖） */
const originalLayoutConfig = ref('')

// ===== 加载模板 =====
async function loadTemplate() {
  const code = route.params.templateCode as string
  if (!code) {
    templateCode.value = 'new_' + Date.now()
    editLayoutHtml.value = DEFAULT_LAYOUT_HTML
    editLayoutCss.value = DEFAULT_LAYOUT_CSS
    return
  }
  templateCode.value = code
  try {
    const res = await signFormApi.getTemplate(code)
    const tpl = res.data
    templateName.value = tpl?.templateName || code

    // 记录数据库中原有的字段/布局配置（保存时原样保留，避免覆盖）
    originalFieldsConfig.value = tpl?.fieldsConfig || ''
    originalLayoutConfig.value = tpl?.layoutConfig || ''

    // 加载布局 HTML / CSS
    originalHtml.value = tpl?.layoutHtml || ''
    originalCss.value = tpl?.layoutCss || ''
    editLayoutHtml.value = originalHtml.value || DEFAULT_LAYOUT_HTML
    editLayoutCss.value = originalCss.value || DEFAULT_LAYOUT_CSS
  } catch (e: any) {
    ElMessage.warning('模板加载失败: ' + (e?.message || '未知'))
    editLayoutHtml.value = DEFAULT_LAYOUT_HTML
    editLayoutCss.value = DEFAULT_LAYOUT_CSS
  }
}

// ===== 保存 =====
async function handleSave() {
  saving.value = true
  try {
    // 始终保存 layout_html / layout_css，确保 DB 中有值；字段配置/布局配置保留 DB 原值
    const saveHtml = editLayoutHtml.value || ''
    const saveCss = editLayoutCss.value || ''

    const payload: any = {
      fieldsConfig: originalFieldsConfig.value,
      layoutConfig: originalLayoutConfig.value,
      layoutHtml: saveHtml,
      layoutCss: saveCss,
      typeName: templateName.value,
      isEnabled: true,
      category: ''
    }

    await signFormApi.updateTemplate(templateCode.value, payload)
    ElMessage.success(`模板"${templateName.value || templateCode.value}"已保存`)
    originalHtml.value = saveHtml
    originalCss.value = saveCss
    // 清除缓存，下次加载时从 DB 重新获取
    const { clearTemplateCache } = await import('./utils/templateLoader')
    clearTemplateCache(templateCode.value)
  } catch (e: any) {
    ElMessage.error('保存失败: ' + (e?.message || '未知错误'))
  } finally {
    saving.value = false
  }
}

// ===== 恢复默认 =====
function loadDefaultLayout() {
  editLayoutHtml.value = DEFAULT_LAYOUT_HTML
  ElMessage.info('已恢复默认布局模板')
}

function loadDefaultCss() {
  editLayoutCss.value = DEFAULT_LAYOUT_CSS
  ElMessage.info('已恢复默认样式')
}

onMounted(() => loadTemplate())
</script>

<style scoped>
.template-designer {
  display: flex;
  flex-direction: column;
  height: 100%;
}

.designer-toolbar {
  display: flex;
  align-items: center;
  padding: 8px 16px;
  background: #fff;
  border-bottom: 1px solid #e6e6e6;
  gap: 8px;
  flex-shrink: 0;
}

.toolbar-title {
  font-size: 15px;
  font-weight: 600;
  color: #333;
  display: flex;
  align-items: center;
  gap: 8px;
}

.designer-tabs {
  flex: 1;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

.designer-tabs :deep(.el-tabs__content) {
  flex: 1;
  overflow: hidden;
}
.designer-tabs :deep(.el-tab-pane) {
  height: 100%;
}

/* ===== 字段设计全屏 ===== */
.designer-full {
  height: 100%;
  overflow: hidden;
  background: #f5f7fa;
}

/* ===== 预览页 ===== */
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

/* ===== HTML 编辑器布局 ===== */
.html-editor-layout {
  display: flex;
  flex-direction: column;
  height: 100%;
}
.html-editor-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 8px 12px;
  background: #fafafa;
  border-bottom: 1px solid #e6e6e6;
  flex-shrink: 0;
}
.editor-label {
  font-size: 13px;
  font-weight: 600;
  color: #666;
}
.html-editor-body {
  flex: 1;
  overflow: hidden;
}

/* ===== JSON 预览 ===== */
.json-viewer {
  font-family: 'Consolas', 'Courier New', monospace;
  font-size: 13px;
  background: #f5f7fa;
  padding: 16px;
  border-radius: 4px;
  max-height: 500px;
  overflow: auto;
  white-space: pre-wrap;
  word-break: break-all;
}

</style>
