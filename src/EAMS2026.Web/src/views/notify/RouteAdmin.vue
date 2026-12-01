<template>
  <div class="notify-route-admin">
    <el-card>
      <template #header>
        <div class="card-header">
          <span>通知路由配置</span>
          <span class="header-hint">事件已产生但未送达时，先检查此处的分机/接收人配置</span>
        </div>
      </template>

      <el-tabs v-model="activeTab" @tab-change="loadActive">
        <!-- ==================== 分机路由 ==================== -->
        <el-tab-pane label="分机路由（来电弹屏）" name="extension">
          <div class="toolbar">
            <span class="toolbar-hint">分机号 → 机器名/绑定工号（phone.ring 事件按此路由；机器名需与客户端 Agent:Machine 一致）</span>
            <el-button type="primary" :disabled="!canManage" @click="openExtensionDialog()">新增分机路由</el-button>
          </div>
          <el-table v-loading="extLoading" :data="extRoutes" border stripe size="small">
            <el-table-column prop="extension" label="分机号" width="110" align="center" />
            <el-table-column prop="machineName" label="机器名" min-width="160">
              <template #default="{ row }">{{ row.machineName || '—' }}</template>
            </el-table-column>
            <el-table-column prop="targetUser" label="绑定工号" width="120" align="center">
              <template #default="{ row }">{{ row.targetUser || '—' }}</template>
            </el-table-column>
            <el-table-column label="状态" width="90" align="center">
              <template #default="{ row }">
                <el-switch
                  :model-value="row.enabled"
                  :disabled="!canManage"
                  @change="(v: any) => toggleExtension(row, !!v)"
                />
              </template>
            </el-table-column>
            <el-table-column label="操作" width="150" align="center">
              <template #default="{ row }">
                <el-button link type="primary" :disabled="!canManage" @click="openExtensionDialog(row)">编辑</el-button>
                <el-button link type="danger" :disabled="!canManage" @click="removeExtension(row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>

        <!-- ==================== 事件路由 ==================== -->
        <el-tab-pane label="事件路由（告警等）" name="event">
          <div class="toolbar">
            <span class="toolbar-hint">事件类型 → 接收工号串（如单据打印后修改告警 erp.bill.modified-after-print）</span>
            <el-button type="primary" :disabled="!canManage" @click="openEventDialog()">新增事件路由</el-button>
          </div>
          <el-table v-loading="evtLoading" :data="eventRoutes" border stripe size="small">
            <el-table-column prop="eventType" label="事件类型" min-width="220" show-overflow-tooltip />
            <el-table-column prop="billType" label="单据类型" width="110" align="center">
              <template #default="{ row }">{{ row.billType || '全部' }}</template>
            </el-table-column>
            <el-table-column prop="targetValue" label="接收目标" min-width="180">
              <template #default="{ row }">
                <el-tag :type="row.targetType === 'role' ? 'warning' : 'primary'" size="small" class="user-tag">
                  {{ row.targetType === 'role' ? '角色' : '工号' }}
                </el-tag>
                <el-tag v-for="u in (row.targetValue || '').split(',').filter(Boolean)" :key="u" size="small" class="user-tag">
                  {{ targetLabel(u, row.targetType) }}
                </el-tag>
              </template>
            </el-table-column>
            <el-table-column prop="channels" label="渠道" width="110" align="center">
              <template #default="{ row }">{{ row.channels || 'windows' }}</template>
            </el-table-column>
            <el-table-column prop="minPriority" label="最低优先级" width="110" align="center">
              <template #default="{ row }">{{ row.minPriority || '不限' }}</template>
            </el-table-column>
            <el-table-column label="状态" width="90" align="center">
              <template #default="{ row }">
                <el-switch
                  :model-value="row.enabled"
                  :disabled="!canManage"
                  @change="(v: any) => toggleEvent(row, !!v)"
                />
              </template>
            </el-table-column>
            <el-table-column label="操作" width="150" align="center">
              <template #default="{ row }">
                <el-button link type="primary" :disabled="!canManage" @click="openEventDialog(row)">编辑</el-button>
                <el-button link type="danger" :disabled="!canManage" @click="removeEvent(row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>

        <!-- ==================== 内部来电号码 ==================== -->
        <el-tab-pane label="内部来电号码" name="internal">
          <div class="toolbar">
            <span class="toolbar-hint">命中号码的来电仅弹气泡提示（显示描述），点击不打开客户信息页；适用于内部分机互打与同事来电</span>
            <el-button type="primary" :disabled="!canManage" @click="openInternalDialog()">新增号码</el-button>
          </div>
          <el-table v-loading="intLoading" :data="intRules" border stripe size="small">
            <el-table-column prop="numberValue" label="号码" width="180" align="center" />
            <el-table-column prop="description" label="描述" min-width="200">
              <template #default="{ row }">{{ row.description || '—' }}</template>
            </el-table-column>
            <el-table-column label="状态" width="90" align="center">
              <template #default="{ row }">
                <el-switch
                  :model-value="row.enabled"
                  :disabled="!canManage"
                  @change="(v: any) => toggleInternal(row, !!v)"
                />
              </template>
            </el-table-column>
            <el-table-column label="操作" width="150" align="center">
              <template #default="{ row }">
                <el-button link type="primary" :disabled="!canManage" @click="openInternalDialog(row)">编辑</el-button>
                <el-button link type="danger" :disabled="!canManage" @click="removeInternal(row)">删除</el-button>
              </template>
            </el-table-column>
          </el-table>
        </el-tab-pane>
      </el-tabs>
    </el-card>

    <!-- 分机路由编辑对话框 -->
    <el-dialog v-model="extDialog.visible" :title="extDialog.isEdit ? '编辑分机路由' : '新增分机路由'" width="460px">
      <el-form :model="extDialog.form" label-width="90px">
        <el-form-item label="分机号" required>
          <el-input v-model="extDialog.form.extension" :disabled="extDialog.isEdit" placeholder="如 91" maxlength="20" />
        </el-form-item>
        <el-form-item label="机器名">
          <el-input v-model="extDialog.form.machineName" placeholder="来电弹屏目标电脑（与客户端 Agent:Machine 一致）" maxlength="100" />
        </el-form-item>
        <el-form-item label="绑定工号">
          <el-input v-model="extDialog.form.targetUser" placeholder="可选，按人路由/离线补推用" maxlength="50" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="extDialog.visible = false">取消</el-button>
        <el-button type="primary" :loading="extDialog.saving" @click="saveExtension">保存</el-button>
      </template>
    </el-dialog>

    <!-- 事件路由编辑对话框 -->
    <el-dialog v-model="evtDialog.visible" :title="evtDialog.isEdit ? '编辑事件路由' : '新增事件路由'" width="520px">
      <el-form :model="evtDialog.form" label-width="100px">
        <el-form-item label="事件类型" required>
          <el-input v-model="evtDialog.form.eventType" :disabled="evtDialog.isEdit" placeholder="如 erp.bill.modified-after-print" maxlength="50" />
        </el-form-item>
        <el-form-item label="单据类型">
          <el-input v-model="evtDialog.form.billType" placeholder="可空 = 全部单据类型" maxlength="50" />
        </el-form-item>
        <el-form-item label="目标类型" required>
          <el-radio-group v-model="evtDialog.form.targetType" @change="loadTargetOptions">
            <el-radio label="user">工号</el-radio>
            <el-radio label="role">角色</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="接收目标" required>
          <el-select
            v-model="evtDialog.form.targetValues"
            multiple filterable clearable
            :placeholder="evtDialog.form.targetType === 'role' ? '选择角色（可多选）' : '选择工号（可多选）'"
            style="width: 100%"
          >
            <el-option
              v-if="evtDialog.form.targetType === 'role'"
              v-for="r in roleOptions" :key="r.code"
              :label="r.name" :value="r.code"
            />
            <el-option
              v-else
              v-for="u in userOptions" :key="u.username"
              :label="userLabel(u)" :value="u.username"
            />
          </el-select>
        </el-form-item>
        <el-form-item label="渠道">
          <el-input v-model="evtDialog.form.channels" placeholder="可空 = 默认 windows（逗号分隔）" maxlength="200" />
        </el-form-item>
        <el-form-item label="最低优先级">
          <el-select v-model="evtDialog.form.minPriority" clearable placeholder="可空 = 不限" style="width: 100%">
            <el-option label="不限" value="" />
            <el-option label="info" value="info" />
            <el-option label="warn" value="warn" />
            <el-option label="alert" value="alert" />
          </el-select>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="evtDialog.visible = false">取消</el-button>
        <el-button type="primary" :loading="evtDialog.saving" @click="saveEvent">保存</el-button>
      </template>
    </el-dialog>

    <!-- 内部来电号码编辑对话框 -->
    <el-dialog v-model="intDialog.visible" :title="intDialog.isEdit ? '编辑内部来电号码' : '新增内部来电号码'" width="460px">
      <el-form :model="intDialog.form" label-width="90px">
        <el-form-item label="号码" required>
          <el-input v-model="intDialog.form.numberValue" placeholder="内部分机（如 91）或同事外线（如 8551818）" maxlength="50" />
        </el-form-item>
        <el-form-item label="描述">
          <el-input v-model="intDialog.form.description" placeholder="气泡提示显示，如：前台、张三" maxlength="200" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="intDialog.visible = false">取消</el-button>
        <el-button type="primary" :loading="intDialog.saving" @click="saveInternal">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { PERM } from '@/permissions'
