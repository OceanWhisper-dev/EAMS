<script setup lang="ts">
import { ref, watch } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { eaiExchangeApi, EAI_IMPORT_PROCS, type EaiImportTestResult } from '@/api/eaiExchange'
import { PERM } from '@/permissions'

/**
 * 导入测试区（对齐旧 Form1 tabEaiImportTest）
 * Add/Edit/Delete 直接写 U8 单据：执行前强制二次确认；请求/响应全文由后端写日志。
 * XML 来源：查询测试/日志区「带入」（父组件经 props.xml 传入），也可直接粘贴。
 */
const props = defineProps<{
  accId: string
  vouchName: string
  senderAccounts: string[]
  xml: string
  /** 带入序号（每次父组件带入自增；即使 XML 相同也触发刷新） */
  xmlSeq: number
}>()

const importXml = ref(props.xml || '')
const proc = ref<string>('Add')
const senderAccId = ref('')
const executing = ref(false)
const result = ref<EaiImportTestResult | null>(null)

// 查询测试/日志带入：整块覆盖编辑框。面板在 lazy Tab 内首次挂载时 props.xml 可能已就绪
// （ref 初始化已覆盖该场景），后续每次带入靠 xmlSeq 变化触发（同值重复带入也能覆盖）。
watch(() => props.xmlSeq, () => {
  if (props.xml) importXml.value = props.xml
})

// 目标账套默认 = 当前查询账套（对齐旧 cmbImportAccID 初始项）
watch(() => props.accId, v => { if (!senderAccId.value) senderAccId.value = v })

async function execute() {
  if (!props.accId || !props.vouchName) {
    ElMessage.warning('请先在上方选择账套与单据')
    return
  }
  if (!importXml.value.trim()) {
    ElMessage.warning('待导入 XML 为空：请先执行查询测试或从日志带入')
    return
  }
  if (!senderAccId.value) {
    ElMessage.warning('请选择目标导入账套')
    return
  }

  try {
    await ElMessageBox.confirm(
      `将按「${proc.value}」把数据导入 U8 账套 ${senderAccId.value}（单据 ${props.vouchName}）。\n该操作直接写入 U8 单据，请确认 XML 内容无误！`,
      '导入确认',
      { confirmButtonText: '确认导入', cancelButtonText: '取消', type: 'warning' }
    )
  } catch {
    return // 用户取消
  }

  executing.value = true
  try {
    const res = await eaiExchangeApi.importTest({
      accId: props.accId,
      vouchName: props.vouchName,
      proc: proc.value,
      senderAccId: senderAccId.value,
      xml: importXml.value
    })
    result.value = res.data ?? null
    const r = res.data
    if (r?.success) {
      ElMessage.success(r.message ? `导入完成：${r.message}` : `导入完成：共 ${r.total} 条`)
    } else {
      ElMessage.error(r?.message ?? '导入未全部成功，详见原始响应与交换日志')
    }
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '导入失败')
  } finally {
    executing.value = false
  }
}
</script>

<template>
  <div>
    <div class="toolbar">
      <span class="label">操作</span>
      <el-select v-model="proc" style="width: 120px">
        <el-option v-for="p in EAI_IMPORT_PROCS" :key="p" :label="p" :value="p" />
      </el-select>
      <span class="label">目标账套</span>
      <el-select v-model="senderAccId" filterable style="width: 140px">
        <el-option v-for="a in senderAccounts" :key="a" :label="a" :value="a" />
      </el-select>
      <el-button v-permission="PERM['erp_eai:import']" type="danger" :loading="executing" @click="execute">执行导入</el-button>
      <span v-if="result" class="log-hint">日志 #{{ result.logId }}</span>
    </div>

    <el-alert
      type="warning"
      :closable="false"
      show-icon
      title="导入直接写 U8 单据（Add 新增 / Edit 修改 / Delete 删除），操作前请务必核对 XML；每次执行（含失败）均写入交换日志。"
      style="margin-bottom: 10px"
    />

    <el-divider content-position="left">待导入 XML</el-divider>
    <el-input v-model="importXml" type="textarea" :rows="10" placeholder="查询测试结果「带入导入测试」，或从日志回放带入，或直接粘贴" class="xml-box" />

    <template v-if="result">
      <el-divider content-position="left">导入结果</el-divider>
      <el-alert
        :type="result.success ? 'success' : 'error'"
        :title="result.message ?? (result.success ? '执行成功' : '执行未成功')"
        :description="result.total > 0 ? `共 ${result.total} 条记录：${result.succeedCount} 条成功，${result.failCount} 条失败` : undefined"
        :closable="false"
        show-icon
        style="margin-bottom: 8px"
      />
      <el-input :model-value="result.resultXml" type="textarea" :rows="8" readonly class="xml-box" />
    </template>
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  align-items: center;
  gap: 8px;
}
.label {
  font-size: 13px;
  font-weight: 500;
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
