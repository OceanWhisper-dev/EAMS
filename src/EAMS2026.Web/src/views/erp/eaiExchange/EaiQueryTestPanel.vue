<script setup lang="ts">
import { ref, shallowRef } from 'vue'
import { ElMessage } from 'element-plus'
import { eaiExchangeApi, type EaiQueryTestResult } from '@/api/eaiExchange'
import { PERM } from '@/permissions'

/**
 * 查询测试区（对齐旧 Form1 tabQueryTest）
 * 条件在服务端按 账套+单据 加载（本区不传条件），返回请求/响应 XML 全文预览。
 */
const props = defineProps<{
  accId: string
  vouchName: string
}>()

const emit = defineEmits<{ sendToImport: [xml: string] }>()

const mode = ref<'conditions' | 'script'>('conditions')
const executing = ref(false)
const result = shallowRef<EaiQueryTestResult | null>(null)

async function execute() {
  if (!props.accId || !props.vouchName) {
    ElMessage.warning('请先选择账套与单据')
    return
  }
  executing.value = true
  try {
    const res = await eaiExchangeApi.queryTest(props.accId, props.vouchName, mode.value)
    result.value = res.data ?? null
    ElMessage.success('查询完成')
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '查询失败')
  } finally {
    executing.value = false
  }
}

function toImport() {
  if (!result.value?.resultXml) {
    ElMessage.warning('查询结果为空，无法带入导入测试')
    return
  }
  emit('sendToImport', result.value.resultXml)
}
</script>

<template>
  <div>
    <div class="toolbar">
      <el-radio-group v-model="mode">
        <el-radio-button value="conditions">查询条件</el-radio-button>
        <el-radio-button value="script">SQL 脚本</el-radio-button>
      </el-radio-group>
      <el-button v-permission="PERM['erp_eai:query']" type="primary" :loading="executing" @click="execute">执行查询</el-button>
      <el-button v-if="result" type="success" plain @click="toImport">带入导入测试</el-button>
      <span v-if="result" class="log-hint">日志 #{{ result.logId }}</span>
    </div>

    <template v-if="result">
      <el-divider content-position="left">请求 XML</el-divider>
      <el-input :model-value="result.requestXml" type="textarea" :rows="8" readonly class="xml-box" />
      <el-divider content-position="left">响应 XML（已应用值替换）</el-divider>
      <el-input :model-value="result.resultXml" type="textarea" :rows="12" readonly class="xml-box" />
    </template>
    <el-empty v-else description="选择账套与单据后执行查询（条件取自「查询条件」区已保存内容）" />
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-bottom: 4px;
}
.log-hint {
  font-size: 12px;
  color: #909399;
}
.xml-box :deep(textarea) {
  font-family: Consolas, Monaco, monospace;
  font-size: 12px;
  white-space: pre;
}
</style>
