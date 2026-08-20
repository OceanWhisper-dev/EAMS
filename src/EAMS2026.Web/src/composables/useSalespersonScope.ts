/**
 * 业务员数据范围 composable
 * 业务员（非主管）只能看到自己的选项，主管/非业务员能看到所有业务员
 * ReportViewer 与 VouchModify 三件套共用此逻辑
 */
import { ref, computed } from 'vue'

export interface SalespersonInfo {
  isSalesperson: boolean
  type?: string
  salespersonCode?: string
  salespersonName?: string
}

export function useSalespersonScope() {
  const salespersonList = ref<{ code: string; name: string }[]>([])
  const currentSalesperson = ref<SalespersonInfo | null>(null)

  // 业务员（非主管）只能看到自己的选项，主管/非业务员能看到所有业务员
  const isRestrictedSalesperson = computed(() =>
    currentSalesperson.value?.isSalesperson && currentSalesperson.value?.type !== 'supervisor'
  )
  const filteredSalespersonList = computed(() => {
    if (isRestrictedSalesperson.value && currentSalesperson.value?.salespersonCode) {
      return salespersonList.value.filter(sp => sp.code === currentSalesperson.value?.salespersonCode)
    }
    return salespersonList.value
  })

  return { salespersonList, currentSalesperson, isRestrictedSalesperson, filteredSalespersonList }
}
