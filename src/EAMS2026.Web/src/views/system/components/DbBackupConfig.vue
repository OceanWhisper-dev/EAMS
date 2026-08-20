<template>
  <el-card class="box-card" style="margin-bottom: 16px">
    <template #header>
      <div class="card-header">
        <span>数据库备份设置</span>
        <el-button type="primary" :loading="saving" @click="saveConfig">保存配置</el-button>
      </div>
    </template>
    <el-form label-width="140px" style="max-width: 640px">
      <el-form-item label="启用定时备份">
        <el-switch v-model="enabled" active-text="启用" inactive-text="停用" />
      </el-form-item>
      <el-form-item label="每日执行时刻">
        <el-time-select v-model="time" start="00:00" step="00:30" end="23:30" placeholder="选择时刻" style="width: 160px" />
      </el-form-item>
      <el-form-item label="保留份数">
        <el-input-number v-model="retention" :min="1" :max="90" />
        <span style="margin-left: 8px; color: #909399">超出后自动清理最旧备份</span>
      </el-form-item>
      <el-form-item label="备份目录（可选）">
        <el-input v-model="path" placeholder="留空使用默认目录（运行目录 backups/）" clearable />
      </el-form-item>
      <el-form-item label="远程备份目录（可选）">
        <el-input v-model="remoteDir" placeholder="数据库所在 LXC 备份目录（默认 /db/backups/eams）" clearable />
      </el-form-item>
      <el-form-item label="pg_dump 路径（可选）">
        <el-input v-model="pgDumpPath" placeholder="留空自动探测（Windows Scoop / Linux PATH）" clearable />
      </el-form-item>
      <el-form-item v-if="lastRunAt || lastResult" label="上次执行">
        <div style="line-height: 22px">
          <div>时间：{{ lastRunAt || '—' }}</div>
          <div>结果：{{ lastResult || '—' }}</div>
        </div>
      </el-form-item>
    </el-form>
  </el-card>
</template>

<script setup lang="ts">
import { ref, watch, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { dbBackupApi } from '@/api/dbBackup'

// Q1 拆分：数据库备份配置卡片（自 loadConfig/保存；外部变更通过 refreshKey 触发重载）
const props = defineProps<{ refreshKey: number }>()
defineEmits<{ (e: 'saved'): void }>()

const enabled = ref(false)
const time = ref('03:00')
const retention = ref(7)
const path = ref('')
const remoteDir = ref('')
const pgDumpPath = ref('')
const lastRunAt = ref('')
const lastResult = ref('')
const saving = ref(false)

async function loadConfig() {
  try {
    const res = await dbBackupApi.getConfig()
    const d = res.data
    enabled.value = d?.enabled === 'true'
    time.value = d?.time || '03:00'
    retention.value = Number(d?.retention || 7)
    path.value = d?.path || ''
    remoteDir.value = d?.remoteDir || ''
    pgDumpPath.value = d?.pgDumpPath || ''
    lastRunAt.value = d?.lastRunAt || ''
    lastResult.value = d?.lastResult || ''
  } catch {
    /* 拦截器已提示 */
  }
}

async function saveConfig() {
  saving.value = true
  try {
    await dbBackupApi.updateConfig({
      enabled: enabled.value ? 'true' : 'false',
      time: time.value,
      retention: String(retention.value),
      path: path.value,
      remoteDir: remoteDir.value,
      pgDumpPath: pgDumpPath.value
    })
    ElMessage.success('备份配置已保存')
  } catch {
    /* 拦截器已提示 */
  } finally {
    saving.value = false
  }
}

// Q4 修复：外部变更（备份/恢复）只刷新只读展示字段（lastRunAt/lastResult），
// 不覆盖用户正在编辑中的表单（enabled/time/retention/path/remoteDir/pgDumpPath）
async function refreshReadOnly() {
  try {
    const res = await dbBackupApi.getConfig()
    const d = res.data
    lastRunAt.value = d?.lastRunAt || ''
    lastResult.value = d?.lastResult || ''
  } catch {
    /* 拦截器已提示 */
  }
}

watch(() => props.refreshKey, () => refreshReadOnly())
onMounted(loadConfig)
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
</style>
