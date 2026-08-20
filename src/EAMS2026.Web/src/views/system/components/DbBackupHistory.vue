<template>
  <el-card class="box-card">
    <template #header>
      <div class="card-header">
        <span>备份历史</span>
        <el-button type="success" :loading="running" @click="runNow">立即备份</el-button>
      </div>
    </template>
    <el-table :data="rows" v-loading="loading" border stripe>
      <el-table-column prop="fileName" label="文件名" min-width="220" />
      <el-table-column label="大小" width="110" align="right">
        <template #default="{ row }">{{ formatSize(row.fileSize) }}</template>
      </el-table-column>
      <el-table-column label="状态" width="100" align="center">
        <template #default="{ row }">
          <el-tag :type="statusTagType(row.status)" size="small">{{ statusLabel(row.status) }}</el-tag>
        </template>
      </el-table-column>
      <el-table-column prop="message" label="说明" min-width="200" show-overflow-tooltip />
      <el-table-column label="时间" width="170">
        <template #default="{ row }">{{ formatTime(row.createdAt) }}</template>
      </el-table-column>
      <el-table-column label="操作" width="140" align="center" fixed="right">
        <template #default="{ row }">
          <el-button size="small" type="primary" link :disabled="row.status !== 'success'" @click="downloadBackup(row)">下载</el-button>
          <el-button size="small" type="danger" link :disabled="row.status !== 'success'" @click="restoreBackup(row)">恢复</el-button>
        </template>
      </el-table-column>
    </el-table>
    <el-pagination
      v-model:current-page="page"
      v-model:page-size="pageSize"
      :total="total"
      :page-sizes="[10, 20, 50]"
      layout="total, sizes, prev, pager, next"
      style="margin-top: 12px; justify-content: flex-end"
      @size-change="loadHistory"
      @current-change="loadHistory"
    />
  </el-card>
</template>

<script setup lang="ts">
import { ref, watch, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { dbBackupApi, type DbBackupHistoryRow } from '@/api/dbBackup'
import { formatSize, formatTime } from '@/composables/useDbBackup'

// Q1 拆分：备份历史卡片（自 loadHistory/手动备份/下载/恢复；外部变更通过 refreshKey 触发重载）
const props = defineProps<{ refreshKey: number }>()
const emit = defineEmits<{ (e: 'changed'): void }>()

const rows = ref<DbBackupHistoryRow[]>([])
const total = ref(0)
const page = ref(1)
const pageSize = ref(20)
const loading = ref(false)
const running = ref(false)

function statusLabel(s: string): string {
  if (s === 'success') return '成功'
  if (s === 'uploaded') return '已上传'
  return '失败'
}
function statusTagType(s: string): 'success' | 'warning' | 'danger' {
  if (s === 'success') return 'success'
  if (s === 'uploaded') return 'warning'
  return 'danger'
}

async function loadHistory() {
  loading.value = true
  try {
    const res = await dbBackupApi.getHistory({ page: page.value, pageSize: pageSize.value })
    rows.value = res.data?.rows || []
    total.value = res.data?.total || 0
  } catch {
    /* 拦截器已提示 */
  } finally {
    loading.value = false
  }
}

async function runNow() {
  running.value = true
  try {
    const res = await dbBackupApi.runNow()
    ElMessage.success(res.data || '备份已执行')
    emit('changed')
    await loadHistory()
  } catch {
    /* 拦截器已提示 */
  } finally {
    running.value = false
  }
}

// 下载备份文件（responseType blob → 触发浏览器下载）
// DB-DOWNLOAD 修复：api 封装已解包 response.data，res 本身就是 Blob（勿再取 res.data）
async function downloadBackup(row: DbBackupHistoryRow) {
  try {
    const res = await dbBackupApi.download(row.id)
    const blob = res as unknown as Blob
    if (!(blob instanceof Blob)) { ElMessage.error('下载失败：响应不是文件内容'); return }
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = row.fileName
    document.body.appendChild(a)
    a.click()
    document.body.removeChild(a)
    URL.revokeObjectURL(url)
  } catch {
    /* 拦截器已提示 */
  }
}

// DB-RESTORE：从备份历史恢复数据库（强确认；后端恢复前会自动备份当前库）
async function restoreBackup(row: DbBackupHistoryRow) {
  try {
    await ElMessageBox.confirm(
      `确定用「${row.fileName}」恢复当前数据库吗？\n\n⚠️ 恢复会用备份覆盖当前库全部数据，且不可撤销（恢复前系统会自动备份当前库，可在历史中回退）。`,
      '恢复数据库确认',
      { type: 'warning', confirmButtonText: '确认恢复', cancelButtonText: '取消' }
    )
  } catch {
    return // 用户取消
  }
  const btnMsg = ElMessage({ message: '正在恢复数据库，请稍候（恢复期间数据为覆盖状态）...', type: 'warning', duration: 0 })
  try {
    const res = await dbBackupApi.restore(row.id)
    btnMsg.close()
    ElMessage.success(res.data || '恢复完成')
    emit('changed')
  } catch {
    btnMsg.close()
    /* 拦截器已提示 */
  }
  await loadHistory()
}

watch(() => props.refreshKey, () => loadHistory())
onMounted(loadHistory)
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
</style>
