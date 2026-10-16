<template>
  <div>
    <div class="page-header">
      <h3>{{ report?.title || '报表查看' }}</h3>
      <div>
        <el-button @click="handleBack">返回</el-button>
        <el-button v-if="canManage" @click="handleEdit">编辑</el-button>
        <el-dropdown v-if="canExport && report && activeTab === 'table'" @command="handleExport" split-button type="success">
          导出
          <template #dropdown>
            <el-dropdown-menu>
              <el-dropdown-item command="xlsx">Excel (.xlsx)</el-dropdown-item>
              <el-dropdown-item command="csv">CSV (.csv)</el-dropdown-item>
            </el-dropdown-menu>
          </template>
        </el-dropdown>
      </div>
    </div>

    <!-- 过滤条件面板（子组件：ReportFilterPanel，v-model 双向同步 filterValues） -->
    <ReportFilterPanel
      v-if="report?.filters?.length"
      :filters="report.filters"
      :select-options="selectOptions"
      :filtered-salesperson-list="filteredSalespersonList"
      :is-restricted-salesperson="isRestrictedSalesperson"
      v-model:filter-values="filterValues"
      @search="handleExecute"
      @reset="handleReset"
    />

    <!-- 执行信息：显示后端查询耗时 + 前端总耗时 -->
    <div v-if="executionInfo" class="execution-bar">
      后端查询: {{ executionInfo.durationMs }}ms | 数据行: {{ executionInfo.rowCount }}
      <span v-if="totalLoadTime > 0"> | 总加载: {{ totalLoadTime }}ms</span>
    </div>

    <!-- 加载中提示（查询中始终显示） -->
    <el-card v-if="loading" v-loading="loading" element-loading-text="正在查询数据..." style="min-height:120px">
      <el-empty v-if="!result.rows.length && !pivotRows.length" description="正在查询数据..." />
    </el-card>

    <!-- 数据/透视表 Tabs -->
    <el-tabs v-if="result.rows.length || pivotRows.length" v-model="activeTab">
      <el-tab-pane label="数据表" name="table">
        <el-card ref="tableContainerRef" v-loading="loading">
          <!-- 数据表格式工具栏 -->
          <div class="table-view-toolbar">
            <el-dropdown @command="handleTableViewCommand" size="small">
              <el-button size="small">
                格式 <el-icon><arrow-down /></el-icon>
              </el-button>
              <template #dropdown>
                <el-dropdown-menu>
                  <el-dropdown-item command="save">保存当前格式</el-dropdown-item>
                  <el-dropdown-item command="load">加载格式</el-dropdown-item>
                  <el-dropdown-item v-if="selectedViewId" command="share" divided>共享格式</el-dropdown-item>
                </el-dropdown-menu>
              </template>
            </el-dropdown>
            <el-button size="small" @click="showColumnSettings">
              <el-icon><setting /></el-icon> 列设置
            </el-button>
            <el-button size="small" @click="filterDialogVisible = true" :type="filterActive ? 'warning' : 'default'">
              <el-icon><filter /></el-icon> 过滤<template v-if="filterActive"> ({{ dataFilters.length }})</template>
            </el-button>
            <span v-if="activeViewName" class="active-view-name">
              当前格式: {{ activeViewName }}
            </span>
          </div>

          <!-- 分组小计提示（字段勾选"分组"后显示） -->
          <div v-if="hasGrouping && groupHint" class="group-hint">{{ groupHint }}</div>

          <ListTable
            :options="vTableOptions"
            :records="vTableRecords"
            :height="vTableHeight"
            :on-error="handleVTableError"
            @on-sort-click="handleVTableSortChange"
            style="width:100%;"
          />

          <!-- 汇总行（M-TOTAL 设置化）：单行显示，每项格式「key：本页汇总值/本次查询汇总值」，
               标题「汇总」加粗、括号说明「(当前页/总量)」正常字体（用户要求括号不随 strong 加粗） -->
          <div v-if="summaryKeys.length" class="summary-row">
            <strong>汇总</strong>(当前页/总量): 
            <span v-for="key in summaryKeys" :key="key" class="summary-item">
              {{ key }}: {{ formatSummaryValue(result.summary?.[key]) }}/{{ formatSummaryValue(result.totalSummary?.[key]) }}
            </span>
          </div>

          <!-- 分页：仅SQL报表显示，存储过程报表不显示 -->
          <div v-if="!isStoredProcedure && result.rows.length > 0" class="pagination-row">
            <el-pagination
              v-model:current-page="currentPage"
              v-model:page-size="pageSize"
              :total="result.pagination?.total || filteredRows.length"
              :page-sizes="[20, 50, 100, 200]"
              layout="total, sizes, prev, pager, next"
              @current-change="handlePageChange"
              @size-change="handleSizeChange"
            />
          </div>
        </el-card>
      </el-tab-pane>
      <el-tab-pane label="透视表" name="pivot">
        <PivotTable
          v-loading="pivotLoading"
          :key="report?.id"
          :report-id="report!.id"
          :columns="result.columns"
          :rows="pivotRows.length > 0 ? pivotRows : result.rows"
        />
      </el-tab-pane>
    </el-tabs>

    <!-- 无数据时 -->
    <el-card v-else v-loading="loading">
      <el-empty description="暂无数据" />
    </el-card>

    <!-- 图表（ChartPanel 子组件：echarts 生命周期集中管理） -->
    <ChartPanel :charts="report?.charts || []" :rows="result.rows" />

    <!-- 数据表过滤对话框 -->
    <!-- 数据表过滤条件对话框（子组件） -->
    <DataFilterDialog
      :visible="filterDialogVisible"
      :columns="result.columns"
      :rows="result.rows"
      :data-filters="dataFilters"
      @update:visible="filterDialogVisible = $event"
      @applied="handleFilterApplied"
      @reset="handleFilterReset"
    />

    <!-- 保存格式对话框 -->
    <el-dialog v-model="tableViewDialogVisible" title="保存数据表格式" width="420px">
      <el-form :model="editingView" label-width="80px">
        <el-form-item label="名称">
          <el-input v-model="editingView.viewName" placeholder="输入格式名称，如: 默认视图" />
        </el-form-item>
        <el-form-item label="说明">
          <span class="form-desc">将保存当前列顺序、宽度和对齐方式</span>
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="tableViewDialogVisible = false">取消</el-button>
        <el-button type="primary" :loading="tableViewSaveLoading" @click="handleSaveTableView">保存</el-button>
      </template>
    </el-dialog>

    <!-- 加载格式对话框 -->
    <el-dialog v-model="tableViewLoadVisible" title="加载格式" width="560px">
      <div v-if="tableViews.length === 0" class="empty-hint">暂无已保存的格式</div>
      <el-radio-group v-else v-model="selectedViewId" class="table-view-list">
        <el-radio v-for="v in tableViews" :key="v.id" :value="v.id" class="table-view-item">
          <div class="view-item-content">
            <span class="view-name">{{ v.viewName }}</span>
            <span class="view-meta">
              {{ v.isDefault ? '系统缺省' : (v.creatorName || '我') }}
              · {{ formatDate(v.updatedAt) }}
              <el-tag v-if="v.isShared" size="small" type="warning">已共享</el-tag>
            </span>
          </div>
          <el-button v-if="!v.isDefault" size="small" type="danger" text @click.stop="handleDeleteTableView(v.id)">
            删除
          </el-button>
        </el-radio>
      </el-radio-group>
      <template #footer>
        <el-button @click="tableViewLoadVisible = false">取消</el-button>
        <el-button type="primary" :disabled="!selectedViewId" @click="applySelectedView">应用</el-button>
      </template>
    </el-dialog>

    <!-- 共享格式对话框 -->
    <el-dialog v-model="tableViewShareVisible" title="共享格式" width="500px">
      <div class="share-section">
        <div class="share-form-row">
          <el-select v-model="shareTargetType" style="width:100px">
            <el-option label="用户" value="user" />
            <el-option label="角色" value="role" />
          </el-select>
          <el-input v-model.number="shareTargetId" :placeholder="shareTargetType === 'user' ? '用户ID' : '角色ID'" type="number" min="1" style="flex:1" />
          <el-button type="primary" :loading="shareLoading" @click="handleAddShare">添加</el-button>
        </div>
        <el-divider />
        <div v-if="currentShares.length === 0" class="empty-hint">暂无共享目标</div>
        <el-table v-else :data="currentShares" size="small" max-height="300">
          <el-table-column prop="targetName" label="目标" min-width="120" />
          <el-table-column label="类型" width="80">
            <template #default="{ row }">
              <el-tag :type="row.targetType === 'user' ? '' : 'success'" size="small">
                {{ row.targetType === 'user' ? '用户' : '角色' }}
              </el-tag>
            </template>
          </el-table-column>
          <el-table-column label="操作" width="80">
            <template #default="{ row }">
              <el-button size="small" type="danger" text @click="handleRemoveShare(row.id)">取消</el-button>
            </template>
          </el-table-column>
        </el-table>
      </div>
    </el-dialog>

    <!-- 列设置对话框（子组件：Sortable 拖拽 + 可见性） -->
    <ColumnSettingsDialog
      :visible="columnSettingsVisible"
      :columns="result.columns"
      :visibility="columnVisibility"
      @update:visible="columnSettingsVisible = $event"
      @visibility-change="handleColumnVisibilityChange"
      @reorder="handleColumnReorder"
    />
  </div>
