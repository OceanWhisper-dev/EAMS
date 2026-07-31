<template>
  <div class="monaco-wrap">
    <div ref="containerRef" class="monaco-container" />
    <template v-if="!loaded">
      <div class="monaco-fallback">
        <el-input
          v-model="localValue"
          type="textarea"
          :rows="20"
          class="code-textarea"
          @input="onInput"
        />
      </div>
    </template>
  </div>
</template>

<script setup lang="ts">
import { ref, watch, onMounted, onUnmounted, nextTick } from 'vue'

const props = defineProps<{
  modelValue: string
  language?: string
}>()

const emit = defineEmits<{
  'update:modelValue': [value: string]
}>()

const containerRef = ref<HTMLElement>()
const loaded = ref(false)
const localValue = ref(props.modelValue || '')

// 回退用 textarea
function onInput(val: string) {
  localValue.value = val
  emit('update:modelValue', val)
}

let editor: any = null
let monacoModule: any = null

onMounted(async () => {
  try {
    // 动态加载 Monaco Editor（ESM 方式引入）
    monacoModule = await import('monaco-editor')
    await nextTick()
    if (!containerRef.value) return

    editor = monacoModule.editor.create(containerRef.value, {
      value: props.modelValue || '',
      language: props.language || 'html',
      theme: 'vs',
      minimap: { enabled: false },
      automaticLayout: true,
      scrollBeyondLastLine: false,
      fontSize: 13,
      tabSize: 2,
      wordWrap: 'on'
    })

    editor.onDidChangeModelContent(() => {
      const val = editor.getValue()
      localValue.value = val
      emit('update:modelValue', val)
    })

    loaded.value = true
  } catch (e) {
    console.warn('[MonacoEditor] 加载失败，回退到文本编辑器:', e)
    // 回退到 textarea，loaded 保持 false
    loaded.value = false
  }
})

// 外部修改值同步到编辑器
watch(() => props.modelValue, (val) => {
  if (editor && val !== localValue.value) {
    editor.setValue(val || '')
  }
  localValue.value = val || ''
})

onUnmounted(() => {
  editor?.dispose()
})
</script>

<style scoped>
.monaco-wrap {
  position: relative;
  width: 100%;
  height: 100%;
  min-height: 400px;
}
.monaco-container {
  width: 100%;
  height: 100%;
  min-height: 400px;
}
.monaco-fallback {
  position: absolute;
  inset: 0;
}
.code-textarea :deep(textarea) {
  font-family: 'Consolas', 'Courier New', monospace !important;
  font-size: 13px !important;
  line-height: 1.5 !important;
}
</style>
