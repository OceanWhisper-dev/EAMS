<template>
  <div>
    <div class="page-header">
      <h3>送货人字典管理</h3>
      <div class="header-actions">
        <el-button type="primary" @click="handleAdd">新增送货人</el-button>
      </div>
    </div>

    <el-card>
      <el-table :data="rows" border v-loading="loading">
        <el-table-column label="操作员编码" prop="operatorCode" width="120" />
        <el-table-column label="操作员姓名" prop="operatorName" width="120" />
        <el-table-column label="电话" prop="operatorPhone" width="140" />
        <el-table-column label="角色" min-width="180">
          <template #default="{ row }">
            <el-tag v-if="row.isSender" type="success" size="small" style="margin-right: 4px">送货人</el-tag>
            <el-tag v-if="row.isWarehouseManager" type="warning" size="small" style="margin-right: 4px">库管</el-tag>
            <el-tag v-if="row.isPayee" type="info" size="small">收款人</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="排序" prop="orderIndex" width="80" align="right" />
        <el-table-column label="状态" width="90" align="center">
          <template #default="{ row }">
            <el-tag :type="row.isDeleted ? 'danger' : 'success'" size="small">{{ row.isDeleted ? '已删除' : '正常' }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="操作" width="160" fixed="right">
          <template #default="{ row }">
            <template v-if="!row.isDeleted">
              <el-button size="small" @click="handleEdit(row)">编辑</el-button>
              <el-button size="small" type="danger" @click="handleDelete(row)">删除</el-button>
            </template>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <el-dialog v-model="dialogVisible" :title="form.id ? '编辑送货人' : '新增送货人'" width="500px">
      <el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
        <el-form-item label="参照员工">
          <el-button type="primary" plain size="small" @click="openEmployeeDialog">参照部门员工</el-button>
          <span style="margin-left: 8px; color: #909399; font-size: 12px">默认部门：储运部，选中后自动回填编码/姓名/电话</span>
        </el-form-item>
        <el-form-item label="操作员编码" prop="operatorCode">
          <el-input v-model="form.operatorCode" placeholder="如 S001" maxlength="50" />
        </el-form-item>
        <el-form-item label="操作员姓名" prop="operatorName">
          <el-input v-model="form.operatorName" placeholder="送货人姓名" maxlength="100" />
        </el-form-item>
        <el-form-item label="电话">
          <el-input v-model="form.operatorPhone" placeholder="联系电话（可选）" maxlength="50" />
        </el-form-item>
        <el-form-item label="角色">
          <el-checkbox v-model="form.isSender">送货人</el-checkbox>
          <el-checkbox v-model="form.isWarehouseManager">库管</el-checkbox>
          <el-checkbox v-model="form.isPayee">收款人</el-checkbox>
        </el-form-item>
        <el-form-item label="显示排序">
          <el-input-number v-model="form.orderIndex" :min="0" :max="999" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="saving" @click="handleSave">保存</el-button>
      </template>
    </el-dialog>

    <!-- 参照员工选择弹窗（默认部门=储运部） -->
    <el-dialog v-model="empDialogVisible" title="参照部门员工" width="640px" append-to-body>
      <el-form inline>
        <el-form-item label="部门">
          <el-select v-model="empDeptId" style="width: 220px" @change="loadEmployees">
            <el-option v-for="d in deptOptions" :key="d.id" :label="d.name" :value="d.id" />
          </el-select>
        </el-form-item>
      </el-form>
      <el-table :data="empList" border v-loading="empLoading" max-height="45vh" size="small">
        <el-table-column prop="employeeNo" label="员工编码" width="110" />
        <el-table-column prop="name" label="员工姓名" width="120" />
        <el-table-column prop="phone" label="电话" min-width="130" />
        <el-table-column label="操作" width="80" align="center">
          <template #default="scope">
            <el-button size="small" type="primary" link @click="pickEmployee(scope.row)">选择</el-button>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <el-button @click="empDialogVisible = false">关闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { dispatchSignbackApi, type DispatchOperator } from '@/api/dispatchSignback'
import { departmentApi, employeeApi, type DepartmentData } from '@/api/system'

// 参照员工：默认部门=储运部（system_data.sql 种子 id=3）
const STORAGE_DEPT_ID = 3

/** 按部门查员工返回行（Employee 实体字段） */
interface RefEmployee {
  employeeNo?: string
  name?: string
  phone?: string
  departmentName?: string
  status?: boolean
}

const loading = ref(false)
const rows = ref<DispatchOperator[]>([])

const dialogVisible = ref(false)
const saving = ref(false)
const formRef = ref()
const form = ref<{
  id: number
  operatorCode: string
  operatorName: string
  operatorPhone?: string | null
  isSender: boolean
  isWarehouseManager: boolean
  isPayee: boolean
  orderIndex?: number | null
}>({ id: 0, operatorCode: '', operatorName: '', operatorPhone: '', isSender: true, isWarehouseManager: false, isPayee: false, orderIndex: 0 })

const rules = {
  operatorCode: [{ required: true, message: '请输入操作员编码', trigger: 'blur' }],
  operatorName: [{ required: true, message: '请输入操作员姓名', trigger: 'blur' }]
}

async function load() {
  loading.value = true
  try {
    const res = await dispatchSignbackApi.queryAllOperators()
    rows.value = res.data ?? []
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取送货人失败')
  } finally {
    loading.value = false
  }
}

function handleAdd() {
  form.value = { id: 0, operatorCode: '', operatorName: '', operatorPhone: '', isSender: true, isWarehouseManager: false, isPayee: false, orderIndex: 0 }
  dialogVisible.value = true
}

function handleEdit(row: DispatchOperator) {
  form.value = {
    id: row.id,
    operatorCode: row.operatorCode,
    operatorName: row.operatorName,
    operatorPhone: row.operatorPhone ?? '',
    isSender: !!row.isSender,
    isWarehouseManager: !!row.isWarehouseManager,
    isPayee: !!row.isPayee,
    orderIndex: row.orderIndex ?? 0
  }
  dialogVisible.value = true
}

async function handleSave() {
  try {
    await formRef.value.validate()
  } catch {
    return
  }
  saving.value = true
  try {
    if (form.value.id) {
      await dispatchSignbackApi.updateOperator({ ...form.value, id: form.value.id })
    } else {
      const { id: _ignored, ...payload } = form.value
      await dispatchSignbackApi.createOperator(payload)
    }
    ElMessage.success('已保存')
    dialogVisible.value = false
    await load()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '保存失败')
  } finally {
    saving.value = false
  }
}

