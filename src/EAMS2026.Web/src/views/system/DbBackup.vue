<template>
  <div class="db-backup-page">
    <!-- Q1 拆分：配置 / 跨环境恢复 / 历史 三个子组件，父组件仅组合与协调刷新 -->
    <DbBackupConfig :refresh-key="refreshKey" />
    <DbBackupUpload @restored="onChanged" />
    <DbBackupHistory :refresh-key="refreshKey" @changed="onChanged" />
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import DbBackupConfig from './components/DbBackupConfig.vue'
import DbBackupUpload from './components/DbBackupUpload.vue'
import DbBackupHistory from './components/DbBackupHistory.vue'

// DB-BACKUP 功能：系统设置 → 数据库备份（配置 + 历史 + 手动备份 + 跨环境恢复）
// 父组件薄壳：仅组合子组件；refreshKey 递增通知各子组件（watch）重载自身数据
const refreshKey = ref(0)
function onChanged() {
  refreshKey.value++
}
</script>