</template>

<script setup lang="ts">
import PivotTable from './components/PivotTable.vue'
import { ref, computed } from 'vue'
import { ArrowDown, Setting, Filter } from '@element-plus/icons-vue'
import { formatSummaryValue, formatDate } from '@/utils/date'
import DataFilterDialog from './components/DataFilterDialog.vue'
import ReportFilterPanel from './components/ReportFilterPanel.vue'
import ChartPanel from './components/ChartPanel.vue'
import ColumnSettingsDialog from './components/ColumnSettingsDialog.vue'
import { ListTable } from '@visactor/vue-vtable'
import { useReportViewer } from '@/composables/useReportViewer'

// Q1-ReportViewer 拆分：核心逻辑（加载/执行/分页/排序/筛选/列设置/VTable/格式管理/缓存）
// 已全部迁移至 composables/useReportViewer.ts，组件仅保留模板绑定与解构。
const {
  // 状态
  loading, canManage, canExport, activeTab, report, result, executionInfo,
  filterValues, currentPage, pageSize, currentSort,
  pivotRows, pivotLoading, totalLoadTime,
  dataFilters, filterDialogVisible, filterActive,
  columnVisibility, columnSettingsVisible,
  selectOptions, salespersonList, currentSalesperson, isRestrictedSalesperson, filteredSalespersonList,
  tableViews, tableViewDialogVisible, tableViewLoadVisible, tableViewShareVisible,
  tableViewSaveLoading, editingView, selectedViewId, currentShares,
  shareTargetType, shareTargetId, shareLoading,
  // computed
  filteredRows, visibleColumns, isStoredProcedure, hasGrouping, groupHint,
  vTableColumns, vTableSortState, vTableHeight, vTableRecords, vTableOptions,
  activeViewName,
  // 函数
  initColumnVisibility, showColumnSettings, handleColumnVisibilityChange, handleColumnReorder,
  handleVTableError, handleVTableSortChange, handlePageChange, handleSizeChange, fetchPage,
  saveToCache, resetReportState, loadReport, fetchPivotAllData, handleExecute,
  handleReset, handleBack, handleEdit, handleExport,
  buildViewParams, handleTableViewCommand, loadTableViews, applyViewParams,
  showSaveTableView, handleSaveTableView, showLoadTableView, applySelectedView,
  handleDeleteTableView, showTableViewShare, loadTableViewShares, handleAddShare, handleRemoveShare,
  handleFilterApplied, handleFilterReset,
} = useReportViewer()

