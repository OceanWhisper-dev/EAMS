<template>
  <div class="del-dispatch-guard">
    <el-card>
      <template #header>
        <div class="card-header">
          <span>发货单删除保护</span>
          <el-tag :type="statusTagType" size="large">
            {{ protectionText }}
          </el-tag>
        </div>
      </template>

      <!-- 加载状态 -->
      <div v-if="loading" v-loading="true" class="loading-box" />

      <!-- 读取失败提示 -->
      <el-alert
        v-else-if="status.errorMessage"
        type="error"
        title="读取 ERP 状态失败"
        :description="status.errorMessage"
        show-icon
        :closable="false"
        class="status-alert"
      />

      <template v-else>
        <!-- 触发器不存在 -->
        <template v-if="!status.triggerExists">
          <el-empty description="ERP 库中未找到发货单删除保护触发器" />
          <div class="create-section">
            <el-alert
              type="warning"
              title="触发器缺失"
              description="系统可通过内置定义一键创建触发器（初始状态：禁止删除发货单）。创建前会检查历史库 ufdata_history 是否存在。"
              show-icon
              :closable="false"
            />
            <el-button type="primary" :loading="creating" @click="handleCreateTrigger">
              一键创建触发器
            </el-button>
          </div>
        </template>

        <!-- 触发器存在：状态 + 切换 -->
        <template v-else>
          <el-descriptions :column="2" border class="status-desc">
            <el-descriptions-item label="触发器">{{ status.triggerName }}</el-descriptions-item>
            <el-descriptions-item label="目标数据库">{{ status.database }}</el-descriptions-item>
            <el-descriptions-item label="当前状态">
              <el-tag :type="statusTagType">{{ protectionText }}</el-tag>
            </el-descriptions-item>
            <el-descriptions-item label="说明">
              {{ status.isProtectionEnabled ? 'ERP 中删除发货单将被阻止' : 'ERP 中允许删除发货单（删除前备份至历史库）' }}
            </el-descriptions-item>
          </el-descriptions>

          <div class="toggle-section">
            <el-switch
              v-model="protectionSwitch"
              :disabled="!canToggle"
              size="large"
              inline-prompt
              active-text="禁止删除"
              inactive-text="允许删除"
              @change="handleToggleChange"
            />
            <span class="toggle-hint">
              <el-icon><Warning /></el-icon>
              切换将执行 ALTER TRIGGER 修改 RAISERROR 行注释状态，操作会记入系统操作日志
            </span>
          </div>
        </template>
      </template>
    </el-card>

    <!-- 切换确认对话框（预览变更摘要） -->
    <el-dialog v-model="previewVisible" title="确认切换发货单删除保护" width="520px">
      <el-alert
        :type="preview.targetProtectionEnabled ? 'warning' : 'success'"
        :title="previewText"
        show-icon
        :closable="false"
        class="preview-alert"
      />
      <el-descriptions :column="1" border class="preview-desc">
        <el-descriptions-item label="当前状态">
          {{ preview.currentProtectionEnabled ? '禁止删除' : '允许删除' }}
        </el-descriptions-item>
        <el-descriptions-item label="目标状态">
          {{ preview.targetProtectionEnabled ? '禁止删除' : '允许删除' }}
        </el-descriptions-item>
        <el-descriptions-item label="变更摘要">{{ preview.summary }}</el-descriptions-item>
      </el-descriptions>
      <div v-if="preview.changedLines.length > 0" class="preview-lines">
        <div class="preview-lines-title">切换后的 RAISERROR 行：</div>
        <pre v-for="(line, i) in preview.changedLines" :key="i" class="preview-line">{{ line.trim() }}</pre>
      </div>
      <template #footer>
        <el-button @click="previewVisible = false">取消</el-button>
        <el-button type="primary" :loading="toggling" @click="confirmToggle">确认切换</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { Warning } from '@element-plus/icons-vue'
import { delDispatchApi, type DelDispatchStatus, type DelDispatchPreview } from '@/api/erp'

const loading = ref(false)
const creating = ref(false)
const toggling = ref(false)
const previewVisible = ref(false)

const status = ref<DelDispatchStatus>({
  triggerExists: false,
  isProtectionEnabled: false,
  database: '',
  triggerName: ''
})
const protectionSwitch = ref(false)
const preview = ref<DelDispatchPreview>({
  targetProtectionEnabled: false,
  currentProtectionEnabled: false,
  changedCount: 0,
  changedLines: [],
  summary: ''
})

const canToggle = computed(() => !loading.value && status.value.triggerExists)
const protectionText = computed(() =>
  status.value.isProtectionEnabled ? '禁止删除（已保护）' : '允许删除（未保护）'
)
const statusTagType = computed(() => (status.value.isProtectionEnabled ? 'danger' : 'success'))
const previewText = computed(() =>
  preview.value.targetProtectionEnabled ? '切换后：ERP 中将禁止删除发货单' : '切换后：ERP 中将允许删除发货单'
)

async function loadStatus() {
  loading.value = true
  try {
    const res = await delDispatchApi.getStatus()
    status.value = res.data ?? status.value
    protectionSwitch.value = status.value.isProtectionEnabled
  } catch {
    // error handled by interceptor
  } finally {
    loading.value = false
  }
}

async function handleToggleChange(enabled: boolean) {
  // 先恢复开关显示为当前状态，等待用户确认
  protectionSwitch.value = status.value.isProtectionEnabled
  try {
    const res = await delDispatchApi.previewToggle(enabled)
    preview.value = res.data ?? preview.value
    previewVisible.value = true
  } catch {
    // error handled by interceptor
  }
}

async function confirmToggle() {
  toggling.value = true
  try {
    const res = await delDispatchApi.toggle(preview.value.targetProtectionEnabled)
    ElMessage.success(res.message || '切换成功')
    previewVisible.value = false
    await loadStatus()
  } catch {
    // error handled by interceptor
  } finally {
    toggling.value = false
  }
}

async function handleCreateTrigger() {
  try {
    await ElMessageBox.confirm('确认创建发货单删除保护触发器？创建后初始状态为禁止删除。', '确认创建', {
      type: 'warning',
      confirmButtonText: '创建',
      cancelButtonText: '取消'
    })
  } catch {
    return // 用户取消
  }
  creating.value = true
  try {
    const res = await delDispatchApi.createTrigger()
    ElMessage.success(res.message || '触发器创建成功')
    await loadStatus()
  } catch {
    // error handled by interceptor
  } finally {
    creating.value = false
  }
}

onMounted(loadStatus)
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.loading-box {
  min-height: 120px;
}
.status-alert {
  margin-bottom: 12px;
}
.status-desc {
  margin-bottom: 16px;
}
.toggle-section {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 8px 0;
}
.toggle-hint {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: #909399;
  font-size: 13px;
}
.create-section {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 16px;
  padding: 8px 0;
}
.create-section .el-alert {
  width: 100%;
}
.preview-alert {
  margin-bottom: 12px;
}
.preview-desc {
  margin-bottom: 12px;
}
.preview-lines-title {
  font-size: 13px;
  color: #606266;
  margin-bottom: 6px;
}
.preview-line {
  background: #f5f7fa;
  border-radius: 4px;
  padding: 6px 10px;
  margin: 4px 0;
  font-family: Consolas, Monaco, monospace;
  font-size: 12px;
  white-space: pre-wrap;
  word-break: break-all;
}
</style>
