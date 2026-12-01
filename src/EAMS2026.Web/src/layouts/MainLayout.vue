<template>
  <el-container class="main-layout">
    <el-aside :width="isCollapsed ? '64px' : '220px'" class="sidebar">
      <div class="logo" :class="{ collapsed: isCollapsed }">
        <span v-if="!isCollapsed">EAMS2026</span>
        <span v-else>E</span>
      </div>
      <el-menu
        :default-active="route.path"
        :collapse="isCollapsed"
        background-color="#304156"
        text-color="#bfcbd9"
        active-text-color="#409eff"
        @select="handleMenuSelect"
      >
        <el-menu-item index="/dashboard">
          <el-icon><Odometer /></el-icon>
          <span>仪表盘</span>
        </el-menu-item>
        <!-- 动态菜单：由 /api/permission/my-menu 返回，super_admin 显示全部，其他用户按权限过滤 -->
        <SidebarMenu :items="authStore.menus" />
      </el-menu>
      <div class="sidebar-version">v0.9.26325.002</div>
    </el-aside>
    <el-container>
      <el-header class="header">
        <el-icon class="collapse-btn" @click="isCollapsed = !isCollapsed">
          <Fold v-if="!isCollapsed" />
          <Expand v-else />
        </el-icon>
        <div class="header-right">
          <!-- 统一消息中心：点击图标直达；下拉为快捷入口（hover 展开） -->
          <el-dropdown trigger="hover" @command="handleMsgCommand">
            <el-badge :value="unreadCount" :hidden="unreadCount === 0" class="msg-badge" @click="router.push('/message-center')">
              <el-icon class="msg-bell" :size="20"><Message /></el-icon>
            </el-badge>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item command="center">
                  <el-icon><ChatDotRound /></el-icon>
                  消息中心
                </el-dropdown-item>
                <el-dropdown-item command="inbox" divided>
                  <el-badge :value="unreadCount" :hidden="unreadCount === 0" style="margin-right: 8px;">
                    <el-icon><Message /></el-icon>
                  </el-badge>
                  收件箱
                </el-dropdown-item>
                <el-dropdown-item command="sent">
                  <el-icon><Promotion /></el-icon>
                  已发送
                </el-dropdown-item>
                <el-dropdown-item command="compose" divided>
                  <el-icon><Edit /></el-icon>
                  写消息
                </el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
          <el-dropdown @command="handleCommand">
            <span class="user-info">
              <el-icon><Avatar /></el-icon>
              {{ authStore.employeeName || authStore.username }}
              <el-icon><ArrowDown /></el-icon>
            </span>
            <template #dropdown>
              <el-dropdown-menu>
                <el-dropdown-item command="profile">个人信息</el-dropdown-item>
                <el-dropdown-item command="logout" divided>退出登录</el-dropdown-item>
              </el-dropdown-menu>
            </template>
          </el-dropdown>
        </div>
      </el-header>
      <TabBar />
      <el-main class="main-content">
        <router-view v-slot="{ Component }">
          <keep-alive :include="keepAliveNames">
            <component :is="Component" />
          </keep-alive>
        </router-view>
      </el-main>
    </el-container>
  </el-container>
</template>

<script setup lang="ts">
import { ref, computed, watch, onMounted, onUnmounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useTabsStore } from '@/stores/tabs'
import TabBar from '@/components/TabBar.vue'
import SidebarMenu from '@/components/SidebarMenu.vue'
import { messageApi } from '@/api/system'
import { Fold, Expand, ArrowDown, Odometer, Message, Promotion, Edit, Avatar, ChatDotRound } from '@element-plus/icons-vue'

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()
const tabsStore = useTabsStore()
const isCollapsed = ref(false)
const unreadCount = ref(0)

// R6 修复：keep-alive include 按「组件名」匹配（而非路由名）。
// SignFormCreate 与 SignFormEdit 共用 SignFormEdit.vue 组件，需将 create 路由名
// 映射为组件名，否则新建页永远匹配不到缓存名（每次离开状态丢失），与编辑页行为不一致。
const keepAliveNames = computed(() =>
  tabsStore.tabs.map(t => (t.name === 'SignFormCreate' ? 'SignFormEdit' : t.name))
)

