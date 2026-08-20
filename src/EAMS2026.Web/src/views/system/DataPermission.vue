<template>
  <div>
    <div class="page-header">
      <h3>数据权限配置</h3>
      <div class="header-actions">
        <el-button type="primary" @click="openCreate">新增配置</el-button>
      </div>
    </div>
    <el-card>
      <el-alert
        title="按角色×模块配置数据范围：全部数据 / 本部门 / 本部门及以下 / 仅本人 / 自定义目标"
        type="info" show-icon :closable="false" style="margin-bottom:16px" />
      <el-table :data="tableData" border v-loading="loading">
        <el-table-column prop="roleName" label="角色名称" min-width="150" />
        <el-table-column label="模块" width="120">
          <template #default="{ row }">
            {{ moduleLabel(row.module) }}
          </template>
        </el-table-column>
        <el-table-column label="适用部门" width="130">
          <template #default="{ row }">
            <el-tag v-if="row.departmentId" size="small" type="info">{{ deptNameMap[row.departmentId] || `部门#${row.departmentId}` }}</el-tag>
            <span v-else>全局</span>
          </template>
        </el-table-column>
        <el-table-column label="数据范围" width="150">
          <template #default="{ row }">
            {{ scopeLabel(row.dataScope) }}
          </template>
        </el-table-column>
        <el-table-column label="目标详情" min-width="200">
          <template #default="{ row }">
            <template v-if="row.dataScope === 'CUSTOM'">
              <el-tag size="small" type="warning">{{ targetTypeLabel(row.targetType) }}</el-tag>
              <span style="margin-left:8px">{{ (row.targetIds || []).length }} 项</span>
            </template>
            <span v-else>-</span>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="160">
          <template #default="{ row }">
            <el-button size="small" type="primary" link @click="openEdit(row)">编辑</el-button>
            <el-button size="small" type="danger" link @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <!-- 新增/编辑弹窗 -->
    <el-dialog v-model="dialogVisible" :title="editingId ? '编辑数据权限' : '新增数据权限'" width="560px">
      <el-form :model="form" label-width="90px">
        <el-form-item label="角色" required>
          <el-select v-model="form.roleId" placeholder="选择角色" style="width: 100%" :disabled="!!editingId">
            <el-option v-for="role in roles" :key="role.id" :label="role.name" :value="role.id" />
          </el-select>
        </el-form-item>
        <el-form-item label="模块" required>
          <el-select v-model="form.module" placeholder="选择模块" style="width: 100%" :disabled="!!editingId">
            <el-option v-for="m in moduleOptions" :key="m.value" :label="m.label" :value="m.value" />
          </el-select>
        </el-form-item>
        <el-form-item label="适用部门">
          <el-select v-model="form.departmentId" placeholder="全局（不选）" clearable style="width: 100%">
            <el-option v-for="d in flatDepartments" :key="d.id" :label="d.name" :value="d.id" />
          </el-select>
          <div class="form-tip">不选 = 全局规则（该角色所有用户生效）；选择部门 = 仅该部门用户生效（可与全局规则并集）</div>
        </el-form-item>
        <el-form-item label="数据范围" required>
          <el-select v-model="form.dataScope" placeholder="选择数据范围" style="width: 100%" @change="onScopeChange">
            <el-option v-for="s in scopeOptions" :key="s.value" :label="s.label" :value="s.value" />
          </el-select>
        </el-form-item>

        <!-- CUSTOM 目标选择 -->
        <template v-if="form.dataScope === 'CUSTOM'">
          <el-form-item label="目标类型" required>
            <el-radio-group v-model="form.targetType">
              <el-radio-button label="department">部门</el-radio-button>
              <el-radio-button v-if="supportsEmployeeTarget" label="employee">员工</el-radio-button>
              <el-radio-button v-if="supportsSalespersonTarget" label="salesperson">销售员</el-radio-button>
            </el-radio-group>
          </el-form-item>
          <el-form-item label="目标列表" required>
            <!-- 部门树 -->
            <el-tree
              v-if="form.targetType === 'department'"
              ref="deptTreeRef"
              :data="departmentTree"
              show-checkbox
              node-key="id"
              :props="{ label: 'name', children: 'children' }"
              default-expand-all
              style="max-height: 260px; overflow-y: auto; width: 100%; border: 1px solid #dcdfe6; border-radius: 4px; padding: 8px;"
            />
            <!-- 员工多选 -->
            <el-select
              v-else-if="form.targetType === 'employee'"
              v-model="form.targetIds"
              multiple filterable placeholder="选择员工" style="width: 100%"
            >
              <el-option v-for="emp in employees" :key="emp.id" :label="emp.name" :value="String(emp.id)" />
            </el-select>
            <!-- 销售员多选 -->
            <el-select
              v-else
              v-model="form.targetIds"
              multiple filterable placeholder="选择销售员" style="width: 100%"
            >
              <el-option v-for="sp in salespersons" :key="sp.code" :label="sp.name" :value="sp.code" />
            </el-select>
          </el-form-item>
        </template>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, nextTick } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { attendanceApi } from '@/api/attendance'
