<template>
  <div class="contact-mapping">
    <el-row :gutter="16">
      <el-col v-for="typ in types" :key="typ.key" :span="8">
        <el-card shadow="never">
          <template #header>
            <div class="card-header">
              <span>{{ typ.label }}</span>
              <el-button type="primary" size="small" @click="showAddDialog(typ.key)" :disabled="!availableLoaded">+ 添加</el-button>
            </div>
          </template>
          <div v-loading="pageLoading" element-loading-text="加载中...">
            <div v-for="item in mappedData[typ.key]" :key="item.id" class="contact-item">
              <div class="contact-info">
                <span class="contact-name">{{ item.employeeName }}</span>
                <span class="contact-dept">{{ item.department || '' }}</span>
              </div>
              <el-button type="danger" link size="small" @click="handleRemove(item)">✕</el-button>
            </div>
            <div v-if="mappedData[typ.key].length === 0 && !pageLoading" class="empty-state">暂无映射</div>
          </div>
        </el-card>
      </el-col>
    </el-row>

    <el-dialog v-model="dialogVisible" title="添加联系人" width="500px">
      <el-form label-width="90px" size="small">
        <el-form-item label="类型">
          <el-tag>{{ typeLabel(dialogType) }}</el-tag>
        </el-form-item>
        <el-radio-group v-model="addMode" style="margin-bottom:12px">
          <el-radio value="employee">从员工选择</el-radio>
          <el-radio value="manual">手动输入</el-radio>
        </el-radio-group>
        <template v-if="addMode === 'employee'">
          <el-form-item label="选择部门">
            <el-select v-model="selectedDeptId" filterable clearable placeholder="全部部门" style="width:100%" @change="onDeptChange">
              <el-option v-for="d in departments" :key="d.id" :label="d.name" :value="d.id" />
            </el-select>
          </el-form-item>
          <el-form-item label="选择员工" required>
            <el-select v-model="selectedEmployeeId" filterable placeholder="输入姓名搜索" style="width:100%"
              :loading="empLoading">
              <el-option v-for="e in filteredEmployees" :key="e.id"
                :label="`${e.name || '-'} (${e.departmentName || '无部门'})`" :value="e.id" />
              <div v-if="filteredEmployees.length === 0 && !empLoading" class="empty-options">暂无可选员工</div>
            </el-select>
          </el-form-item>
        </template>
        <template v-if="addMode === 'manual'">
          <el-form-item label="名称" required>
            <el-input v-model="manualName" placeholder="输入自定义名称" />
          </el-form-item>
          <el-form-item label="部门">
            <el-input v-model="manualDept" placeholder="部门名称（可选）" />
          </el-form-item>
        </template>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleAdd" :loading="saving">确认添加</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive, computed, onMounted } from 'vue'
import { ElMessage } from 'element-plus'
import { signFormApi } from '@/api/signForm'

const pageLoading = ref(true)
const saving = ref(false)
const empLoading = ref(false)
const dialogVisible = ref(false)
const dialogType = ref('receiver')
const selectedEmployeeId = ref<number>(0)
const selectedDeptId = ref<number | null>(null)
const allEmployees = ref<any[]>([])
const availableLoaded = ref(false)

// 部门列表（从员工数据中提取）
const departments = ref<any[]>([])

function buildDeptList(employees: any[]) {
  const seen = new Set<number>()
  const depts: any[] = []
  for (const e of employees) {
    if (e.departmentId != null && !seen.has(e.departmentId)) {
      seen.add(e.departmentId)
      depts.push({ id: e.departmentId, name: e.departmentName || `部门${e.departmentId}` })
    }
  }
  depts.sort((a: any, b: any) => a.name.localeCompare(b.name, 'zh'))
  departments.value = depts
}

const types = [
  { key: 'receiver', label: 'TO (接收)' },
  { key: 'attender', label: 'ATT (经办)' },
  { key: 'cc', label: 'CC (抄送)' }
]

const mappedData = reactive<Record<string, any[]>>({ receiver: [], attender: [], cc: [] })

// 添加模式相关
const addMode = ref<'employee' | 'manual'>('employee')
const manualName = ref('')
const manualDept = ref('')

