/**
 * 报表状态缓存 composable（切换报表时保留，避免重复加载）
 * 泛型 T 为报表状态快照类型（由调用方定义，如 ReportCacheEntry）
 * Q1 修复：增加缓存上限 MAX_ENTRIES，超限时按保存顺序清理最旧的条目，
 *   避免长期切换报表导致缓存无限增长（内存泄漏风险）。
 */
import { ref } from 'vue'

/** 缓存最大条目数（超出时清理最旧的） */
const MAX_ENTRIES = 20

export function useReportCache<T>() {
  const cache = new Map<number, T>()
  /** 保存顺序（用于超限清理最旧条目；Map 本身按插入序迭代） */
  const saveOrder: number[] = []
  /** 切换报表时保存前一个报表到缓存 */
  const previousId = ref<number | null>(null)

  function save(id: number, entry: T) {
    cache.set(id, entry)
    // 记录保存顺序（重复保存时移到末尾）
    const idx = saveOrder.indexOf(id)
    if (idx >= 0) saveOrder.splice(idx, 1)
    saveOrder.push(id)

    // Q1 修复：超限时清理最旧条目（Map 插入序 = saveOrder 顺序）
    while (saveOrder.length > MAX_ENTRIES) {
      const oldest = saveOrder.shift()
      if (oldest !== undefined) cache.delete(oldest)
    }
  }

  function get(id: number): T | undefined {
    return cache.get(id)
  }

  function clear() {
    cache.clear()
    saveOrder.length = 0
  }

  return { cache, previousId, save, get, clear }
}