import { departmentApi, employeeApi, type DepartmentData, type EmployeeData, type RoleData } from '@/api/system'

// Q2-any 收敛：数据权限规则行接口（字段按模板使用抽取）
interface DataPermissionRow {
  id: number
  roleId: number
  roleName?: string
  module: string
  dataScope: string
  targetType: string
  departmentId?: number
  targetIds?: string
}
import { vouchModifyApi } from '@/api/erp'

const loading = ref(false)
const saving = ref(false)
const roles = ref<RoleData[]>([])
const tableData = ref<DataPermissionRow[]>([])

const dialogVisible = ref(false)
const editingId = ref<number | null>(null)
const form = ref({ roleId: null as number | null, module: 'attendance', departmentId: null as number | null, dataScope: '', targetType: 'department', targetIds: [] as number[] })
const deptTreeRef = ref<{ getCheckedKeys: () => (string | number)[]; getHalfCheckedKeys: () => (string | number)[]; setCheckedKeys: (keys: (string | number)[]) => void } | null>(null)

const departmentTree = ref<DepartmentData[]>([])
const employees = ref<EmployeeData[]>([])
const salespersons = ref<{ code: string; name: string }[]>([])
// 模块清单：从后端注册表接口自枚举（方案 A：新增模块无需改前端）
const modules = ref<{ code: string; name: string; targetTypes: string[]; denyByDefault: boolean }[]>([])
const moduleOptions = computed(() =>
  modules.value.map(m => ({ value: m.code, label: m.name }))
)
const scopeOptions = [
  { value: 'ALL', label: '全部数据' },
  { value: 'DEPARTMENT', label: '本部门数据' },
  { value: 'DEPT_AND_CHILDREN', label: '本部门及以下' },
  { value: 'SELF', label: '仅本人数据' },
  { value: 'CUSTOM', label: '自定义目标' }
]

const moduleLabel = (m: string) => moduleOptions.value.find(o => o.value === m)?.label || m
const scopeLabel = (s: string) => scopeOptions.find(o => o.value === s)?.label || s
// 当前模块支持的目标类型（CUSTOM 档），来自后端注册表
const currentTargetTypes = computed(() =>
  modules.value.find(m => m.code === form.value.module)?.targetTypes || ['department']
)
// 销售员目标支持（注册表 targetTypes 含 salesperson）
const supportsSalespersonTarget = computed(() => currentTargetTypes.value.includes('salesperson'))
// 员工目标支持（注册表 targetTypes 含 employee）
const supportsEmployeeTarget = computed(() => currentTargetTypes.value.includes('employee'))
const targetTypeLabel = (t: string) =>
  t === 'department' ? '部门' : t === 'employee' ? '员工' : t === 'salesperson' ? '销售员' : t || ''

// 部门平铺列表（适用部门下拉用）+ 名称映射（表格展示用）
const flatDepartments = computed(() => {
  const result: { id: number; name: string }[] = []
  const walk = (nodes: any[]) => {
    for (const n of nodes || []) {
      result.push({ id: n.id, name: n.name })
      if (n.children?.length) walk(n.children)
    }
  }
  walk(departmentTree.value)
  return result
})
const deptNameMap = computed<Record<number, string>>(() => {
  const map: Record<number, string> = {}
  for (const d of flatDepartments.value) map[d.id] = d.name
  return map
})

async function loadData() {
  loading.value = true
  try {
    const [rolesRes, rulesRes] = await Promise.all([
      attendanceApi.getDataPermissionRoles(),
      attendanceApi.getAllDataPermissionRules()
    ])
    roles.value = rolesRes.data || []
    const rules = rulesRes.data || []
    const roleMap = new Map<number, string>()
    for (const r of roles.value)
      if (r.id !== undefined) roleMap.set(r.id, r.name)

    tableData.value = rules.map((r: any) => ({
      id: r.id,
      roleId: r.roleId,
      roleName: roleMap.get(r.roleId) || `角色#${r.roleId}`,
      module: r.module,
      departmentId: r.departmentId ?? null,
      dataScope: r.dataScope,
      targetType: r.targetType || '',
      targetIds: r.targetIds || []
    }))
  } catch (e: any) {
    ElMessage.error('加载数据失败: ' + (e.message || ''))
  } finally {
    loading.value = false
  }
}

