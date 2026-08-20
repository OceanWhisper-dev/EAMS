import { ref } from 'vue'
import { connectImportTask, disconnectImportTask } from '@/utils/signalr'
import { ElMessage } from 'element-plus'
import type { HubConnection } from '@microsoft/signalr'

export interface ImportTaskHandlers {
  /** 导入完成后的额外处理（如刷新列表），可异步 */
  onCompleted?: (message: string) => void | Promise<void>
}

/** B5 修复：任务默认超时（10 分钟）——断连且服务端未回 Completed/Failed 时进度条不再永久卡死 */
const DEFAULT_TASK_TIMEOUT_MS = 10 * 60 * 1000

/**
 * 考勤导入任务（SignalR 进度订阅）组合式函数。
 * 封装：连接 Hub → 订阅 ProgressUpdate/Completed/Failed → 完成后断开连接。
 * 消除 Report.vue 与 Import.vue 中重复的导入任务逻辑。
 */
export function useImportTask() {
  const showProgress = ref(false)
  const progressValue = ref(0)

  // B5 修复：记录本实例注册的处理器与活跃任务，供 dispose 卸载清理
  let activeConn: HubConnection | null = null
  const registeredHandlers: { event: string; fn: (...args: any[]) => void }[] = []
  let activeTaskId = ''

  /**
   * 组件卸载清理：移除本实例全部处理器并断开连接。
   * 连接引用计数在 utils/signalr.ts 中维护，并发任务不会互相误杀。
   */
  function dispose() {
    if (activeConn) {
      registeredHandlers.forEach(h => activeConn!.off(h.event, h.fn))
      registeredHandlers.length = 0
    }
    if (activeTaskId) {
      void disconnectImportTask(activeTaskId)
      activeTaskId = ''
    }
    activeConn = null
  }

  /**
   * 启动并等待导入任务完成。
   * @param taskId 导入任务ID（importAllStart 返回）
   * @param taskHandlers 完成/失败回调
   * @param timeoutMs 任务超时（默认 10 分钟）
   * @throws 任务失败、连接异常或超时时抛出
   */
  async function runImportTask(taskId: string, taskHandlers: ImportTaskHandlers = {}, timeoutMs = DEFAULT_TASK_TIMEOUT_MS) {
    const conn = await connectImportTask(taskId)
    activeConn = conn
    activeTaskId = taskId
    showProgress.value = true
    progressValue.value = 0

    // 清掉上一次运行残留的处理器（同一实例复用/并发场景）
    registeredHandlers.forEach(h => conn.off(h.event, h.fn))
    registeredHandlers.length = 0

    return new Promise<void>((resolve, reject) => {
      let settled = false
      let timer: ReturnType<typeof setTimeout> | null = null

      /** B5：统一收尾（completed/failed/timeout 任一到达即结束，避免重复处理） */
      const finish = async (mode: 'completed' | 'failed' | 'timeout', message: string) => {
        if (settled) return
        settled = true
        if (timer) { clearTimeout(timer); timer = null }
        registeredHandlers.forEach(h => conn.off(h.event, h.fn))
        registeredHandlers.length = 0
        showProgress.value = false
        progressValue.value = 0
        activeConn = null
        activeTaskId = ''
        await disconnectImportTask(taskId)

        if (mode === 'completed') {
          ElMessage.success(message || '导入完成')
          if (taskHandlers.onCompleted) await taskHandlers.onCompleted(message)
          resolve()
        } else if (mode === 'failed') {
          ElMessage.error(message || '导入失败')
          reject(new Error(message))
        } else {
          // B5：超时兜底——服务端断连且未回 Completed/Failed 时强制结束，防进度条卡死
          ElMessage.warning(message || '导入任务超时，请稍后刷新查看结果')
          reject(new Error(message))
        }
      }

      const onProgress = (data: { taskId: string; progress: number; message: string }) => {
        if (data.taskId !== taskId) return // 只响应本任务进度
        progressValue.value = data.progress
      }
      const onCompleted = (data: { taskId: string; message: string }) => {
        if (data.taskId !== taskId) return
        void finish('completed', data.message)
      }
      const onFailed = (data: { taskId: string; message: string }) => {
        if (data.taskId !== taskId) return
        void finish('failed', data.message)
      }

      const register = (event: string, fn: (...args: any[]) => void) => {
        conn.on(event, fn)
        registeredHandlers.push({ event, fn })
      }
      register('ProgressUpdate', onProgress)
      register('Completed', onCompleted)
      register('Failed', onFailed)

      // B5：超时兜底
      timer = setTimeout(() => void finish('timeout', '导入任务超时，请稍后刷新查看结果'), timeoutMs)
    })
  }

  return { showProgress, progressValue, runImportTask, dispose }
}
