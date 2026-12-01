<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { ElMessage } from 'element-plus'
import { eaiExchangeApi, type EaiReplaceRow, type EaiVouchNodeInfo } from '@/api/eaiExchange'

/**
 * 值替换规则配置区（对齐旧 Form1 tabValueReplacement）
 * 四种规则：来源节点（replFromNode 非空）＞ 正则 ＞ 整值（src='*'）＞ 文本 Replace；按序号从小到大执行。
 */
const props = defineProps<{
  accId: string
  vouchName: string
  nodes: EaiVouchNodeInfo[]
  editable: boolean
}>()

const rows = ref<EaiReplaceRow[]>([])
const loading = ref(false)

const nodeOptions = computed(() => props.nodes.map(n => ({ value: n.name, label: n.title ? `${n.title}（${n.name}）` : n.name })))

function addRow() {
  rows.value.push({
    id: 0,
    replNode: '',
    replSrc: '',
    replDes: '',
    replIsRegex: false,
    replFromNode: '',
    replIndex: rows.value.length + 1
  })
}

function delRow(idx: number) {
  rows.value.splice(idx, 1)
}

async function load() {
  rows.value = []
  if (!props.accId || !props.vouchName) return
  loading.value = true
  try {
    const res = await eaiExchangeApi.getReplaces(props.accId, props.vouchName)
    rows.value = res.data ?? []
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取替换规则失败')
  } finally {
    loading.value = false
  }
}

async function save() {
  if (!props.accId || !props.vouchName) return
  if (rows.value.some(r => !r.replNode)) {
    ElMessage.warning('存在未选择「替换节点」的规则行，请补全后保存')
    return
  }
  const missing = rows.value.find(r => !r.replFromNode && (!r.replSrc || !r.replDes))
  if (missing) {
    ElMessage.warning('源值与目标值为必填项（使用「来源节点」时可不填）；整值替换请将源值填为 *')
    return
  }
  try {
    await eaiExchangeApi.saveReplaces(props.accId, props.vouchName, rows.value)
    ElMessage.success('替换规则已保存')
    await load()
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存替换规则失败')
  }
}

watch(() => [props.accId, props.vouchName], () => void load(), { immediate: true })
</script>

<template>
  <div v-loading="loading">
    <el-alert
      type="info"
      :closable="false"
      show-icon
      title="规则在查询测试结果上生效。必填项：替换节点、源值、目标值（使用「来源节点」时源值/目标值可不填）；整值替换请将源值填为 *。执行顺序：来源节点 ＞ 正则 ＞ 整值（源值=*）＞ 文本替换；按序号从小到大执行。"
      style="margin-bottom: 10px"
    />

    <div class="toolbar">
      <el-button v-if="editable" type="primary" plain @click="addRow">新增规则行</el-button>
      <el-button v-if="editable" type="primary" @click="save">保存规则</el-button>
    </div>

    <el-table :data="rows" border size="small" empty-text="暂无规则，请新增规则行">
      <el-table-column label="序号" width="90">
        <template #default="{ row }">
          <el-input-number v-model="row.replIndex" :min="1" :max="999" controls-position="right" :disabled="!editable" style="width: 100%" />
        </template>
      </el-table-column>
      <el-table-column min-width="200">
        <template #header><span class="required">替换节点</span></template>
        <template #default="{ row }">
          <el-select v-model="row.replNode" filterable placeholder="选择节点" :disabled="!editable">
            <el-option v-for="n in nodeOptions" :key="n.value" :label="n.label" :value="n.value" />
          </el-select>
        </template>
      </el-table-column>
      <el-table-column label="来源节点" min-width="200">
        <template #default="{ row }">
          <el-select v-model="row.replFromNode" filterable clearable placeholder="留空=按源值替换" :disabled="!editable">
            <el-option v-for="n in nodeOptions" :key="n.value" :label="n.label" :value="n.value" />
          </el-select>
        </template>
      </el-table-column>
      <el-table-column min-width="130">
        <template #header><span class="required">源值</span></template>
        <template #default="{ row }">
          <el-input v-model="row.replSrc" :disabled="!editable" placeholder="必填；* = 整值替换" />
        </template>
      </el-table-column>
      <el-table-column min-width="130">
        <template #header><span class="required">目标值</span></template>
        <template #default="{ row }">
          <el-input v-model="row.replDes" :disabled="!editable" placeholder="必填" />
        </template>
      </el-table-column>
      <el-table-column label="正则" width="70">
        <template #default="{ row }">
          <el-switch v-model="row.replIsRegex" :disabled="!editable" />
        </template>
      </el-table-column>
      <el-table-column v-if="editable" label="操作" width="70" fixed="right">
        <template #default="{ $index }">
          <el-button link type="danger" @click="delRow($index)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  gap: 8px;
  margin-bottom: 10px;
}
.required::before {
  content: '*';
  color: var(--el-color-danger);
  margin-right: 4px;
}
</style>
