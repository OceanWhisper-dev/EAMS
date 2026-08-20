/** 数据库备份（DB-BACKUP）共享工具：文件大小/时间格式化（Q1 拆分后各子组件复用） */
export function formatSize(bytes: number): string {
  if (!bytes) return '0 B'
  if (bytes < 1024) return `${bytes} B`
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`
  if (bytes < 1024 * 1024 * 1024) return `${(bytes / 1024 / 1024).toFixed(1)} MB`
  return `${(bytes / 1024 / 1024 / 1024).toFixed(2)} GB`
}

export function formatTime(v: string): string {
  return v ? v.replace('T', ' ').slice(0, 19) : ''
}
