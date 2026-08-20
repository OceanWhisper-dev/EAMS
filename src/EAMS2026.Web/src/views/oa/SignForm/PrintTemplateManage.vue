<template>
  <div class="print-template-manage">
    <el-card shadow="never">
      <template #header>
        <div class="header-row">
          <span>打印模板管理</span>
          <div>
            <el-select v-model="filterTypeCode" placeholder="选择签呈类型" clearable style="width:200px;margin-right:8px"
              @change="loadTemplates">
              <el-option v-for="t in signTypes" :key="t.templateCode" :label="t.templateName" :value="t.templateCode" />
            </el-select>
            <el-button type="primary" size="small" @click="showEditDialog(null)" :disabled="!filterTypeCode">+ 新建模板</el-button>
          </div>
        </div>
      </template>
      <el-table :data="list" v-loading="loading" stripe style="width:100%">
        <el-table-column prop="templateName" label="模板名称" min-width="200" />
        <el-table-column prop="templateCode" label="编码" width="150" />
        <el-table-column label="默认" width="60">
          <template #default="{row}">{{ row.isDefault ? '✅' : '' }}</template>
        </el-table-column>
        <el-table-column label="启用" width="60">
          <template #default="{row}">{{ row.isEnabled ? '✅' : '❌' }}</template>
        </el-table-column>
        <el-table-column label="操作" width="200" fixed="right">
          <template #default="{row}">
            <el-button type="primary" link size="small" @click="showEditDialog(row)">编辑</el-button>
            <el-button type="danger" link size="small" @click="handleDelete(row)">删除</el-button>
          </template>
        </el-table-column>
      </el-table>
    </el-card>

    <el-dialog v-model="dialogVisible" :title="editing ? '编辑打印模板' : '新建打印模板'" width="800px">
      <el-form :model="form" label-width="100px" size="small">
        <el-form-item label="模板编码" v-if="!editing" required>
          <el-input v-model="form.templateCode" placeholder="英文编码" />
        </el-form-item>
        <el-form-item label="模板名称" required>
          <el-input v-model="form.templateName" />
        </el-form-item>
        <el-form-item label="签呈类型" v-if="!editing">
          <el-tag>{{ typeName }}</el-tag>
        </el-form-item>
        <el-form-item label="设为默认">
          <el-switch v-model="form.isDefault" />
        </el-form-item>
        <el-form-item label="HTML模板">
          <div style="display:flex;gap:8px;margin-bottom:4px;">
            <el-button size="small" @click="importFromDisplay" :disabled="!filterTypeCode">从显示模板导入</el-button>
            <el-button size="small" @click="resetDefaultTemplate" :disabled="!filterTypeCode">恢复默认模板</el-button>
          </div>
          <el-input v-model="form.contentHtml" type="textarea" :rows="15" class="html-editor"
            placeholder="支持{{变量}}占位符：{{formNo}} {{title}} {{proposerName}} {{companyCode}} {{receiver}} {{attender}} {{ccList}} {{createdAt}} {{printDate}}" />
        </el-form-item>
      </el-form>
      <template #footer>
        <el-button @click="dialogVisible = false">取消</el-button>
        <el-button type="primary" @click="handleSave" :loading="saving">保存</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { ElMessage, ElMessageBox } from 'element-plus'
import { signFormApi } from '@/api/signForm'

const loading = ref(false)
const saving = ref(false)
const list = ref<any[]>([])
const signTypes = ref<any[]>([])
const filterTypeCode = ref('')
const dialogVisible = ref(false)
const editing = ref<any>(null)
const form = ref({ templateCode: '', templateName: '', isDefault: false, contentHtml: '' })
const typeName = ref('')

async function loadSignTypes() {
  try {
    const res = await signFormApi.getTemplates()
    signTypes.value = res.data || []
    if (signTypes.value.length > 0) {
      filterTypeCode.value = signTypes.value[0].templateCode
      await loadTemplates()
    }
  } catch (e: any) { console.error('加载签呈类型失败:', e) }
}

