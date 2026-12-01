<template>
  <div class="message-center">
    <el-tabs v-model="activeTab" class="center-tabs">
      <!-- Tab1：系统通知（复用通知列表组件，数据权限过滤） -->
      <el-tab-pane name="notify">
        <template #label>
          <span class="tab-label">
            系统通知
            <el-badge v-if="unreadMessages > 0" :value="unreadMessages" type="info" class="tab-badge" />
          </span>
        </template>
        <EventLog embedded />
      </el-tab-pane>

      <!-- Tab2：站内消息（复用收件箱组件） -->
      <el-tab-pane name="inbox">
        <template #label>
          <span class="tab-label">
            站内消息
            <el-badge v-if="unreadMessages > 0" :value="unreadMessages" class="tab-badge" />
          </span>
        </template>
        <Inbox embedded />
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { messageApi } from '@/api/system'
import EventLog from '@/views/notify/EventLog.vue'
import Inbox from '@/views/message/Inbox.vue'

/**
 * 统一消息中心（展示层整合，零新增后端接口）：
 * - Tab1 系统通知：notify 模块事件流（数据权限逐用户过滤，含通话结果/录音/送达状态）；
 * - Tab2 站内消息：message 模块收件箱（人工点对点消息）。
 * 两模块后端保持独立；将来通知框架独立拆出时，Tab1 换数据源即可。
 */
const activeTab = ref('notify')
const unreadMessages = ref(0)

onMounted(async () => {
  try {
    const res = await messageApi.getUnreadCount()
    unreadMessages.value = res.data || 0
  } catch {
    // error handled by interceptor
  }
})
</script>

<style scoped>
.message-center {
  padding: 12px;
}
.center-tabs :deep(.el-tabs__header) {
  margin-bottom: 12px;
}
.tab-label {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
.tab-badge {
  transform: translateY(-8px);
}
</style>
