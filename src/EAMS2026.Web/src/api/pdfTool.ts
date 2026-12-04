import api from '@/utils/request'

/** 版本清单条目 */
export interface PdfToolVersionInfo {
  version: string
  fileName: string
  sizeBytes: number
  updatedAt: string
}

/** 版本清单（当前版本 + 已保留版本列表） */
export interface PdfToolManifest {
  current: string | null
  versions: PdfToolVersionInfo[]
}

/** 信创PDF工具箱（XCPDF）版本管理 */
export const pdfToolApi = {
  getManifest: () => api.get<PdfToolManifest>('/system/pdf-tool/manifest'),
  checkLatest: () => api.get<{ latestVersion: string | null }>('/system/pdf-tool/check-latest'),
  upgrade: () => api.post('/system/pdf-tool/upgrade'),
  upload: (file: File) => {
    const form = new FormData()
    form.append('file', file)
    return api.post('/system/pdf-tool/upload', form, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
  },
  switchTo: (version: string) => api.post(`/system/pdf-tool/switch/${version}`),
  delete: (version: string) => api.delete(`/system/pdf-tool/${version}`)
}