// ---------- 参照员工（默认部门=储运部） ----------
const empDialogVisible = ref(false)
const empLoading = ref(false)
const deptOptions = ref<{ id: number; name: string }[]>([])
const empDeptId = ref<number>(STORAGE_DEPT_ID)
const empList = ref<RefEmployee[]>([])

/** 部门树拍平为下拉选项 */
function flattenDepts(nodes: DepartmentData[], result: { id: number; name: string }[] = []) {
  for (const n of nodes) {
    if (n.id != null) result.push({ id: n.id, name: n.name ?? '' })
    if (n.children?.length) flattenDepts(n.children, result)
  }
  return result
}

async function loadDepts() {
  try {
    const res = await departmentApi.getTree()
    deptOptions.value = flattenDepts((res.data ?? []) as DepartmentData[])
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取部门失败')
  }
}

async function loadEmployees() {
  if (!empDeptId.value) {
    empList.value = []
    return
  }
  empLoading.value = true
  try {
    const res = await employeeApi.getByDepartmentId(empDeptId.value)
    empList.value = ((res.data ?? []) as RefEmployee[]).filter(e => e.status !== false)
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取员工失败')
  } finally {
    empLoading.value = false
  }
}

/** 打开参照员工弹窗：默认储运部并加载员工 */
async function openEmployeeDialog() {
  empDeptId.value = STORAGE_DEPT_ID
  empList.value = []
  if (!deptOptions.value.length) await loadDepts()
  await loadEmployees()
  empDialogVisible.value = true
}

/** 选中员工 → 回填 编码/姓名/电话 */
function pickEmployee(emp: RefEmployee) {
  if (emp.employeeNo) form.value.operatorCode = emp.employeeNo
  if (emp.name) form.value.operatorName = emp.name
  if (emp.phone) form.value.operatorPhone = emp.phone
  empDialogVisible.value = false
}

async function handleDelete(row: DispatchOperator) {
  try {
    await ElMessageBox.confirm(`确定删除送货人「${row.operatorName}」吗？`, '删除确认', { type: 'warning' })
  } catch {
    return
  }
  try {
    await dispatchSignbackApi.deleteOperator(row.id)
    ElMessage.success('已删除')
    await load()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '删除失败')
  }
}

onMounted(load)
</script>

<style scoped>
.page-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 12px;
}
.page-header h3 {
  margin: 0;
}
</style>
