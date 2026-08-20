<template>
  <div class="tax-import">
    <el-card>
      <el-alert
        type="info"
        :closable="false"
        show-icon
        title="导入数电票平台导出的 xlsx 文件"
        description="文件需包含「发票基础信息」与「信息汇总表」两个工作表。导入后自动解析备注、建立ERP关联并尝试自动核销。"
        class="mb-16"
      />

      <el-upload
        drag
        :auto-upload="false"
        :limit="1"
        accept=".xlsx,.xls"
        :on-change="handleFileChange"
        :on-remove="handleFileRemove"
        :file-list="fileList"
      >
        <el-icon class="el-icon--upload"><UploadFilled /></el-icon>
        <div class="el-upload__text">拖拽文件到此处，或 <em>点击选择文件</em></div>
        <template #tip>
          <div class="el-upload__tip">仅支持 .xlsx / .xls 文件</div>
        </template>
      </el-upload>

      <el-button
        type="primary"
        :loading="importing"
        :disabled="!selectedFile"
        class="mt-16"
        @click="handleImport"
      >
        {{ importing ? '导入核销中...' : '导入并核销' }}
      </el-button>
    </el-card>

    <!-- 导入结果 -->
    <el-card v-if="result" class="mt-16">
      <template #header>导入结果</template>
      <el-descriptions :column="3" border>
        <el-descriptions-item label="导入总数">{{ result.total }}</el-descriptions-item>
        <el-descriptions-item label="保存成功">{{ result.savedCount }}</el-descriptions-item>
        <el-descriptions-item label="自动核销">
          <el-tag type="success" size="small">{{ result.verifiedCount }}</el-tag>
        </el-descriptions-item>
      </el-descriptions>

      <el-alert
        v-if="result.notExistErp"
        type="warning"
        show-icon
        :closable="false"
        class="mt-16"
        title="以下备注中的单据在ERP中不存在："
        :description="result.notExistErp"
      />

      <el-alert
        v-if="result.ambiguousSdphm.length"
        type="warning"
        show-icon
        :closable="false"
        class="mt-16"
        title="以下税票备注单据尾号匹配到多条ERP单据，无法唯一确认，已跳过自动核销（请在「核销处理」中人工确认）："
      >
        <template #default>
          <el-tag v-for="sdphm in result.ambiguousSdphm" :key="sdphm" size="small" class="mr-8">
            {{ sdphm }}
          </el-tag>
        </template>
      </el-alert>

      <el-alert
        v-if="result.unverifiedSdphm.length"
        type="warning"
        show-icon
        :closable="false"
        class="mt-16"
        title="以下税票未通过自动核销（可在「核销处理」中手工核销）："
      >
        <template #default>
          <el-tag v-for="sdphm in result.unverifiedSdphm" :key="sdphm" size="small" class="mr-8">
            {{ sdphm }}
          </el-tag>
        </template>
      </el-alert>

      <el-alert
        v-if="Object.keys(result.failReasons ?? {}).length"
        type="error"
        show-icon
        :closable="false"
        class="mt-16"
        title="以下税票导入失败（已跳过，不影响其余税票）："
      >
        <template #default>
          <div v-for="(reason, sdphm) in result.failReasons" :key="sdphm" class="fail-item">
            <b>{{ sdphm }}</b>：{{ reason }}
          </div>
        </template>
      </el-alert>
    </el-card>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { ElMessage } from 'element-plus'
import { UploadFilled } from '@element-plus/icons-vue'
import type { UploadFile } from 'element-plus'
import { taxInvoiceApi } from '@/api/taxInvoice'
import type { TaxImportResult } from '@/api/taxInvoice'

const fileList = ref<UploadFile[]>([])
const selectedFile = ref<File | null>(null)
const importing = ref(false)
const result = ref<TaxImportResult | null>(null)

function handleFileChange(file: UploadFile) {
  selectedFile.value = file.raw ?? null
}

function handleFileRemove() {
  selectedFile.value = null
  result.value = null
}

async function handleImport() {
  if (!selectedFile.value) {
    ElMessage.warning('请先选择要导入的 xlsx 文件')
    return
  }
  importing.value = true
  try {
    const res = await taxInvoiceApi.importFile(selectedFile.value)
    result.value = res.data!
    ElMessage.success(`导入完成：共 ${res.data!.total} 张，自动核销 ${res.data!.verifiedCount} 张`)
  } finally {
    importing.value = false
  }
}
</script>

<style scoped>
.mb-16 { margin-bottom: 16px; }
.mt-16 { margin-top: 16px; }
.mr-8 { margin-right: 8px; }
.fail-item { line-height: 1.8; }
</style>
