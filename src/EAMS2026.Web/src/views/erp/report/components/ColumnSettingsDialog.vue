<template>
  <el-dialog
    :model-value="visible"
    title="列设置"
    width="560px"
    @update:model-value="emit('update:visible', $event)"
  >
    <div class="column-settings-body">
      <div class="column-settings-hint">拖动列名可调整顺序，勾选控制可见性</div>
      <div ref="columnSortRef" class="column-sort-list">
        <div v-for="col in columns" :key="col.field" class="column-sort-item" :data-field="col.field">
          <el-checkbox
            :model-value="visibility[col.field] !== false"
            @change="(val: string | number | boolean) => emit('visibility-change', col.field, !!val)"
          />
          <span class="column-drag-handle">⠿</span>
          <span class="column-name">{{ col.title || col.field }}</span>
        </div>
      </div>
    </div>
    <template #footer>
      <el-button @click="emit('update:visible', false)">关闭</el-button>
    </template>
  </el-dialog>
</template>

<script setup lang="ts">
import { ref, watch, onUnmounted, nextTick } from 'vue'
import Sortable from 'sortablejs'
import type { ReportColumnDto } from '@/api/report'

const props = defineProps<{
  visible: boolean
  columns: ReportColumnDto[]
  visibility: Record<string, boolean>
}>()

const emit = defineEmits<{
  'update:visible': [value: boolean]
  /** 勾选变化：字段名 + 新可见性 */
  'visibility-change': [field: string, value: boolean]
  /** 拖拽排序完成：新的字段顺序 */
  reorder: [fields: string[]]
}>()

const columnSortRef = ref<HTMLDivElement | null>(null)
let sortableInstance: Sortable | null = null

/** 初始化拖拽排序 */
function initColumnSort() {
  if (!columnSortRef.value) return
  if (sortableInstance) sortableInstance.destroy()
  sortableInstance = new Sortable(columnSortRef.value, {
    handle: '.column-drag-handle',
    animation: 150,
    onEnd: () => {
      // 根据拖拽后的 DOM 顺序生成新字段顺序
      const items = columnSortRef.value!.querySelectorAll('.column-sort-item')
      const newOrder: string[] = []
      items.forEach(el => {
        const field = (el as HTMLElement).dataset.field
        if (field) newOrder.push(field)
      })
      emit('reorder', newOrder)
    }
  })
}

watch(() => props.visible, (val) => {
  if (val) {
    // DOM 渲染完成后初始化拖拽
    nextTick(() => initColumnSort())
  }
})

onUnmounted(() => {
  sortableInstance?.destroy()
})
</script>

<style scoped>
.column-settings-body {
  padding: 4px 0;
}
.column-settings-hint {
  font-size: 13px;
  color: #909399;
  margin-bottom: 10px;
}
.column-sort-list {
  max-height: 420px;
  overflow-y: auto;
}
.column-sort-item {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px 10px;
  border: 1px solid #ebeef5;
  border-radius: 4px;
  margin-bottom: 6px;
  background: #fff;
  cursor: default;
}
.column-sort-item:hover {
  border-color: #409eff;
  box-shadow: 0 1px 4px rgba(64, 158, 255, 0.12);
}
.column-drag-handle {
  cursor: grab;
  color: #c0c4cc;
  font-size: 16px;
  user-select: none;
  line-height: 1;
}
.column-drag-handle:active {
  cursor: grabbing;
}
.column-name {
  font-weight: 500;
  font-size: 14px;
  flex: 1;
}
</style>
