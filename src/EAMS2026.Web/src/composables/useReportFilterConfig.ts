/**
 * 报表过滤配置 composable（全局单例）
 * 阈值含义：字段去重值少于该值时显示多选框，否则显示比较符+输入框
 * 修改后自动持久化到 localStorage，所有报表过滤条件生效
 */
import { ref, watch } from 'vue'

const STORAGE_KEY = 'report_filter_multi_threshold'
const DEFAULT_VALUE = 50

/** 模块级单例状态，所有 useReportFilterConfig() 调用共享同一实例 */
const threshold = ref(DEFAULT_VALUE)

// 初始化：从 localStorage 加载
const saved = localStorage.getItem(STORAGE_KEY)
if (saved !== null) {
  const n = Number(saved)
  if (!isNaN(n) && n > 0) {
    threshold.value = Math.round(n)
  }
}

// 变化时持久化
watch(threshold, (val) => {
  localStorage.setItem(STORAGE_KEY, String(val))
})

export function useReportFilterConfig() {
  function setThreshold(val: number) {
    if (val > 0) {
      threshold.value = Math.round(val)
    }
  }

  return { threshold, setThreshold }
}
