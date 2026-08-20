<template>
  <el-card class="box-card" style="margin-bottom: 16px">
    <template #header>
      <div class="card-header">
        <span>跨环境恢复（上传 .dump 备份文件）</span>
        <div>
          <el-upload
            :auto-upload="false"
            :show-file-list="false"
            accept=".dump,.backup"
            :before-upload="beforeUpload"
            :on-change="onFileChange"
          >
            <el-button>选择备份文件</el-button>
          </el-upload>
          <el-button v-if="uploadFile" type="primary" :loading="checking" style="margin-left: 8px" @click="checkUpload">检查备份文件</el-button>
          <el-button v-if="checkedResult?.valid" type="danger" :loading="restoring" style="margin-left: 8px" @click="confirmRestoreUpload">确认恢复</el-button>
        </div>
      </div>
    </template>
    <el-alert type="warning" :closable="false" style="margin-bottom: 12px">
      跨环境恢复会用上传的备份覆盖当前库全部数据（不可撤销；后端恢复前会自动备份当前库，可在历史中回退）。
      请先「检查备份文件」确认内容无误后再恢复。
    </el-alert>
    <div v-if="checkedResult" class="check-result">
      <el-descriptions :column="4" border size="small" style="margin-bottom: 8px">
        <el-descriptions-item label="文件">{{ checkedResult.fileName }}</el-descriptions-item>
        <el-descriptions-item label="大小">{{ formatSize(checkedResult.fileSize) }}</el-descriptions-item>
        <el-descriptions-item label="检查结果">
          <el-tag :type="checkedResult.valid ? 'success' : 'danger'" size="small">
            {{ checkedResult.valid ? '有效' : '无效' }}
          </el-tag>
        </el-descriptions-item>
        <el-descriptions-item label="对象总数">{{ checkedResult.totalObjects }}</el-descriptions-item>
        <el-descriptions-item label="表">{{ checkedResult.tables }}</el-descriptions-item>
        <el-descriptions-item label="数据表">{{ checkedResult.dataTables }}</el-descriptions-item>
        <el-descriptions-item label="序列">{{ checkedResult.sequences }}</el-descriptions-item>
        <el-descriptions-item label="索引">{{ checkedResult.indexes }}</el-descriptions-item>
      </el-descriptions>
      <el-collapse v-if="checkedResult.objects?.length">
        <el-collapse-item title="对象清单（前 50 条）">
          <div class="obj-list">
            <div v-for="(o, i) in checkedResult.objects" :key="i" class="obj-item">{{ o }}</div>
          </div>
        </el-collapse-item>
      </el-collapse>
    </div>
  </el-card>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { ElMessage, ElMessageBox, type UploadFile } from 'element-plus'
import { dbBackupApi, type DbBackupCheckResult } from '@/api/dbBackup'
import { formatSize } from '@/composables/useDbBackup'

// Q1 拆分：跨环境恢复卡片（上传 → 检查 → 确认恢复，自持状态）
const emit = defineEmits<{ (e: 'restored'): void }>()

const uploadFile = ref<File | null>(null)
const checkedResult = ref<DbBackupCheckResult | null>(null)
const checking = ref(false)
const restoring = ref(false)

// Q3 修复：before-upload 类型/大小校验（accept 仅浏览器提示，此处强制）
function beforeUpload(file: File): boolean {
  const ext = file.name.split('.').pop()?.toLowerCase() ?? ''
  if (!['dump', 'backup', 'gz'].includes(ext)) {
    ElMessage.warning('仅支持 .dump / .backup 备份文件')
    return false
  }
  if (file.size > 2 * 1024 * 1024 * 1024) {
    ElMessage.warning('备份文件超过 2GB 上限')
    return false
  }
  return true
}

// Q2 修复：重选文件时重置旧的检查结果
function onFileChange(f: UploadFile) {
  uploadFile.value = f.raw ?? null
  checkedResult.value = null
}

async function checkUpload() {
  if (!uploadFile.value) return
  checking.value = true
  checkedResult.value = null
  try {
    const up = await dbBackupApi.upload(uploadFile.value)
    const fileName = up.data?.fileName
    if (!fileName) { ElMessage.error('上传失败：未返回文件名'); return }
    const res = await dbBackupApi.checkUpload(fileName)
    checkedResult.value = res.data
    if (res.data?.valid) {
      ElMessage.success(`检查通过：共 ${res.data.totalObjects} 个对象（表 ${res.data.tables} / 数据表 ${res.data.dataTables} / 序列 ${res.data.sequences} / 索引 ${res.data.indexes}）`)
    } else {
      ElMessage.warning('检查未通过：文件无效或格式不正确')
    }
  } catch {
    /* 拦截器已提示 */
  } finally {
    checking.value = false
  }
}

async function confirmRestoreUpload() {
  const fileName = checkedResult.value?.fileName
  if (!fileName) return
  try {
    await ElMessageBox.confirm(
      `确定用上传文件「${fileName}」恢复当前数据库吗？\n\n⚠️ 恢复会用该备份覆盖当前库全部数据，且不可撤销（后端恢复前会自动备份当前库，可在历史中回退）。`,
      '跨环境恢复确认',
      { type: 'warning', confirmButtonText: '确认恢复', cancelButtonText: '取消' }
    )
  } catch {
    return // 用户取消
  }
  restoring.value = true
  const btnMsg = ElMessage({ message: '正在恢复数据库，请稍候（恢复期间数据为覆盖状态）...', type: 'warning', duration: 0 })
  try {
    const res = await dbBackupApi.restoreUpload(fileName)
    btnMsg.close()
    ElMessage.success(res.data || '恢复完成')
    emit('restored')
  } catch {
    btnMsg.close()
    /* 拦截器已提示 */
  } finally {
    restoring.value = false
  }
}
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.obj-item {
  font-size: 12px;
  line-height: 20px;
  font-family: monospace;
}
</style>