async function loadTargetOptions() {
  try {
    const [deptRes, empRes] = await Promise.all([
      departmentApi.getTree(),
      employeeApi.getAll()
    ])
    departmentTree.value = deptRes.data || []
    employees.value = empRes.data || []
    if (currentTargetTypes.value.includes('salesperson')) {
      const spRes: any = await vouchModifyApi.getSalespersons()
      salespersons.value = spRes.data || []
    }
  } catch (e: any) {
    ElMessage.warning('目标选项加载失败: ' + (e.message || ''))
  }
}

function openCreate() {
  editingId.value = null
  form.value = { roleId: null, module: 'attendance', departmentId: null, dataScope: '', targetType: 'department', targetIds: [] }
  dialogVisible.value = true
  loadTargetOptions()
}

async function openEdit(row: any) {
  editingId.value = row.id
  form.value = {
    roleId: row.roleId,
    module: row.module,
    departmentId: row.departmentId ?? null,
    dataScope: row.dataScope,
    targetType: row.targetType || 'department',
    targetIds: [...(row.targetIds || [])]
  }
  dialogVisible.value = true
  await loadTargetOptions()
  // B2 修复：编辑 CUSTOM 部门规则时回填部门树勾选。
  // 否则树为空、直接保存会用 getCheckedKeys 空数组覆盖原配置（目标被清空）。
  if (form.value.dataScope === 'CUSTOM' && form.value.targetType === 'department') {
    await nextTick()
    const ids = (form.value.targetIds || []).map(String)
    if (ids.length) deptTreeRef.value?.setCheckedKeys(ids)
  }
}

function onScopeChange() {
  if (form.value.dataScope !== 'CUSTOM') {
    form.value.targetType = 'department'
    form.value.targetIds = []
  }
}

async function handleSave() {
  if (!form.value.roleId) { ElMessage.warning('请选择角色'); return }
  if (!form.value.module) { ElMessage.warning('请选择模块'); return }
  if (!form.value.dataScope) { ElMessage.warning('请选择数据范围'); return }

  let targetIds: string[] = []
  if (form.value.dataScope === 'CUSTOM') {
    if (!form.value.targetType) { ElMessage.warning('请选择目标类型'); return }
    if (form.value.targetType === 'department') {
      const checked = deptTreeRef.value?.getCheckedKeys() || []
      const half = deptTreeRef.value?.getHalfCheckedKeys() || []
      targetIds = [...checked, ...half].map(String)
    } else {
      targetIds = (form.value.targetIds || []).map(String)
    }
    if (!targetIds.length) { ElMessage.warning('请至少选择一个目标'); return }
  }

  saving.value = true
  try {
    await attendanceApi.saveDataPermissionRule(form.value.module, {
      roleId: form.value.roleId,
      dataScope: form.value.dataScope,
      departmentId: form.value.departmentId || undefined,
      targetType: form.value.dataScope === 'CUSTOM' ? form.value.targetType : undefined,
      targetIds: form.value.dataScope === 'CUSTOM' ? targetIds : undefined
    })
    ElMessage.success('保存成功')
    dialogVisible.value = false
    await loadData()
  } catch (e: any) {
    ElMessage.error('保存失败: ' + (e.message || ''))
  } finally {
    saving.value = false
  }
}

async function handleDelete(row: any) {
  try {
    await ElMessageBox.confirm(`确认删除角色「${row.roleName}」在「${moduleLabel(row.module)}」的数据权限配置？`, '确认删除', { type: 'warning' })
  } catch {
    return
  }
  try {
    // P2-DP：删除按规则行 id（精确删单行，不连带全局/部门其它规则）
    await attendanceApi.deleteDataPermissionRule(row.id)
    ElMessage.success('已删除')
    await loadData()
  } catch (e: any) {
    ElMessage.error('删除失败: ' + (e.message || ''))
  }
}

onMounted(async () => {
  // 加载模块注册表（方案 A：模块下拉自枚举，新增模块无需改前端）
  try {
    const modRes: any = await attendanceApi.getDataPermissionModules()
    modules.value = modRes.data || []
  } catch (e: any) {
    ElMessage.warning('模块清单加载失败: ' + (e.message || ''))
  }
  loadData()
})
</script>

<style scoped>
.page-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 16px; }
.header-actions { display: flex; gap: 8px; align-items: center; }
.form-tip { font-size: 12px; color: #909399; line-height: 1.5; margin-top: 4px; }
</style>
