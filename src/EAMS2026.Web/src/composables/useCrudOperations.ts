import { ElMessage, ElMessageBox } from 'element-plus'
import { importExportApi, downloadBlob } from '@/api/system'
import { openPrintWindow, type PrintColumn } from '@/utils/print'

/**
 * CRUD 页面通用操作（导入/导出/打印）组合式函数
 * C6 修复：抽取 DayType/EmployeeClassRef/FeeCalculator/Holiday 等考勤页面逐字复制的
 * handleExport / handleImport / handlePrint 逻辑，统一封装、避免漏改。
 * 注意：系统模块（User/Role/Permission/Employee）页面重构尚未接入，本封装当前仅考勤页使用。
 */
export function useCrudOperations(options: {
  /** 后端导入/导出模块名（如 'day-type'、'department'） */
  module: string
  /** 导出文件名前缀（如 '考勤类型'） */
  fileNamePrefix: string
  /** 数据刷新回调（导入成功后调用） */
  onRefresh?: () => void | Promise<void>
  /** 打印标题 */
  printTitle?: string
  /** 打印列定义（可选，不传则禁用打印） */
  printColumns?: PrintColumn<any>[]
  /** 打印数据源（可选） */
  printData?: () => any[]
}) {
  /** 导出为 xlsx */
  async function handleExport() {
    try {
      const res: any = await importExportApi.exportData(options.module)
      downloadBlob(res as unknown as Blob, `${options.fileNamePrefix}_${new Date().toISOString().slice(0, 10)}.xlsx`)
      ElMessage.success('导出成功')
    } catch (e: any) {
      // C4 修复：拦截器已统一弹窗，此处仅对本地异常提示
      if (!e?.handledByInterceptor) ElMessage.error('导出失败')
    }
  }

  /** 导入 xlsx（支持覆盖/跳过两种模式，与历史页面行为一致） */
  async function handleImport() {
    const input = document.createElement('input')
    input.type = 'file'
    input.accept = '.xlsx,.xls'
    input.onchange = async (e: any) => {
      const file = e.target.files?.[0]
      if (!file) return
      try {
        const mode = await ElMessageBox.confirm(
          '检测到导入文件，请选择导入模式：',
          '导入模式',
          {
            confirmButtonText: '覆盖更新',
            cancelButtonText: '跳过重复',
            distinguishCancelAndClose: true
          }
        ).then(() => 'overwrite').catch((action: string) => {
          if (action === 'cancel') return 'skip'
          throw new Error('cancelled')
        })

        const overwrite = mode === 'overwrite'
        const res: any = await importExportApi.importData(options.module, file, overwrite)
        const data = res.data || {}
        const { successCount = 0, failCount = 0, errors = [] } = data
        if (failCount > 0 && errors.length > 0) {
          await ElMessageBox.alert(errors.join('\n'), `导入完成：成功${successCount}条，失败${failCount}条`, { type: 'warning' })
        } else {
          ElMessage.success(res.message || `导入完成：成功${successCount}条`)
        }
        if (options.onRefresh) await options.onRefresh()
      } catch (err: any) {
        if (err?.message !== 'cancelled') {
          // 修复：Error 对象与字符串比较恒不相等，需比较 message 属性
          if (!err?.handledByInterceptor) ElMessage.error(err.message || '导入失败')
        }
      }
    }
    input.click()
  }

  /** 打印列表 */
  function handlePrint() {
    if (!options.printTitle || !options.printColumns || !options.printData) return
    const data = options.printData()
    if (!data.length) {
      ElMessage.warning('暂无数据可打印')
      return
    }
    openPrintWindow(options.printTitle, options.printColumns, data)
  }

  return { handleExport, handleImport, handlePrint }
}