async function loadTemplates() {
  if (!filterTypeCode.value) { list.value = []; return }
  loading.value = true
  try {
    const res = await signFormApi.getPrintTemplates(filterTypeCode.value)
    list.value = res.data || []
  } catch { list.value = [] }
  finally { loading.value = false }
}

function showEditDialog(row: any) {
  editing.value = row
  const t = signTypes.value.find(t => t.templateCode === filterTypeCode.value)
  typeName.value = t?.templateName || ''
  if (row) {
    form.value = { templateCode: row.templateCode, templateName: row.templateName, isDefault: row.isDefault, contentHtml: row.contentHtml || '' }
  } else {
    form.value = { templateCode: '', templateName: '', isDefault: false, contentHtml: '' }
  }
  dialogVisible.value = true
}

/** 从显示模板导入布局作为打印模板的基础 */
async function importFromDisplay() {
  if (!filterTypeCode.value) return
  try {
    const res = await signFormApi.getTemplate(filterTypeCode.value)
    const html = res.data?.layoutHtml || ''
    if (!html) { ElMessage.warning('显示模板没有布局内容'); return }
    // 转换 Vue 模板语法 → 打印模板占位符
    let printHtml = html
      // 0. 保留 v-html 内容：<tag v-html="modelValue.xxx"> → <tag>{{xxx}}</tag>
      .replace(/<(\w+)[^>]*\sv-html="modelValue\.(\w+)"[^>]*>/g, '<$1>{{$2}}>')
      // 1. 去掉整段内容模板渲染区（完整的 <table class="border-table"> 到 </table>）
      .replace(/<!-- ======== 内容模板渲染区[\s\S]*?<\/table>/g, '')
      // 2. 去掉 slot 语法 #default="{ row, $index }"
      .replace(/#default="[^"]*"/g, '')
      // 3. 去掉所有 Vue 指令属性
      .replace(/ v-(if|else|else-if|for|show|html|model|bind)="[^"]*"/g, '')
      .replace(/ @\w+(\.\w+)?="[^"]*"/g, '')
      .replace(/ :(style|class|key|src|href)="[^"]*"/g, '')
      .replace(/ :\w+="[^"]*"/g, '')
      // 4. 去掉 <template> 标签（保留内容）
      .replace(/<\/?template[^>]*>/g, '')
      // 5. 去掉 Element Plus 组件标签
      .replace(/<\/?el-\w+(\.\w+)?[^>]*>/g, '')
      .replace(/<\/?RichTextEditor[^>]*>/g, '')
      // 6. 处理 modelValue 表达式
      //    先处理三元表达式 {{ modelValue.xxx === '是' ? ... : ... }} → {{xxx}}
      .replace(/\{\{\s*modelValue\.(\w+)\s*===?\s*['"].+?['"]\s*\?[^}]*:[^}]*\}\}/g, '{{$1}}')
      //    再处理默认值 {{ modelValue.xxx || 'default' }} → {{xxx}}
      .replace(/\{\{\s*modelValue\.(\w+)\s*\|\|.*?\}\}/g, '{{$1}}')
      //    再处理简单引用 {{ modelValue.xxx }} → {{xxx}}
      .replace(/\{\{\s*modelValue\.(\w+)\s*\}\}/g, '{{$1}}')
      //    最后处理行内引用 modelValue.xxx → {{xxx}}
      .replace(/modelValue\.(\w+)/g, '{{$1}}')
      // 7. 修复残余的双重大括号 {{ {{xxx}} }} → {{xxx}}
      .replace(/\{\{\s*\{\{(.*?)\}\}\s*\}\}/g, '{{$1}}')
      // 8. 处理 fieldLabels?.xxx || 'def' → 取默认值
      .replace(/\{\{\s*fieldLabels\?\.(\w+)\s*\|\|\s*'(.*?)'\s*\}\}/g, '$2')
      .replace(/\{\{\s*fieldLabels\?\.(\w+)\s*\}\}/g, '')
      // 9. 去掉多余的模板引用
      .replace(/seg\.value/g, '')
      .replace(/\{\{\s*tpl\.\w+\s*\}\}/g, '')
      .replace(/\{\{\s*\$index\s*\}\}/g, '')
      .replace(/\{\{\s*col\.\w+\s*\}\}/g, '')
      .replace(/\{\{\s*row\.\w+\s*\}\}/g, '')
      // 10. 清理 v-else 残留标签属性（防回归：先处理 v-else-if 再处理 v-else，避免误伤）
      .replace(/\sv-else-if="[^"]*"/g, '')
      .replace(/\sv-else/g, '')
      // 11. 清理多余空行
      .replace(/\n{4,}/g, '\n\n\n')
      .replace(/\s{10,}/g, ' ')
      .trim()
    form.value.contentHtml = printHtml
    // 自动生成唯一模板编码
    form.value.templateCode = filterTypeCode.value + '_print_' + Date.now()
    form.value.templateName = (typeName.value || filterTypeCode.value) + '打印模板'
    ElMessage.success('已从显示模板导入，可在此基础上修改')
  } catch { ElMessage.warning('加载显示模板失败') }
}

/** 恢复为与签呈DEMO对齐的标准打印模板（含内嵌CSS） */
function resetDefaultTemplate() {
  form.value.contentHtml = `<!-- ======== 打印模板样式 ======== -->
<style>
  @page { size: A4; margin: 15mm; }
  html, body { height: 100%; margin: 0; padding: 0; }
  body { width: 210mm; min-height: 100%; margin: 0 auto; font-family: "SimSun", "宋体", serif; font-size: 14px; display: flex; flex-direction: column; padding: 10px; box-sizing: border-box; }
  .page-body { flex: 1; display: flex; flex-direction: column; }
  table { border-collapse: collapse; width: 100%; margin: 6px 0; }
  .border-table td { border: 1px solid #333; padding: 9px 14px; vertical-align: top; }
  .no-border-table td { border: none; padding: 3px 0; vertical-align: middle; }
  .title-main + .no-border-table td { padding-left: 2em; }
  #main-content-table { flex: 1; height: 100%; }
  #content-row { height: 100%; }
  #content-cell { height: 100%; }
  .text-right { text-align: right; }
  .title-main { font-size: 40px; text-align: left; margin: 10px 0; padding-left: 28px; letter-spacing: 10px; }
  .wave-text { text-decoration: underline dashed black; text-decoration-thickness: 1px; text-underline-offset: 3px; }
  .proposer-wrap-outer { background: black; padding: 16px 18px; display: inline-block; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  .proposer-wrap-inner { background: #87CEEB; padding: 4px 12px; white-space: nowrap; color: black; -webkit-print-color-adjust: exact; print-color-adjust: exact; }
  .about-row { display: flex; align-items: center; justify-content: space-between; margin: 10px 0 5px 0; gap: 12px; font-size: 16px; font-family: "SimSun", "宋体", serif; }
  .about-row > div:first-child { padding-left: 2em; }
  .about-row + .border-table { margin-top: 0; }
  .customer-info-row { display: flex; align-items: center; gap: 8px; }
  .checkmark { font-weight: bold; }
  .signature-space { letter-spacing: 8px; }
  .rich-text-display { min-height: 40px; }
</style>

<!-- ======== 页面主体（flex 撑满） ======== -->
<div class="page-body">

<!-- ======== 顶部无框双栏：Add/Fax + PROPOSER ======== -->
<table class="no-border-table">
  <tr>
    <td width="65%">
      Add：{{addText}}<br />
      Fax：{{fax}}
    </td>
    <td width="35%" class="text-right">
      <span class="proposer-wrap-outer">
        <span class="proposer-wrap-inner">
          PROPOSER：{{companyCode}}
        </span>
      </span>
    </td>
  </tr>
</table>

<!-- ======== 主标题 ======== -->
<div class="title-main">签呈</div>

<!-- ======== TO / ATT / CC 三栏 ======== -->
<table class="no-border-table">
  <tr>
    <td width="33%">TO：<span class="wave-text">{{receiver}}</span></td>
    <td width="33%">ATT：<span class="wave-text">{{attender}}</span></td>
    <td width="33%">CC：<span class="wave-text">{{ccList}}</span></td>
  </tr>
  <tr>
    <td>Tel：<span class="wave-text">{{tel}}</span></td>
    <td>Date：<span class="wave-text">{{date}}</span></td>
    <td>Page：<span class="wave-text">{{page}}</span></td>
  </tr>
</table>

<!-- ======== About 行 ======== -->
<div class="about-row">
  <div>About：{{aboutText}}</div>
  <div class="customer-info-row">
    <span>客户信息：</span>
    <span class="readonly-value">{{customerInfo}}</span>
  </div>
</div>

<!-- ======== 主体内容带边框表格 ======== -->
<table class="border-table" id="main-content-table">
  <tr>
    <td width="15%" style="font-weight:bold;">&#xF006;</td>
    <td style="font-weight:bold;">内　容　描　述</td>
  </tr>
  <tr>
    <td>提案原因1</td>
    <td>{{reasonType}}</td>
  </tr>
  <tr id="content-row">
    <td>提案内容</td>
    <td id="content-cell">
      <div class="rich-text-display">{{reasonDesc}}</div>
    </td>
  </tr>

  <!-- 品牌是否延续 -->
  <tr>
    <td rowspan="2">签呈品牌<br />是否延续</td>
    <td>是（<span class="checkmark">{{brandContYn}}</span>）　上次进货时间：{{brandLastDate}}</td>
  </tr>
  <tr>
    <td>否（<span class="checkmark">{{brandContNn}}</span>）　　差异：{{brandDiff}}</td>
  </tr>

  <!-- 价格是否延续 -->
  <tr>
    <td rowspan="2">签呈价格<br />是否延续</td>
    <td>是（<span class="checkmark">{{priceContYn}}</span>）　上次进货时间：{{priceLastDate}}</td>
  </tr>
  <tr>
    <td>否（<span class="checkmark">{{priceContNn}}</span>）　　差异：{{priceDiff}}</td>
  </tr>

  <!-- 签字行 -->
  <tr>
    <td colspan="2">2026年　　月　　日提案人（签字）：</td>
  </tr>
  <tr>
    <td colspan="2">制单人（签字）：</td>
  </tr>
  <tr>
    <td colspan="2">复核人（签字）：</td>
  </tr>
</table>

<!-- ======== 审批栏 ======== -->
<table class="border-table" style="margin-top: 16px;">
  <tr>
    <td rowspan="2" width="15%">是否同意</td>
    <td style="padding-top:23px;padding-bottom:23px;">是（<span class="signature-space">&emsp;&emsp;</span>）签字：</td>
  </tr>
  <tr>
    <td style="padding-top:23px;padding-bottom:23px;">否（<span class="signature-space">&emsp;&emsp;</span>）签字：</td>
  </tr>
</table>

</div><!-- /.page-body -->`
  form.value.templateCode = filterTypeCode.value + '_print_' + Date.now()
  form.value.templateName = (typeName.value || filterTypeCode.value) + '打印模板'
  ElMessage.success('已恢复默认打印模板')
}

async function handleSave() {
  if (!form.value.templateName) { ElMessage.warning('请输入模板名称'); return }
  saving.value = true
  try {
    if (editing.value) {
      await signFormApi.updatePrintTemplate(editing.value.id, {
        templateName: form.value.templateName,
        isDefault: form.value.isDefault,
        contentHtml: form.value.contentHtml,
        isEnabled: true
      })
      ElMessage.success('已更新')
    } else {
      if (!form.value.templateCode) { ElMessage.warning('请输入模板编码'); return }
      await signFormApi.createPrintTemplate({ ...form.value, signFormTypeCode: filterTypeCode.value })
      ElMessage.success('已创建')
    }
    dialogVisible.value = false
    loadTemplates()
  } catch { /* */ }
  finally { saving.value = false }
}

async function handleDelete(row: any) {
  try {
    await ElMessageBox.confirm(`确定删除"${row.templateName}"？`, '确认')
    await signFormApi.deletePrintTemplate(row.id)
    ElMessage.success('已删除')
    loadTemplates()
  } catch { /* */ }
}

onMounted(() => loadSignTypes())
</script>
<style scoped>
.header-row { display:flex; justify-content:space-between; align-items:center; }
.html-editor textarea { font-family:'Consolas',monospace; font-size:13px; }
</style>
