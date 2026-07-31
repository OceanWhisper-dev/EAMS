<template>
  <div class="erp-product-ref">
    <el-input
      :model-value="modelValue"
      :placeholder="placeholder || '请输入存货编码/名称'"
      :disabled="disabled"
      :size="size"
      @input="onInput"
      @keyup.enter="onSearch"
    >
      <template #append>
        <el-button :disabled="disabled" @click="openPicker">ERP参照</el-button>
      </template>
    </el-input>
    <!-- ERP商品参照弹窗 -->
    <el-dialog v-model="pickerVisible" title="ERP商品参照" width="700px" append-to-body>
      <el-input
        v-model="keyword"
        placeholder="输入存货编码/名称/规格"
        clearable
        style="margin-bottom:12px"
        @keyup.enter="searchProducts"
      />
      <el-table :data="productList" stripe highlight-current-row @row-click="selectProduct" v-loading="searching">
        <el-table-column prop="invCode" label="存货编码" width="120" />
        <el-table-column prop="invName" label="存货名称" min-width="160" />
        <el-table-column prop="invStd" label="规格型号" width="120" />
        <el-table-column prop="comUnitName" label="单位" width="60" />
      </el-table>
      <template #footer>
        <el-button @click="pickerVisible = false">关闭</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { signFormApi } from '@/api/signForm'

const props = defineProps<{
  modelValue?: string
  placeholder?: string
  disabled?: boolean
  size?: 'large' | 'default' | 'small'
}>()

const emit = defineEmits<{
  (e: 'update:modelValue', val: string): void
  (e: 'change', val: string): void
  (e: 'input', val: string): void
}>()

const pickerVisible = ref(false)
const keyword = ref('')
const productList = ref<any[]>([])
const searching = ref(false)

function onInput(val: string) {
  emit('update:modelValue', val)
  emit('input', val)
}

function onSearch() {
  keyword.value = props.modelValue || ''
  if (keyword.value) searchProducts()
  pickerVisible.value = true
}

function openPicker() {
  keyword.value = props.modelValue || ''
  pickerVisible.value = true
  if (keyword.value) searchProducts()
}

async function searchProducts() {
  searching.value = true
  try {
    const res = await signFormApi.queryProducts(keyword.value, 1, 50)
    productList.value = res.data || []
  } catch { /* ignore */ }
  finally { searching.value = false }
}

function selectProduct(row: any) {
  emit('update:modelValue', row.invCode)
  emit('change', row.invCode)
  pickerVisible.value = false
}
</script>
