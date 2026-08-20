<template>
  <template v-for="item in items" :key="item.code">
    <!-- 有子节点 → 子菜单容器（容器本身无 path，仅作分组） -->
    <el-sub-menu v-if="item.children && item.children.length > 0" :index="item.path || item.code">
      <template #title>
        <el-icon v-if="iconOf(item.icon)"><component :is="iconOf(item.icon)" /></el-icon>
        <span>{{ item.name }}</span>
      </template>
      <SidebarMenu :items="item.children" />
    </el-sub-menu>
    <!-- 叶子节点 → 菜单项（index 为前端路由 path） -->
    <el-menu-item v-else-if="item.path" :index="item.path">
      <el-icon v-if="iconOf(item.icon)"><component :is="iconOf(item.icon)" /></el-icon>
      <span>{{ item.name }}</span>
    </el-menu-item>
  </template>
</template>

<script setup lang="ts">
import type { MenuNode } from '@/stores/auth'
import { iconOf } from '@/utils/menuIcons'

defineProps<{ items: MenuNode[] }>()
</script>
