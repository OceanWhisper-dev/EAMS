<template>
  <div class="dispatch-signback">
    <el-card>
      <el-tabs v-model="activeTab">
        <!-- ============ 派工 ============ -->
        <el-tab-pane v-if="hasPerm(PERM['erp_dispatch:assign'])" label="派工" name="assign">
          <div v-if="activeTab === 'assign'" v-loading="assignLoading">
          <el-form inline>
            <el-form-item label="发货单号">
              <el-input v-model="assignQuery.cdlcode" placeholder="请输入发货单号" clearable style="width: 150px" @keyup.enter="loadAssign" />
            </el-form-item>
            <el-form-item label="客户信息">
              <el-input v-model="assignQuery.cusName" placeholder="客户名称/简称/编码" clearable style="width: 170px" @keyup.enter="loadAssign" />
            </el-form-item>
            <el-form-item label="发货地址">
              <el-input v-model="assignQuery.cShipAddress" placeholder="请输入发货地址" clearable style="width: 150px" @keyup.enter="loadAssign" />
            </el-form-item>
            <el-form-item label="日期范围">
              <el-date-picker v-model="assignQuery.dateRange" type="daterange" value-format="YYYY-MM-DD" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" style="width: 250px" />
            </el-form-item>
            <el-form-item label="送货状态">
              <el-switch v-model="assignQuery.delivered" active-text="已送货" inactive-text="未送货" @change="loadAssign" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadAssign">查询</el-button>
            </el-form-item>
            <el-form-item style="float: right; margin-right: 0">
              <el-button type="success" :disabled="assignCheckedDlids.length === 0" @click="doAssign">分配送货人</el-button>
              <el-button :disabled="assignCheckedDlids.length === 0" @click="doCancelAssign">取消分配</el-button>
            </el-form-item>
          </el-form>
          <el-form inline style="margin-bottom: 8px">
            <el-form-item label="送货人">
              <el-select v-model="assignForm.sender" placeholder="选择送货人" clearable style="width: 160px">
                <el-option v-for="op in operators" :key="op.id" :label="op.operatorName" :value="op.operatorName" />
              </el-select>
            </el-form-item>
            <el-form-item label="送货时间">
              <el-date-picker v-model="assignForm.date" type="date" placeholder="选择送货日期" value-format="YYYY-MM-DD" style="width: 150px" />
              <el-select v-model="assignForm.hour" placeholder="小时" style="width: 110px; margin-left: 6px">
                <el-option v-for="h in hourOptions" :key="h" :label="`${String(h).padStart(2, '0')} 时`" :value="h" />
              </el-select>
            </el-form-item>
          </el-form>
          <!-- 虚拟滚动表格（ListTable）：el-table 全量渲染数千行 DOM 卡顿，VTable 仅渲染视口内行 -->
          <ListTable
            :key="assignTableKey"
            :options="assignTableOptions"
            :records="assignRows"
            :height="vTableHeight"
            :on-ready="onAssignReady"
            @on-checkbox-state-change="onAssignCheckboxChange"
            style="width: 100%"
          />
          </div>
        </el-tab-pane>

        <!-- ============ 签回 ============ -->
        <el-tab-pane v-if="hasPerm(PERM['erp_dispatch:signback'])" label="签回" name="signback">
          <div v-if="activeTab === 'signback'" v-loading="signbackLoading">
          <el-form inline>
            <el-form-item label="状态">
              <el-switch v-model="signbackQuery.isSignback" active-text="已签回" inactive-text="未签回" @change="loadSignback" />
            </el-form-item>
            <el-form-item label="发货单号">
              <el-input v-model="signbackQuery.cdlcode" placeholder="请输入发货单号" clearable style="width: 150px" @keyup.enter="loadSignback" />
            </el-form-item>
            <el-form-item label="客户信息">
              <el-input v-model="signbackQuery.cusName" placeholder="客户名称/简称/编码" clearable style="width: 170px" @keyup.enter="loadSignback" />
            </el-form-item>
            <el-form-item label="发货地址">
              <el-input v-model="signbackQuery.cShipAddress" placeholder="请输入发货地址" clearable style="width: 150px" @keyup.enter="loadSignback" />
            </el-form-item>
            <el-form-item label="日期范围">
              <el-date-picker v-model="signbackQuery.dateRange" type="daterange" value-format="YYYY-MM-DD" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" style="width: 250px" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadSignback">查询</el-button>
            </el-form-item>
            <el-form-item style="float: right; margin-right: 0">
              <el-button type="success" :disabled="signbackCheckedDlids.length === 0" @click="doBatchSignbackAll">
                批量整单签回<template v-if="signbackCheckedDlids.length > 0">（{{ signbackCheckedDlids.length }}）</template>
              </el-button>
            </el-form-item>
          </el-form>
          <!-- 虚拟滚动表格（ListTable）：默认范围 4000+ 行、无日期过滤 2.3 万行，el-table 全量渲染卡顿；
               行点击打开明细弹窗，操作列整单签回/取消签回，勾选列驱动批量签回 -->
          <ListTable
            :key="signbackTableKey"
            :options="signbackTableOptions"
            :records="signbackRows"
            :height="vTableHeight"
            :on-ready="onSignbackReady"
            @on-checkbox-state-change="onSignbackCheckboxChange"
            @on-button-click="onSignbackButtonClick"
            @on-click-cell="onSignbackClickCell"
            style="width: 100%"
          />
          </div>
          <el-dialog v-model="detailVisible" :title="`签回明细 - ${curMain?.cdlcode ?? ''}`" width="820px" append-to-body>
            <el-table :data="signbackDetails" border max-height="50vh" size="small">
              <el-table-column prop="cinvcode" label="存货编码" width="100" />
              <el-table-column prop="cinvname" label="存货名称" min-width="140" show-overflow-tooltip />
              <el-table-column prop="cinvstd" label="型号" width="120" />
              <el-table-column prop="iquantity" label="发货数量" width="90" align="right" />
              <el-table-column prop="iNum" label="件数" width="80" align="right" />
              <el-table-column label="签回数量" width="130">
                <template #default="scope">
                  <el-input-number
                    v-model="scope.row._qty"
                    :min="0"
                    :max="Number(scope.row.iquantity ?? 0)"
                    controls-position="right"
                    size="small"
                    style="width: 110px"
                    @change="(v: number | null) => onQtyChange(scope.row, v)"
                  />
                </template>
              </el-table-column>
              <el-table-column label="签回件数" width="120">
                <template #default="scope">
                  <el-input-number
                    v-model="scope.row._num"
                    :min="0"
                    :max="Number(scope.row.iNum ?? 0)"
                    controls-position="right"
                    size="small"
                    style="width: 100px"
                    @change="(v: number | null) => onNumChange(scope.row, v)"
                  />
                </template>
              </el-table-column>
              <el-table-column label="操作" width="80" align="center">
                <template #default="scope">
                  <el-button size="small" type="primary" link @click="doSignback(scope.row)">保存</el-button>
                </template>
              </el-table-column>
            </el-table>
            <template #footer>
              <el-button
                v-if="curMain && Number(curMain.signback) >= 0"
                type="success"
                @click="doSignbackAll(curMain!.dlid, curMain!.cdlcode, true)"
              >整单签回</el-button>
              <el-button
                v-if="curMain && Number(curMain.signback) < 0"
                type="danger"
                @click="doCancelSignback(curMain!.dlid, curMain!.cdlcode, true)"
              >取消签回</el-button>
              <el-button @click="detailVisible = false">关闭</el-button>
            </template>
          </el-dialog>
        </el-tab-pane>

        <!-- ============ 查询 ============ -->
        <el-tab-pane v-if="hasPerm(PERM['erp_dispatch:query'])" label="查询" name="query">
          <el-form inline>
            <el-form-item label="状态">
              <el-switch v-model="queryForm.isSignback" active-text="已签回" inactive-text="未签回" @change="loadQuery" />
            </el-form-item>
            <el-form-item label="发货单号">
              <el-input v-model="queryForm.cdlcode" placeholder="请输入发货单号" clearable style="width: 150px" @keyup.enter="loadQuery" />
            </el-form-item>
            <el-form-item label="客户信息">
              <el-input v-model="queryForm.cusName" placeholder="客户名称/简称/编码" clearable style="width: 170px" @keyup.enter="loadQuery" />
            </el-form-item>
            <el-form-item label="发货地址">
              <el-input v-model="queryForm.cShipAddress" placeholder="请输入发货地址" clearable style="width: 150px" @keyup.enter="loadQuery" />
            </el-form-item>
            <el-form-item label="日期范围">
              <el-date-picker v-model="queryForm.dateRange" type="daterange" value-format="YYYY-MM-DD" range-separator="至" start-placeholder="开始日期" end-placeholder="结束日期" style="width: 250px" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadQuery">查询</el-button>
            </el-form-item>
          </el-form>
          <!-- 虚拟滚动表格（ListTable）：只读查询，无勾选/操作列 -->
          <ListTable
            v-loading="queryLoading"
            :key="queryTableKey"
            :options="queryTableOptions"
            :records="queryRows"
            :height="vTableHeight"
            style="width: 100%"
          />
        </el-tab-pane>

        <!-- ============ 发货结束 ============ -->
        <el-tab-pane v-if="hasPerm(PERM['erp_dispatch:over'])" label="发货结束" name="over">
          <el-form inline>
            <el-form-item label="发货单号">
              <el-input v-model="overQuery.dlcode" placeholder="输入发货单号" clearable style="width: 180px" @keyup.enter="loadTracking" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" @click="loadTracking">查询</el-button>
            </el-form-item>
            <el-form-item style="float: right; margin-right: 0">
              <el-button type="danger" :disabled="!curTrack" @click="doOver(true)">结束</el-button>
              <el-button :disabled="!curTrack" @click="doOver(false)">取消结束</el-button>
            </el-form-item>
          </el-form>
          <el-table :data="trackingRows" border v-loading="trackingLoading" highlight-current-row @current-change="curTrack = $event">
            <el-table-column prop="发货单号" label="发货单号" width="160" show-overflow-tooltip />
            <el-table-column prop="客户名称" label="客户名称" min-width="150" show-overflow-tooltip />
            <el-table-column prop="发货地址" label="发货地址" min-width="140" show-overflow-tooltip />
            <el-table-column prop="备注" label="备注" width="110" show-overflow-tooltip />
            <el-table-column prop="上级单号" label="原单号" width="110" />
            <el-table-column prop="存货" label="存货" min-width="120" show-overflow-tooltip />
            <el-table-column prop="退货标志" label="退货" width="70" align="center">
              <template #default="scope">{{ scope.row.退货标志 ? '是' : '否' }}</template>
            </el-table-column>
          </el-table>
        </el-tab-pane>

        <!-- ============ 报表 ============ -->
        <el-tab-pane v-if="hasPerm(PERM['erp_dispatch:report'])" label="报表" name="report">
          <el-alert type="info" :closable="false" style="margin-bottom: 10px">
            发货汇总报表：按日期范围汇总各客户发货单的签回/结束情况（本期接入现有报表体系，占位）。
          </el-alert>
          <el-form inline>
            <el-form-item label="日期从">
              <el-date-picker v-model="reportQuery.dateFrom" type="date" value-format="YYYY-MM-DD" style="width: 140px" />
            </el-form-item>
            <el-form-item label="至">
              <el-date-picker v-model="reportQuery.dateTo" type="date" value-format="YYYY-MM-DD" style="width: 140px" />
            </el-form-item>
            <el-form-item>
              <el-button type="primary" :loading="reportLoading" @click="loadReport">查询汇总</el-button>
            </el-form-item>
          </el-form>
          <el-table :data="reportRows" border v-loading="reportLoading">
            <el-table-column prop="ccusname" label="客户名称" min-width="160" show-overflow-tooltip />
            <el-table-column prop="totalCount" label="发货单数" width="100" align="right" />
            <el-table-column prop="signbackCount" label="已签回单数" width="110" align="right" />
            <el-table-column prop="overCount" label="已结束单数" width="110" align="right" />
          </el-table>
        </el-tab-pane>
      </el-tabs>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, onUnmounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { useAuthStore } from '@/stores/auth'