// 模板容器引用（仅 DOM 引用，无逻辑依赖）
const tableContainerRef = ref<HTMLElement | null>(null)

// M-TOTAL 设置化：合并本页汇总 summary 与本次查询汇总 totalSummary 的键（并集），
// 供单行汇总区按「key：本页值/全量值」渲染；两者由后端按字段配置 summary_type 计算。
const summaryKeys = computed(() => {
  const keys = new Set<string>()
  Object.keys(result.value.summary || {}).forEach(k => keys.add(k))
  Object.keys(result.value.totalSummary || {}).forEach(k => keys.add(k))
  return Array.from(keys)
})
</script>

<style scoped>
.filter-card {
  margin-bottom: 12px;
}
.execution-bar {
  margin-bottom: 8px;
  font-size: 13px;
  color: #909399;
}
.summary-row {
  padding: 12px 16px;
  background: #f5f7fa;
  border-top: 1px solid #ebeef5;
  font-size: 13px;
}
.group-hint {
  padding: 6px 12px;
  font-size: 12px;
  color: #e6a23c;
  background: #fdf6ec;
  border: 1px solid #faecd8;
  border-radius: 4px;
  margin-bottom: 8px;
}
.summary-item {
  margin-right: 16px;
}
.pagination-row {
  display: flex;
  justify-content: flex-end;
  padding: 12px 0;
}
.pivot-card {
  margin-top: 16px;
}