import { roleApi, userApi } from '@/api/system'
import {
  notifyAdminApi,
  type NotifyExtensionRoute,
  type NotifyEventRoute,
  type NotifyInternalCallRule
} from '@/api/notifyAdmin'

const activeTab = ref<'extension' | 'event' | 'internal'>('extension')
const extLoading = ref(false)
const evtLoading = ref(false)
const extRoutes = ref<NotifyExtensionRoute[]>([])
const eventRoutes = ref<NotifyEventRoute[]>([])

// 写操作按钮按权限码显隐（与后端 notify:route:manage 双保险）
const authStore = useAuthStore()
const canManage = computed(() => authStore.hasPermission(PERM['notify:route:manage']))

// ---------- 加载 ----------
async function loadExtension() {
  extLoading.value = true
  try {
    const res = await notifyAdminApi.listExtension()
    extRoutes.value = res.data?.items ?? []
  } catch {
    // error handled by interceptor
  } finally {
    extLoading.value = false
  }
}

async function loadEvent() {
  evtLoading.value = true
  try {
    const res = await notifyAdminApi.listEvent()
    eventRoutes.value = res.data?.items ?? []
  } catch {
    // error handled by interceptor
  } finally {
    evtLoading.value = false
  }
}

function loadActive() {
  if (activeTab.value === 'extension') loadExtension()
  else if (activeTab.value === 'internal') loadInternal()
  else loadEvent()
}