watch(() => route.path, () => {
  tabsStore.addTab(route)
}, { immediate: true })
let pollTimer: ReturnType<typeof setInterval> | null = null
let pollFailCount = 0
const POLL_MAX_CONSECUTIVE_FAILURES = 5

async function fetchUnreadCount() {
  try {
    const res: any = await messageApi.getUnreadCount()
    unreadCount.value = res.data || 0
    pollFailCount = 0 // 成功即清零失败计数
  } catch {
    // C2 修复：失败仅跳过本次并计数，连续多次失败才停止轮询；
    // 原来一次失败即 clearInterval 永久停轮询（后端瞬时故障后图标再也不更新）
    pollFailCount++
    if (pollFailCount >= POLL_MAX_CONSECUTIVE_FAILURES && pollTimer) {
      clearInterval(pollTimer)
      pollTimer = null
    }
  }
}

function handleMsgCommand(command: string) {
  if (command === 'center') router.push('/message-center')
  else if (command === 'inbox') router.push('/message/inbox')
  else if (command === 'sent') router.push('/message/sent')
  else if (command === 'compose') router.push('/message/compose')
}

/**
 * 菜单点击导航（替代 el-menu :router="true" 的自动跳转）：
 * - 命中前端路由 → router.push，与原行为一致
 * - 未命中（静态站/外链，如 /gpo 政采订单）→ 新标签页打开，不离开当前应用
 * 注意：必须用 router.resolve 判断，不能用 getRoutes().some(path === index) 精确比较——
 * 带动态参数的路由（如 /erp/reports/designer/:id?、/erp/reports/view/:id）的 path 含占位符，
 * 与菜单存储的静态 path（/erp/reports/designer）不相等，会被误判为外链而新开标签页。
 */
function handleMenuSelect(index: string) {
  const isSpaRoute = router.resolve(index).matched.length > 0
  if (!isSpaRoute) {
    window.open(index, '_blank')
    return
  }
  router.push(index)
}

function handleCommand(command: string) {
  if (command === 'profile') {
    router.push('/profile')
  } else if (command === 'logout') {
    authStore.logout()
    router.push('/login')
  }
}

onMounted(() => {
  // 页面刷新后重新拉取动态菜单（登录流程已拉取，此处兜底）
  if (authStore.token && authStore.menus.length === 0) {
    authStore.loadMenus()
  }
  fetchUnreadCount()
  pollTimer = setInterval(fetchUnreadCount, 30000)
})

onUnmounted(() => {
  if (pollTimer) clearInterval(pollTimer)
})
</script>

<style scoped>
.main-layout { height: 100vh; }
.sidebar { background-color: #304156; transition: width 0.3s; overflow: hidden; display: flex; flex-direction: column; }
.sidebar .el-menu { flex: 1; overflow-y: auto; overflow-x: hidden; }
.sidebar .el-menu::-webkit-scrollbar { width: 4px; }
.sidebar .el-menu::-webkit-scrollbar-thumb { background: rgba(255,255,255,0.2); border-radius: 2px; }
.sidebar-version {
  height: 36px;
  display: flex;
  align-items: center;
  justify-content: center;
  color: rgba(255,255,255,0.4);
  font-size: 12px;
  border-top: 1px solid rgba(255,255,255,0.08);
  flex-shrink: 0;
}
.logo {
  height: 60px; display: flex; align-items: center; justify-content: center;
  color: #fff; font-size: 20px; font-weight: bold; letter-spacing: 2px;
  border-bottom: 1px solid rgba(255,255,255,0.1); transition: all 0.3s;
}
.logo.collapsed { font-size: 24px; }
.header {
  display: flex; align-items: center; justify-content: space-between;
  background: #fff; border-bottom: 1px solid #e6e6e6; padding: 0 20px;
}
.collapse-btn { font-size: 20px; cursor: pointer; }
.header-right { display: flex; align-items: center; gap: 16px; }
.user-info { display: flex; align-items: center; gap: 6px; cursor: pointer; color: #333; }
.msg-bell { cursor: pointer; color: #606266; }
.msg-bell:hover { color: #409eff; }
.msg-badge :deep(.el-badge__content) { top: 4px; right: 2px; }
.main-content { background: #f0f2f5; padding: 20px; overflow-y: auto; }
</style>