/* 数据表格式工具栏 */
.table-view-toolbar {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 12px;
}
.active-view-name {
  font-size: 13px;
  color: #909399;
}
.form-desc {
  font-size: 13px;
  color: #909399;
}
.empty-hint {
  text-align: center;
  color: #909399;
  padding: 24px 0;
  font-size: 14px;
}
.table-view-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
  width: 100%;
}
.table-view-item {
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 100%;
  padding: 8px 12px;
  border: 1px solid #ebeef5;
  border-radius: 6px;
  transition: border-color 0.2s;
}
.table-view-item:hover {
  border-color: #409eff;
}
.view-item-content {
  display: flex;
  flex-direction: column;
  gap: 2px;
}
.view-name {
  font-weight: 500;
  font-size: 14px;
}
.view-meta {
  font-size: 12px;
  color: #909399;
}
.share-section {
  min-height: 200px;
}
.share-form-row {
  display: flex;
  gap: 8px;
  align-items: center;
}

/* 列设置对话框 */
.column-settings-body {
  min-height: 200px;
}
.column-settings-hint {
  font-size: 13px;
  color: #909399;
  margin-bottom: 12px;
}
.column-sort-list {
  display: flex;
  flex-direction: column;
  gap: 4px;
}
.column-sort-item {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 8px 12px;
  border: 1px solid #ebeef5;
  border-radius: 6px;
  background: #fff;
  transition: border-color 0.2s, box-shadow 0.2s;
  cursor: default;
}
.column-sort-item:hover {
  border-color: #409eff;
  box-shadow: 0 1px 4px rgba(64, 158, 255, 0.12);
}
.column-drag-handle {
  cursor: grab;
  color: #c0c4cc;
  font-size: 16px;
  user-select: none;
  line-height: 1;
}
.column-drag-handle:active {
  cursor: grabbing;
}
.column-name {
  font-weight: 500;
  font-size: 14px;
  flex: 1;
}
.column-field-name {
  font-size: 12px;
  color: #c0c4cc;
}
</style>