// ---------- 分机路由 ----------
const extDialog = ref({
  visible: false,
  isEdit: false,
  saving: false,
  form: { extension: '', machineName: '', targetUser: '' }
})

function openExtensionDialog(row?: NotifyExtensionRoute) {
  extDialog.value = {
    visible: true,
    isEdit: !!row,
    saving: false,
    form: {
      extension: row?.extension ?? '',
      machineName: row?.machineName ?? '',
      targetUser: row?.targetUser ?? ''
    }
  }
}

async function saveExtension() {
  const f = extDialog.value.form
  if (!f.extension.trim()) {
    ElMessage.warning('分机号不能为空')
    return
  }
  if (!f.machineName.trim() && !f.targetUser.trim()) {
    ElMessage.warning('机器名与绑定工号至少填一项')
    return
  }
  extDialog.value.saving = true
  try {
    await notifyAdminApi.upsertExtension({
      extension: f.extension.trim(),
      machineName: f.machineName.trim() || undefined,
      targetUser: f.targetUser.trim() || undefined
    })
    ElMessage.success('保存成功')
    extDialog.value.visible = false
    await loadExtension()
  } catch {
    // error handled by interceptor
  } finally {
    extDialog.value.saving = false
  }
}

async function toggleExtension(row: NotifyExtensionRoute, enabled: boolean) {
  try {
    await notifyAdminApi.toggleExtension(row.extension, enabled)
    row.enabled = enabled
    ElMessage.success(enabled ? '已启用' : '已停用')
  } catch {
    // error handled by interceptor
  }
}

async function removeExtension(row: NotifyExtensionRoute) {
  try {
    await ElMessageBox.confirm(`确认删除分机 ${row.extension} 的来电路由？删除后该分机来电不再弹屏。`, '确认删除', {
      type: 'warning',
      confirmButtonText: '删除',
      cancelButtonText: '取消'
    })
  } catch {
    return
  }
  try {
    await notifyAdminApi.deleteExtension(row.extension)
    ElMessage.success('已删除')
    await loadExtension()
  } catch {
    // error handled by interceptor
  }
}

// ---------- 事件路由 ----------
const evtDialog = ref({
  visible: false,
  isEdit: false,
  saving: false,
  editingId: null as number | null,
  form: { eventType: '', billType: '', targetType: 'user' as 'user' | 'role', targetValues: [] as string[], channels: '', minPriority: '' }
})

// 参照数据（角色/用户，懒加载一次）
const roleOptions = ref<any[]>([])
const userOptions = ref<any[]>([])
let refLoaded = false

async function loadTargetOptions() {
  if (refLoaded) return
  refLoaded = true
  try {
    const [rolesRes, usersRes] = await Promise.all([roleApi.getAll(), userApi.getAll()])
    roleOptions.value = (rolesRes as any).data || []
    userOptions.value = (usersRes as any).data || []
  } catch {
    // error handled by interceptor
  }
}

function userLabel(u: any) {
  const empName = u.employee?.name
  return empName ? `${u.username}（${empName}）` : u.username
}

// 表格展示：角色显示名称、工号显示姓名（找不到时回退原值）
function targetLabel(value: string, type: string) {
  if (type === 'role') {
    return roleOptions.value.find((r: any) => r.code === value)?.name || value
  }
  return userOptions.value.find((u: any) => u.username === value)?.employee?.name || value
}