// 按部门筛选员工，并排除当前类型已映射的员工
const filteredEmployees = computed(() => {
  let list = allEmployees.value
  // 按部门筛选
  if (selectedDeptId.value) {
    list = list.filter((e: any) => e.departmentId === selectedDeptId.value)
  }
  // 按当前对话框类型排除已映射的员工
  const mappedIds = new Set(
    mappedData[dialogType.value]
      .filter((m: any) => m.employeeId > 0)
      .map((m: any) => m.employeeId)
  )
  if (mappedIds.size > 0) {
    list = list.filter((e: any) => !mappedIds.has(e.id))
  }
  return list
})

function typeLabel(key: string) {
  const m: Record<string, string> = { receiver: 'TO (接收)', attender: 'ATT (经办)', cc: 'CC (抄送)' }
  return m[key] || key
}

async function loadAllData() {
  pageLoading.value = true
  try {
    const [recv, att, cc] = await Promise.all([
      signFormApi.getContactMappings('receiver'),
      signFormApi.getContactMappings('attender'),
      signFormApi.getContactMappings('cc')
    ])
    mappedData.receiver = Array.isArray(recv?.data) ? recv.data : []
    mappedData.attender = Array.isArray(att?.data) ? att.data : []
    mappedData.cc = Array.isArray(cc?.data) ? cc.data : []
  } catch (e: any) {
    console.warn('加载联系人映射失败:', e?.message || e)
  } finally {
    pageLoading.value = false
  }
}

async function loadAllEmployees() {
  empLoading.value = true
  try {
    const res = await signFormApi.getAvailableEmployees()
    const list: any[] = Array.isArray(res?.data) ? res.data : []
    allEmployees.value = list
    buildDeptList(list) // 从员工数据提取部门列表
    availableLoaded.value = true
  } catch (e: any) {
    console.warn('加载员工列表失败:', e?.message || e)
    allEmployees.value = []
  } finally {
    empLoading.value = false
  }
}

async function showAddDialog(type: string) {
  dialogType.value = type
  addMode.value = 'employee'
  selectedEmployeeId.value = 0
  selectedDeptId.value = null
  manualName.value = ''
  manualDept.value = ''
  dialogVisible.value = true
  if (!availableLoaded.value) await loadAllEmployees()
}

function onDeptChange() {
  selectedEmployeeId.value = 0 // 切换部门时清空已选员工
}

async function handleAdd() {
  saving.value = true
  try {
    if (addMode.value === 'employee') {
      if (!selectedEmployeeId.value) { ElMessage.warning('请选择员工'); return }
      await signFormApi.addContactMapping({ employeeId: selectedEmployeeId.value, contactType: dialogType.value })
    } else {
      if (!manualName.value) { ElMessage.warning('请输入名称'); return }
      await signFormApi.addContactMapping({ employeeId: 0, contactType: dialogType.value, manualName: manualName.value, manualDept: manualDept.value })
    }
    ElMessage.success('已添加')
    dialogVisible.value = false
    loadAllData()
  } catch (e: any) {
    ElMessage.error('添加失败: ' + (e?.message || '未知错误'))
  } finally {
    saving.value = false
  }
}

async function handleRemove(row: any) {
  try {
    await signFormApi.removeContactMapping(row.id)
    ElMessage.success('已移除')
    loadAllData()
  } catch { /* */ }
}

onMounted(async () => {
  await loadAllEmployees() // 预载员工列表，同时提取部门列表
  loadAllData()
})
</script>

<style scoped>
.card-header { display: flex; justify-content: space-between; align-items: center; }
.contact-item {
  display: flex; justify-content: space-between; align-items: center;
  padding: 8px 0; border-bottom: 1px solid #f0f0f0;
}
.contact-item:last-child { border-bottom: none; }
.contact-info { display: flex; flex-direction: column; }
.contact-name { font-size: 14px; font-weight: 500; }
.contact-dept { font-size: 12px; color: #999; margin-top: 2px; }
.empty-state { text-align: center; color: #999; padding: 24px 0; font-size: 13px; }
.empty-options { text-align: center; color: #999; padding: 12px; font-size: 13px; }
</style>