import { PERM } from '@/permissions'
import {
  dispatchSignbackApi,
  type DispatchSignbackMain,
  type DispatchSignbackDetail,
  type DispatchTracking,
  type DispatchOperator
} from '@/api/dispatchSignback'
import { ListTable } from '@visactor/vue-vtable'
import type { BaseTableAPI } from '@visactor/vtable'

const authStore = useAuthStore()
const hasPerm = (code: string) => authStore.hasPermission(code)

// 发货签回为单一页面入口，默认展示派工页签（其余页签按权限显隐切换，避免与侧边栏重复）
const activeTab = ref('assign')

// ---------- 派工 ----------
const assignLoading = ref(false)
const assignRows = ref<DispatchSignbackMain[]>([])
// 默认日期范围：两个月前 1 日 ~ 今天（发货单日期 dDate 过滤）
function defaultDateRange(): [string, string] {
  const from = new Date()
  from.setDate(1)
  from.setMonth(from.getMonth() - 2)
  const pad = (n: number) => String(n).padStart(2, '0')
  const fmt = (d: Date) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
  return [fmt(from), fmt(new Date())]
}
// 送货状态开关：false=未送货（默认，未分配送货人）；true=已送货
const assignQuery = ref({ cdlcode: '', cusName: '', cShipAddress: '', dateRange: defaultDateRange() as [string, string], delivered: false })
/** 派工勾选 dlid 集合（行数据 _checked 字段驱动 VTable checkbox，避免 el-table selection 对象引用失效问题） */
const assignChecked = ref<Set<number>>(new Set())
const assignCheckedDlids = computed(() => Array.from(assignChecked.value))
// 送货时间：日期默认今天 + 小时（组合为 yyyy-MM-dd HH:00:00，还原原 WinForms 日期+小时行为）
function todayStr(): string {
  const d = new Date()
  const pad = (n: number) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`
}
const hourOptions = Array.from({ length: 24 }, (_, i) => i)
const assignForm = ref<{ sender: string | null; date: string; hour: number }>({ sender: null, date: todayStr(), hour: 8 })
const operators = ref<DispatchOperator[]>([])

async function loadOperators() {
  try {
    const res = await dispatchSignbackApi.queryOperators()
    operators.value = res.data ?? []
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取送货人失败')
  }
}

async function loadAssign() {
  assignLoading.value = true
  try {
    const q = assignQuery.value
    const res = await dispatchSignbackApi.queryMain({
      isSignback: false,
      cdlcode: q.cdlcode || undefined,
      cusName: q.cusName || undefined,
      cShipAddress: q.cShipAddress || undefined,
      dateFrom: q.dateRange?.[0] || undefined,
      dateTo: q.dateRange?.[1] || undefined,
      delivered: q.delivered
    })
    assignRows.value = (res.data ?? []).map(r => ({ ...r, _checked: false }))
    assignChecked.value = new Set()
    assignTableKey.value++
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '查询派工列表失败')
  } finally {
    assignLoading.value = false
  }
}

async function doAssign() {
  if (assignCheckedDlids.value.length === 0) return
  if (!assignForm.value.sender || !assignForm.value.date) {
    ElMessage.warning('请选择送货人与送货时间')
    return
  }
  try {
    await ElMessageBox.confirm(`为 ${assignCheckedDlids.value.length} 张发货单分配送货人「${assignForm.value.sender}」？`, '派工确认', { type: 'warning' })
  } catch {
    return
  }
  try {
    const senddate = `${assignForm.value.date} ${String(assignForm.value.hour).padStart(2, '0')}:00:00`
    await dispatchSignbackApi.assign({
      dlids: assignCheckedDlids.value,
      sender: assignForm.value.sender,
      senddate
    })
    ElMessage.success('派工完成')
    await loadAssign()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '派工失败')
  }
}

async function doCancelAssign() {
  if (assignCheckedDlids.value.length === 0) return
  try {
    await ElMessageBox.confirm(`取消 ${assignCheckedDlids.value.length} 张发货单的派工？`, '取消派工', { type: 'warning' })
  } catch {
    return
  }
  try {
    await dispatchSignbackApi.assign({ dlids: assignCheckedDlids.value, sender: null, senddate: null })
    ElMessage.success('已取消派工')
    await loadAssign()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '取消派工失败')
  }
}

// ---------- 签回 ----------
const signbackLoading = ref(false)
const signbackRows = ref<DispatchSignbackMain[]>([])
const signbackQuery = ref({ isSignback: false, cdlcode: '', cusName: '', cShipAddress: '', dateRange: defaultDateRange() as [string, string] })
/** 签回勾选 dlid 集合（行数据 _checked 字段驱动 VTable checkbox） */
const signbackChecked = ref<Set<number>>(new Set())
const signbackCheckedDlids = computed(() => Array.from(signbackChecked.value))
const detailVisible = ref(false)
const curMain = ref<DispatchSignbackMain | null>(null)
const signbackDetails = ref<(DispatchSignbackDetail & { _qty?: number; _num?: number })[]>([])

async function loadSignback() {
  signbackLoading.value = true
  try {
    const q = signbackQuery.value
    const res = await dispatchSignbackApi.queryMain({
      isSignback: q.isSignback,
      cdlcode: q.cdlcode || undefined,
      cusName: q.cusName || undefined,
      cShipAddress: q.cShipAddress || undefined,
      dateFrom: q.dateRange?.[0] || undefined,
      dateTo: q.dateRange?.[1] || undefined
    })
    signbackRows.value = (res.data ?? []).map(r => ({ ...r, _checked: false }))
    signbackChecked.value = new Set()
    signbackTableKey.value++
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '查询签回列表失败')
  } finally {
    signbackLoading.value = false
  }
}

async function selectSignbackRow(row: DispatchSignbackMain) {
  curMain.value = row
  try {
    const res = await dispatchSignbackApi.queryDetails(row.dlid)
    signbackDetails.value = (res.data ?? []).map(d => ({ ...d, _qty: d.fsumsignquantity ?? 0, _num: d.fsumsignnum ?? 0 }))
    detailVisible.value = true
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '读取签回明细失败')
  }
}

async function doSignback(detail: DispatchSignbackDetail & { _qty?: number; _num?: number }) {
  if (!curMain.value) return
  try {
    await dispatchSignbackApi.signback({
      dlid: curMain.value.dlid,
      idlsid: Number(detail.idlsid),
      fsumsignquantity: detail._qty ?? 0,
      fsumsignnum: detail._num ?? 0
    })
    ElMessage.success('签回登记完成')
    await loadSignback()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '签回登记失败')
  }
}

/** 整单签回（简化操作：全部明细按发货数量签回；closeDialog=从明细弹窗调用时关闭） */
async function doSignbackAll(dlid: number, cdlcode: string, closeDialog = false) {
  try {
    await ElMessageBox.confirm(`确定整单签回发货单「${cdlcode}」吗？全部明细将按发货数量签回。`, '整单签回', { type: 'warning' })
  } catch {
    return
  }
  try {
    await dispatchSignbackApi.signbackAll(dlid)
    ElMessage.success('整单签回完成')
    if (closeDialog) detailVisible.value = false
    await loadSignback()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '整单签回失败')
  }
}

/** 批量整单签回（签回页签勾选多张发货单，逐单整单签回；已签回/已结束的自动跳过） */
async function doBatchSignbackAll() {
  if (signbackCheckedDlids.value.length === 0) return
  const dlids = signbackCheckedDlids.value
  try {
    await ElMessageBox.confirm(`确定对勾选的 ${dlids.length} 张发货单执行整单签回吗？全部明细将按发货数量签回。`, '批量整单签回', { type: 'warning' })
  } catch {
    return
  }
  try {
    const res = await dispatchSignbackApi.signbackAllBatch(dlids)
    ElMessage.success(`批量整单签回完成：成功 ${res.data?.succeeded ?? 0} 张，跳过 ${res.data?.skipped ?? 0} 张`)
    await loadSignback()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '批量整单签回失败')
  }
}

/** 取消签回（整单：明细清零、状态恢复未签回；closeDialog=从明细弹窗调用时关闭） */
async function doCancelSignback(dlid: number, cdlcode: string, closeDialog = false) {
  try {
    await ElMessageBox.confirm(`确定取消发货单「${cdlcode}」的签回吗？全部明细的签回数量/件数将清零。`, '取消签回', { type: 'warning' })
  } catch {
    return
  }
  try {
    await dispatchSignbackApi.cancelSignback(dlid)
    ElMessage.success('已取消签回')
    if (closeDialog) detailVisible.value = false
    await loadSignback()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '取消签回失败')
  }
}

/** 数量↔件数联动：修改签回数量后按比例自动换算件数（每件数量 = iquantity/iNum；0 值不联动） */
function onQtyChange(row: DispatchSignbackDetail & { _qty?: number; _num?: number }, qty: number | null) {
  const iq = Number(row.iquantity ?? 0)
  const inum = Number(row.iNum ?? 0)
  if (iq <= 0 || inum <= 0 || qty == null) return
  row._num = Math.round((qty * inum) / iq)
}

/** 数量↔件数联动：修改签回件数后按比例自动反算数量 */
function onNumChange(row: DispatchSignbackDetail & { _qty?: number; _num?: number }, num: number | null) {
  const iq = Number(row.iquantity ?? 0)
  const inum = Number(row.iNum ?? 0)
  if (iq <= 0 || inum <= 0 || num == null) return
  row._qty = Math.round((num * iq) / inum)
}

// ---------- 查询 ----------
const queryLoading = ref(false)
const queryRows = ref<DispatchSignbackMain[]>([])
const queryForm = ref({ isSignback: false, cdlcode: '', cusName: '', cShipAddress: '', dateRange: defaultDateRange() as [string, string] })

async function loadQuery() {
  queryLoading.value = true
  try {
    const q = queryForm.value
    const res = await dispatchSignbackApi.queryMain({
      isSignback: q.isSignback,
      cdlcode: q.cdlcode || undefined,
      cusName: q.cusName || undefined,
      cShipAddress: q.cShipAddress || undefined,
      dateFrom: q.dateRange?.[0] || undefined,
      dateTo: q.dateRange?.[1] || undefined
    })
    queryRows.value = res.data ?? []
    queryTableKey.value++
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '查询失败')
  } finally {
    queryLoading.value = false
  }
}

// ---------- 发货结束 ----------
const trackingLoading = ref(false)
const trackingRows = ref<DispatchTracking[]>([])
const overQuery = ref({ dlcode: '' })
const curTrack = ref<DispatchTracking | null>(null)

async function loadTracking() {
  if (!overQuery.value.dlcode.trim()) {
    ElMessage.warning('请输入发货单号')
    return
  }
  trackingLoading.value = true
  try {
    const res = await dispatchSignbackApi.queryTracking(overQuery.value.dlcode.trim())
    trackingRows.value = res.data ?? []
    curTrack.value = null
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '查询发货跟踪失败')
  } finally {
    trackingLoading.value = false
  }
}

async function doOver(isOver: boolean) {
  const track = curTrack.value
  if (!track || !track.发货单号 || !track.上级单号) {
    ElMessage.warning('请选择一行发货跟踪记录')
    return
  }
  let reason = ''
  try {
    const input = await ElMessageBox.prompt(isOver ? '请输入结束原因：' : '请输入取消结束原因：', isOver ? '发货结束' : '取消结束', {
      type: 'warning',
      inputPlaceholder: '必填',
      inputValidator: (v: string) => (v && v.trim().length > 0 ? true : '原因不能为空')
    })
    reason = (input.value ?? '').trim()
  } catch {
    return
  }
  try {
    await dispatchSignbackApi.over({
      dlcode: track.发货单号,
      topCode: track.上级单号,
      isOver,
      reason
    })
    ElMessage.success(isOver ? '发货结束完成' : '已取消发货结束')
    await loadTracking()
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '操作失败')
  }
}

// ---------- 报表（占位，接入现有报表体系） ----------
const reportLoading = ref(false)
const reportRows = ref<{ ccusname: string; totalCount: number; signbackCount: number; overCount: number }[]>([])
const reportQuery = ref({ dateFrom: '', dateTo: '' })

async function loadReport() {
  reportLoading.value = true
  try {
    // 本期占位：无独立汇总接口时提示
    ElMessage.info('发货汇总报表接口待接入（现有报表体系），请先在报表管理中配置')
  } catch (e: any) {
    if (!(e as any)?.handledByInterceptor) ElMessage.error((e as any)?.message ?? '报表查询失败')
  } finally {
    reportLoading.value = false
  }
}

// ==================== VTable（ListTable）虚拟滚动列表 ====================
// el-table 全量渲染数千行 DOM 卡顿（已签回默认 4000+ 行、无日期过滤 2.3 万行）；
// ListTable 仅渲染视口内行，与 TaxDispatch.vue 同一套用法。
// 行类型 = 主表行 + 勾选标记 _checked（checkbox 列 checked 函数读取，勾选集合另存 Set 供按钮/接口使用）
type MainRow = DispatchSignbackMain & { _checked?: boolean }

/** 日期/时间格式化：DateTime 值取前 19 位 yyyy-MM-dd HH:mm:ss */
function fmtDateTime(v: string | null | undefined): string {
  return v ? String(v).slice(0, 19).replace('T', ' ') : ''
}
/** 签回状态文本：>0 未签回(=dlid)；<0 已签回/已结束(=-dlid) */
function fmtSignback(v: string | null | undefined): string {
  const n = Number(v)
  if (v == null || v === '' || Number.isNaN(n)) return ''
  return n < 0 ? '已签回' : '未签回'
}
/** 签回状态颜色：已签回绿色 / 未签回红色（与 el-tag 效果一致） */
function signbackCellStyle(args: { row: number; col: number; table: BaseTableAPI }): Record<string, unknown> | undefined {
  const rec = args.table.getRecordByCell(args.col, args.row) as MainRow | null
  if (!rec) return undefined
  const n = Number(rec.signback)
  if (rec.signback == null || Number.isNaN(n)) return undefined
  return { color: n < 0 ? '#67c23a' : '#f56c6c' }
}
/** 列表页签公共 options（表头样式/斑马纹/列宽拖拽/溢出提示） */
function baseListOptions(columns: Record<string, unknown>[], records: MainRow[]) {
  return {
    columns,
    records,
    defaultColWidth: 120,
    columnResize: true,
    // 超长文本省略 + 自动悬浮提示全文（替代 el-table show-overflow-tooltip）
    tooltip: { isShowOverflowTextTooltip: true },
    theme: {
      scrollStyle: { visible: 'always' as const },
      headerStyle: {
        bgColor: '#f5f7fa',
        color: '#303133',
        fontWeight: 'bold'
      },
      bodyStyle: {
        bgColor: (args: { row: number }) => (args.row % 2 === 0 ? '#ffffff' : '#fafafa'),
        hover: { inlineRowBgColor: '#e6f4ff' as const }
      }
    }
  }
}
/** 表格高度：自适应显示器高度（减去查询区/表单区/页边距），超出部分由 vtable 内部滚动条滚动 */
const viewportHeight = ref(window.innerHeight)
const vTableHeight = computed(() => Math.max(360, viewportHeight.value - 300))
function onWindowResize() {
  viewportHeight.value = window.innerHeight
}
/** 表格实例引用（checkbox/按钮事件参数只有 col/row，需经 getRecordByCell 取行数据） */
let assignTableInstance: BaseTableAPI | null = null
let signbackTableInstance: BaseTableAPI | null = null

// ---------- 派工表 ----------
const assignTableKey = ref(0)
const assignTableOptions = computed(() =>
  baseListOptions(
    [
      {
        field: '_checked',
        title: '勾选',
        width: 55,
        align: 'center',
        cellType: 'checkbox',
        checked: (args: { row: number; col: number; table: BaseTableAPI }) =>
          !!(args.table.getRecordByCell(args.col, args.row) as MainRow | null)?._checked
      },
      { field: 'cdlcode', title: '发货单号', width: 190, style: { textOverflow: 'ellipsis' as const } },
      { field: 'ccusname', title: '客户名称', width: 200, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cShipAddress', title: '发货地址', width: 180, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cMemo', title: '备注', width: 110, style: { textOverflow: 'ellipsis' as const } },
      { field: 'sender', title: '送货人', width: 90 },
      { field: 'senddate', title: '送货时间', width: 160, fieldFormat: (r: MainRow) => fmtDateTime(r.senddate) },
      { field: 'cPersonName', title: '客户经理', width: 90 },
      { field: 'signback', title: '签回状态', width: 90, align: 'center', fieldFormat: (r: MainRow) => fmtSignback(r.signback), style: signbackCellStyle }
    ],
    assignRows.value
  )
)
function onAssignReady(instance: BaseTableAPI) {
  assignTableInstance = instance
}
/** 勾选状态变化：写回行数据 _checked + 更新勾选集合 + 重绘该单元格（保证 checkbox 视觉与集合一致） */
function onAssignCheckboxChange(args: { col: number; row: number; checked: boolean; target: unknown }) {
  const rec = assignTableInstance?.getRecordByCell(args.col, args.row) as MainRow | null
  if (!rec) return
  rec._checked = args.checked
  if (args.checked) assignChecked.value.add(rec.dlid)
  else assignChecked.value.delete(rec.dlid)
  assignTableInstance?.updateCellContent(args.col, args.row)
}

// ---------- 签回表 ----------
const signbackTableKey = ref(0)
/** 操作列按钮文字：未签回视图显「整单签回」；已签回视图显「取消签回」 */
function signbackButtonText(args: { row: number; col: number; table: BaseTableAPI }): string {
  return signbackQuery.value.isSignback ? '取消签回' : '整单签回'
}
const signbackTableOptions = computed(() =>
  baseListOptions(
    [
      {
        field: '_checked',
        title: '勾选',
        width: 55,
        align: 'center',
        cellType: 'checkbox',
        checked: (args: { row: number; col: number; table: BaseTableAPI }) =>
          !!(args.table.getRecordByCell(args.col, args.row) as MainRow | null)?._checked
      },
      { field: 'cdlcode', title: '发货单号', width: 190, style: { textOverflow: 'ellipsis' as const } },
      { field: 'ccusname', title: '客户名称', width: 200, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cShipAddress', title: '发货地址', width: 180, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cMemo', title: '备注', width: 110, style: { textOverflow: 'ellipsis' as const } },
      { field: 'sender', title: '送货人', width: 90 },
      { field: 'senddate', title: '送货时间', width: 160, fieldFormat: (r: MainRow) => fmtDateTime(r.senddate) },
      { field: 'signback', title: '状态', width: 90, align: 'center', fieldFormat: (r: MainRow) => fmtSignback(r.signback), style: signbackCellStyle },
      {
        field: '_action',
        title: '操作',
        width: 100,
        align: 'center',
        cellType: 'button',
        text: signbackButtonText,
        style: { color: signbackQuery.value.isSignback ? '#f56c6c' : '#67c23a' }
      }
    ],
    signbackRows.value
  )
)
function onSignbackReady(instance: BaseTableAPI) {
  signbackTableInstance = instance
}
function onSignbackCheckboxChange(args: { col: number; row: number; checked: boolean }) {
  const rec = signbackTableInstance?.getRecordByCell(args.col, args.row) as MainRow | null
  if (!rec) return
  rec._checked = args.checked
  if (args.checked) signbackChecked.value.add(rec.dlid)
  else signbackChecked.value.delete(rec.dlid)
  signbackTableInstance?.updateCellContent(args.col, args.row)
}
/** 行点击打开签回明细弹窗（点操作列/勾选列不触发） */
function onSignbackClickCell(args: { field?: string; col: number; row: number }) {
  if (args?.field === '_checked' || args?.field === '_action') return
  const row = signbackTableInstance?.getRecordByCell(args.col, args.row) as MainRow | null
  if (row) selectSignbackRow(row)
}
/** 操作列按钮点击：整单签回 / 取消签回（按视图状态分发） */
function onSignbackButtonClick(args: { col: number; row: number }) {
  const rec = signbackTableInstance?.getRecordByCell(args.col, args.row) as MainRow | null
  if (!rec) return
  if (signbackQuery.value.isSignback) doCancelSignback(rec.dlid, rec.cdlcode)
  else doSignbackAll(rec.dlid, rec.cdlcode)
}

// ---------- 查询表 ----------
const queryTableKey = ref(0)
const queryTableOptions = computed(() =>
  baseListOptions(
    [
      { field: 'cdlcode', title: '发货单号', width: 190, style: { textOverflow: 'ellipsis' as const } },
      { field: 'ccusname', title: '客户名称', width: 200, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cShipAddress', title: '发货地址', width: 180, style: { textOverflow: 'ellipsis' as const } },
      { field: 'cMemo', title: '备注', width: 110, style: { textOverflow: 'ellipsis' as const } },
      { field: 'sender', title: '送货人', width: 90 },
      { field: 'senddate', title: '送货时间', width: 160, fieldFormat: (r: MainRow) => fmtDateTime(r.senddate) },
      { field: 'dmodifysystime', title: '最后修改', width: 160, fieldFormat: (r: MainRow) => fmtDateTime(r.dmodifysystime) },
      { field: 'signback', title: '签回状态', width: 90, align: 'center', fieldFormat: (r: MainRow) => fmtSignback(r.signback), style: signbackCellStyle }
    ],
    queryRows.value
  )
)

onMounted(async () => {
  window.addEventListener('resize', onWindowResize)
  if (hasPerm(PERM['erp_dispatch:assign'])) {
    await Promise.all([loadOperators(), loadAssign()])
  }
  if (hasPerm(PERM['erp_dispatch:query'])) loadQuery()
  if (hasPerm(PERM['erp_dispatch:signback'])) loadSignback()
})
onUnmounted(() => {
  window.removeEventListener('resize', onWindowResize)
})
</script>

<style scoped>
.dispatch-signback :deep(.el-table) {
  margin-top: 4px;
}
</style>
