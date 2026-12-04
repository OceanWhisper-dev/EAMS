<template>
  <div class="pdf-tool-page">
    <!-- 工具箱入口：新标签页打开当前生效版本（纯前端离线处理，页面不发任何请求） -->
    <el-card shadow="never" class="entry-card">
      <div class="entry-row">
        <div>
          <div class="entry-title">信创PDF工具箱（XCPDF）</div>
          <div class="entry-desc" v-if="manifest?.current">
            当前版本 {{ manifest.current }} · 44 项功能 · 纯前端本地处理，文件不上传服务器
          </div>
          <div class="entry-desc" v-else>尚未部署工具箱版本，请管理员上传</div>
        </div>
        <el-button type="primary" :disabled="!manifest?.current" @click="openToolbox">
          打开工具箱
        </el-button>
      </div>
    </el-card>

    <el-card shadow="never" v-permission="PERM['pdf-tool:manage']">
      <template #header>版本管理（保留最近 3 个版本）</template>

      <!-- 一键升级：服务器直取官网最新版；失败时提示走手动上传 -->
      <div class="action-row">
        <el-button :loading="checking" @click="onCheckLatest">检查官网最新版</el-button>
        <el-button type="primary" :loading="upgrading" @click="onUpgrade">一键升级</el-button>
        <el-upload
          :show-file-list="false"
          accept=".html"
          :before-upload="onBeforeUpload"
          :http-request="onUpload"
          style="display: inline-block; margin-left: 12px"
        >
          <el-button :loading="uploading">手动上传新版本</el-button>
        </el-upload>
        <span class="latest-hint" v-if="latestVersion">
          官网最新版：{{ latestVersion }}
          <el-tag v-if="isLocalLatest" type="success" size="small">已是最新</el-tag>
        </span>
      </div>

      <el-table :data="manifest?.versions ?? []" v-loading="loading">
        <el-table-column prop="version" label="版本号" width="120" />
        <el-table-column label="文件大小" width="120">
          <template #default="{ row }">{{ formatSize(row.sizeBytes) }}</template>
        </el-table-column>
        <el-table-column prop="updatedAt" label="入库时间" width="180" />
        <el-table-column label="状态" width="120">
          <template #default="{ row }">
            <el-tag v-if="row.version === manifest?.current" type="success" size="small">当前版本</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作">
          <template #default="{ row }">
            <el-button
              size="small"
              :disabled="row.version === manifest?.current"
              @click="onSwitch(row.version)"
            >切换使用</el-button>
            <el-button
              size="small"
              type="danger"
              :disabled="row.version === manifest?.current"
              @click="onDelete(row.version)"
            >删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref, computed } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { pdfToolApi, type PdfToolManifest } from '@/api/pdfTool'
import { PERM } from '@/permissions'
import request from '@/utils/request'

// PDF 工具箱版本管理：入口卡片（所有登录用户）+ 版本管理卡片（pdf-tool:manage 权限）
const manifest = ref<PdfToolManifest | null>(null)
const loading = ref(false)
const checking = ref(false)
const upgrading = ref(false)
const uploading = ref(false)
const latestVersion = ref<string | null>(null)

const isLocalLatest = computed(() =>
  !!latestVersion.value && manifest.value?.versions.some((v) => v.version === latestVersion.value)
)

async function load() {
  loading.value = true
  try {
    const res = await pdfToolApi.getManifest()
    manifest.value = res.data
  } finally {
    loading.value = false
  }
}

function openToolbox() {
  if (!manifest.value?.current) return
  // 带版本参数防缓存；文件为纯前端离线页面，无需鉴权
  window.open(`/tools/pdf-tool/${manifest.value.current}.html?v=${manifest.value.current}`, '_blank')
}

async function onCheckLatest() {
  checking.value = true
  try {
    const res = await pdfToolApi.checkLatest()
    latestVersion.value = res.data?.latestVersion ?? null
    if (!latestVersion.value) ElMessage.warning('无法访问官网，未获取到最新版本信息')
  } finally {
    checking.value = false
  }
}

async function onUpgrade() {
  upgrading.value = true
  try {
    const res = await pdfToolApi.upgrade()
    ElMessage.success((res as any).message || '升级完成')
    await load()
  } catch {
    /* 拦截器已统一提示（如直取失败提示走手动上传） */
  } finally {
    upgrading.value = false
  }
}

function onBeforeUpload(file: File) {
  if (!file.name.toLowerCase().endsWith('.html')) {
    ElMessage.error('请上传官网下载的工具箱 HTML 文件')
    return false
  }
  return true
}

async function onUpload(options: { file: File }) {
  uploading.value = true
  try {
    const res = await pdfToolApi.upload(options.file)
    ElMessage.success((res as any).message || '上传成功')
    await load()
  } catch {
    /* 拦截器已统一提示 */
  } finally {
    uploading.value = false
  }
}

async function onSwitch(version: string) {
  await request.post(`/system/pdf-tool/switch/${version}`)
  ElMessage.success(`已切换到 ${version}`)
  await load()
}

async function onDelete(version: string) {
  await ElMessageBox.confirm(`确定删除版本 ${version} 吗？`, '删除确认', { type: 'warning' })
  await pdfToolApi.delete(version)
  ElMessage.success(`已删除 ${version}`)
  await load()
}

function formatSize(bytes: number): string {
  if (bytes >= 1024 * 1024) return `${(bytes / 1024 / 1024).toFixed(1)} MB`
  return `${Math.ceil(bytes / 1024)} KB`
}

onMounted(load)
</script>

<style scoped>
.pdf-tool-page {
  display: flex;
  flex-direction: column;
  gap: 16px;
}
.entry-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.entry-title {
  font-size: 16px;
  font-weight: 600;
}
.entry-desc {
  font-size: 13px;
  color: var(--el-text-color-secondary);
  margin-top: 4px;
}
.action-row {
  display: flex;
  align-items: center;
  margin-bottom: 16px;
}
.latest-hint {
  margin-left: 12px;
  font-size: 13px;
  color: var(--el-text-color-secondary);
}
</style>
