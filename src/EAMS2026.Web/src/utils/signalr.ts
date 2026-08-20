import * as signalR from '@microsoft/signalr'
import { useAuthStore } from '@/stores/auth'

// B5 修复：任务引用计数管理。
// 原实现 getImportConnection(taskId) 忽略 taskId、全局单连接：
//   - 并发任务在相同事件上重复注册 conn.on 处理器，前一个任务完成时
//     disconnectImportTask 直接 stop()，把后一个任务一起杀掉；
//   - 组件卸载也无清理逻辑。
// 现改为：连接全局唯一，但按 taskId 记录活跃任务集合，
// 仅当活跃任务数为 0 时才真正 stop()，并发任务互不干扰。

let connection: signalR.HubConnection | null = null

/** 当前活跃的任务 ID 集合（用于连接引用计数） */
const activeTasks = new Set<string>()

export function getImportConnection(): signalR.HubConnection {
  if (connection) return connection

  const authStore = useAuthStore()

  connection = new signalR.HubConnectionBuilder()
    .withUrl('/hubs/import', {
      accessTokenFactory: () => authStore.token
    })
    .withAutomaticReconnect()
    .build()

  return connection
}

/**
 * 建立连接并加入指定任务分组。
 * 已连接则复用；同一任务重复 join 由 Hub 幂等处理。
 */
export async function connectImportTask(taskId: string): Promise<signalR.HubConnection> {
  const conn = getImportConnection()
  if (conn.state === signalR.HubConnectionState.Disconnected) {
    await conn.start()
  }
  await conn.invoke('JoinTaskGroup', taskId)
  activeTasks.add(taskId)
  return conn
}

/**
 * 任务结束/取消时调用：离开分组并从活跃集合移除。
 * 仅当无其它活跃任务时才断开连接（避免并发任务互相中断）。
 */
export async function disconnectImportTask(taskId?: string) {
  if (!connection) return
  try {
    if (taskId) {
      activeTasks.delete(taskId)
      if (connection.state === signalR.HubConnectionState.Connected) {
        await connection.invoke('LeaveTaskGroup', taskId)
      }
    }
    // 并发保护：还有其它任务在跑时不 stop 连接
    if (activeTasks.size === 0) {
      await connection.stop()
      connection = null
    }
  } catch (e) { console.warn('[signalr] disconnectImportTask failed', e) }
}

/** 强制清理全部任务并断开连接（组件卸载兜底） */
export async function resetImportConnection() {
  activeTasks.clear()
  if (connection) {
    try { await connection.stop() } catch (e) { console.warn('[signalr] resetImportConnection failed', e) }
    connection = null
  }
}
