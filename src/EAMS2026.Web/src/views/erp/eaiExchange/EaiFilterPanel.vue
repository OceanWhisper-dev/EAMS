<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { ElMessage } from 'element-plus'
import { eaiExchangeApi, EAI_COMP_OPTIONS, EAI_LINK_OPTIONS, type EaiFilterRow, type EaiVouchNodeInfo } from '@/api/eaiExchange'

/**
 * 查询条件配置区（对齐旧 Form1 tabQueryFilter + tabQueryScript）
 * · 逐条条件：整表保存（更新带 id、新增 id=0、删除未提交行）
 * · SQL 脚本：单条保存，与逐条条件互斥生效（脚本优先）
 */
const props = defineProps<{
  accId: string
  vouchName: string
  nodes: EaiVouchNodeInfo[]
  editable: boolean
}>()

const rows = ref<EaiFilterRow[]>([])
const script = ref('')
const loading = ref(false)

const fieldOptions = computed(() =>
  props.nodes
    .filter(n => !!n.field)
    .map(n => ({ value: n.field, label: n.title ? `${n.title}（${n.field}）` : n.field }))
)

function onFieldChange(row: EaiFilterRow) {
  row.filterDisplay = props.nodes.find(n => n.field === row.filterField)?.title ?? ''
}

function addRow() {
  rows.value.push({
    id: 0,
    filterField: '',
    filterComp: '=',
    filterValue: '',
    filterLink: rows.value.length === 0 ? '' : 'and',
    filterDisplay: ''
  })
}

function delRow(idx: number) {
  rows.value.splice(idx, 1)
}

async function load() {
  rows.value = []
  script.value = ''
  if (!props.accId || !props.vouchName) return
  loading.value = true
  try {
    const [filtersRes, scriptRes] = await Promise.all([
      eaiExchangeApi.getFilters(props.accId, props.vouchName),
      eaiExchangeApi.getWhereScript(props.accId, props.vouchName)
    ])
    rows.value = filtersRes.data ?? []
    script.value = scriptRes.data?.filterWhereScript ?? ''
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取查询条件失败')
  } finally {
    loading.value = false
  }
}

async function saveRows() {
  if (!props.accId || !props.vouchName) return
  if (rows.value.some(r => !r.filterField || !r.filterValue)) {
    ElMessage.warning('存在未填写「字段」或「值」的条件行，请补全后保存')
    return
  }
  try {
    await eaiExchangeApi.saveFilters(props.accId, props.vouchName, rows.value)
    ElMessage.success('查询条件已保存')
    await load()
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存查询条件失败')
  }
}

async function saveScript() {
  if (!props.accId || !props.vouchName) return
  try {
    await eaiExchangeApi.saveWhereScript(props.accId, props.vouchName, script.value || null)
    ElMessage.success('脚本条件已保存')
  } catch (e) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存脚本条件失败')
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
      title="逐条条件与 SQL 脚本二选一生效：设置了 SQL 脚本时按脚本查询；条件原样发往 U8 EAI，不在本系统执行。"
      style="margin-bottom: 10px"
    />

    <div class="toolbar">
      <el-button v-if="editable" type="primary" plain @click="addRow">新增条件行</el-button>
      <el-button v-if="editable" type="primary" @click="saveRows">保存条件</el-button>
    </div>

    <el-table :data="rows" border size="small" empty-text="暂无条件，请新增条件行">
      <el-table-column label="字段" min-width="220">
        <template #default="{ row }">
          <el-select v-model="row.filterField" filterable placeholder="选择字段" :disabled="!editable" @change="onFieldChange(row)">
            <el-option v-for="f in fieldOptions" :key="f.value" :label="f.label" :value="f.value" />
          </el-select>
        </template>
      </el-table-column>
      <el-table-column label="比较符" width="110">
        <template #default="{ row }">
          <el-select v-model="row.filterComp" :disabled="!editable">
            <el-option v-for="c in EAI_COMP_OPTIONS" :key="c" :label="c" :value="c" />
          </el-select>
        </template>
      </el-table-column>
      <el-table-column label="值" min-width="160">
        <template #default="{ row }">
          <el-input v-model="row.filterValue" :disabled="!editable" placeholder="值（日期自动格式化）" />
        </template>
      </el-table-column>
      <el-table-column label="连接符" width="110">
        <template #default="{ row }">
          <el-select v-model="row.filterLink" :disabled="!editable">
            <el-option v-for="l in EAI_LINK_OPTIONS" :key="l" :label="l || '（无）'" :value="l" />
          </el-select>
        </template>
      </el-table-column>
      <el-table-column label="显示名" min-width="140">
        <template #default="{ row }">
          <el-input v-model="row.filterDisplay" :disabled="!editable" placeholder="自动带出，可改" />
        </template>
      </el-table-column>
      <el-table-column v-if="editable" label="操作" width="70" fixed="right">
        <template #default="{ $index }">
          <el-button link type="danger" @click="delRow($index)">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <el-divider content-position="left">SQL 脚本条件（优先生效）</el-divider>
    <el-input
      v-model="script"
      type="textarea"
      :rows="4"
      :disabled="!editable"
      placeholder="整段 where 脚本，如：dtvdate>='2026-01-01' AND cTVMemo not like '%结账不用动%'（保存时换行折叠为空格）"
    />
    <div class="toolbar" v-if="editable">
      <el-button type="primary" @click="saveScript">保存脚本</el-button>
    </div>
  </div>
</template>

<style scoped>
.toolbar {
  display: flex;
  gap: 8px;
  margin-bottom: 10px;
}
</style>