function openEventDialog(row?: NotifyEventRoute) {
  const targetType: 'user' | 'role' = (row?.targetType as 'user' | 'role') || 'user'
  evtDialog.value = {
    visible: true,
    isEdit: !!row,
    saving: false,
    editingId: row?.id ?? null,
    form: {
      eventType: row?.eventType ?? '',
      billType: row?.billType ?? '',
      targetType,
      targetValues: (row?.targetValue ?? '').split(',').filter(Boolean),
      channels: row?.channels ?? '',
      minPriority: row?.minPriority ?? ''
    }
  }
  loadTargetOptions()
}

async function saveEvent() {
  const f = evtDialog.value.form
  if (!f.eventType.trim()) {
    ElMessage.warning('事件类型不能为空')
    return
  }
  if (f.targetValues.length === 0) {
    ElMessage.warning('请选择接收目标')
    return
  }
  evtDialog.value.saving = true
  try {
    await notifyAdminApi.upsertEvent({
      id: evtDialog.value.editingId ?? undefined,
      eventType: f.eventType.trim(),
      billType: f.billType.trim() || undefined,
      targetType: f.targetType,
      targetValue: f.targetValues.join(','),
      channels: f.channels.trim() || undefined,
      minPriority: f.minPriority || undefined
    })
    ElMessage.success('保存成功')
    evtDialog.value.visible = false
    await loadEvent()
  } catch {
    // error handled by interceptor
  } finally {
    evtDialog.value.saving = false
  }
}

async function toggleEvent(row: NotifyEventRoute, enabled: boolean) {
  try {
    await notifyAdminApi.toggleEvent(row.id, enabled)
    row.enabled = enabled
    ElMessage.success(enabled ? '已启用' : '已停用')
  } catch {
    // error handled by interceptor
  }
}

async function removeEvent(row: NotifyEventRoute) {
  try {
    await ElMessageBox.confirm(`确认删除事件 ${row.eventType} 的路由？删除后该类事件不再推送。`, '确认删除', {
      type: 'warning',
      confirmButtonText: '删除',
      cancelButtonText: '取消'
    })
  } catch {
    return
  }
  try {
    await notifyAdminApi.deleteEvent(row.id)
    ElMessage.success('已删除')
    await loadEvent()
  } catch {
    // error handled by interceptor
  }
}

// ---------- 内部来电号码 ----------
const intRules = ref<NotifyInternalCallRule[]>([])
const intLoading = ref(false)
const intDialog = ref({
  visible: false,
  isEdit: false,
  saving: false,
  editingId: null as number | null,
  form: { numberValue: '', description: '' }
})

async function loadInternal() {
  intLoading.value = true
  try {
    const res = await notifyAdminApi.listInternal()
    intRules.value = res.data?.items ?? []
  } catch {
    // error handled by interceptor
  } finally {
    intLoading.value = false
  }
}

function openInternalDialog(row?: NotifyInternalCallRule) {
  intDialog.value = {
    visible: true,
    isEdit: !!row,
    saving: false,
    editingId: row?.id ?? null,
    form: {
      numberValue: row?.numberValue ?? '',
      description: row?.description ?? ''
    }
  }
}

async function saveInternal() {
  const f = intDialog.value.form
  if (!f.numberValue.trim()) {
    ElMessage.warning('号码不能为空')
    return
  }
  intDialog.value.saving = true
  try {
    await notifyAdminApi.upsertInternal({
      id: intDialog.value.editingId ?? undefined,
      numberValue: f.numberValue.trim(),
      description: f.description.trim() || undefined
    })
    ElMessage.success('保存成功')
    intDialog.value.visible = false
    await loadInternal()
  } catch {
    // error handled by interceptor
  } finally {
    intDialog.value.saving = false
  }
}

async function toggleInternal(row: NotifyInternalCallRule, enabled: boolean) {
  try {
    await notifyAdminApi.toggleInternal(row.id, enabled)
    row.enabled = enabled
    ElMessage.success(enabled ? '已启用' : '已停用')
  } catch {
    // error handled by interceptor
  }
}

async function removeInternal(row: NotifyInternalCallRule) {
  try {
    await ElMessageBox.confirm(`确认删除号码 ${row.numberValue} 的内部来电规则？删除后该号码来电将正常弹出客户信息。`, '确认删除', {
      type: 'warning',
      confirmButtonText: '删除',
      cancelButtonText: '取消'
    })
  } catch {
    return
  }
  try {
    await notifyAdminApi.deleteInternal(row.id)
    ElMessage.success('已删除')
    await loadInternal()
  } catch {
    // error handled by interceptor
  }
}

onMounted(loadActive)
</script>

<style scoped>
.card-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.header-hint {
  font-size: 13px;
  color: #909399;
}
.toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
}
.toolbar-hint {
  font-size: 13px;
  color: #909399;
}
.user-tag {
  margin-right: 4px;
}
</style>
