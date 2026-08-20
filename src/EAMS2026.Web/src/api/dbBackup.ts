import api from '@/utils/request'

export interface DbBackupConfig {
  enabled: string
  time: string
  retention: string
  path: string
  remoteDir: string
  pgDumpPath: string
  lastRunAt: string
  lastResult: string
}

export interface DbBackupHistoryRow {
  id: number
  fileName: string
  fileSize: number
  status: string
  message: string
  createdAt: string
}

/** 跨环境恢复：备份文件检查结果 */
export interface DbBackupCheckResult {
  valid: boolean
  fileName: string
  fileSize: number
  totalObjects: number
  tables: number
  dataTables: number
  sequences: number
  indexes: number
  others: number
  objects: string[]
}

/** 数据库备份（DB-BACKUP 功能） */
export const dbBackupApi = {
  getConfig: () => api.get<DbBackupConfig>('/system/db-backup/config'),
  // 更新配置不含只读展示字段（lastRunAt/lastResult）
  updateConfig: (data: Omit<DbBackupConfig, 'lastRunAt' | 'lastResult'>) => api.put<string>('/system/db-backup/config', data),
  runNow: () => api.post<string>('/system/db-backup/run'),
  // DB-RESTORE：从备份历史恢复数据库（pg_restore 覆盖当前库；后端恢复前自动备份当前库）
  restore: (id: number) => api.post<string>(`/system/db-backup/restore/${id}`),
  // 跨环境恢复：上传 .dump → 检查 → 确认恢复
  upload: (file: File) => {
    const fd = new FormData()
    fd.append('file', file)
    return api.post<{ fileName: string }>('/system/db-backup/upload', fd)
  },
  checkUpload: (fileName: string) => api.post<DbBackupCheckResult>('/system/db-backup/check', { fileName }),
  restoreUpload: (fileName: string) => api.post<string>('/system/db-backup/restore-upload', { fileName }),
  // 下载备份文件（responseType blob，由调用方触发浏览器下载）
  download: (id: number) => api.get<Blob>(`/system/db-backup/download/${id}`, { responseType: 'blob' }),
  getHistory: (params: { page: number; pageSize: number }) =>
    api.get<{ rows: DbBackupHistoryRow[]; total: number }>('/system/db-backup/history', { params })
}
