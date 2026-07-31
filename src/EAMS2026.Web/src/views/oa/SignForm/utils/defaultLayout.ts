/**
 * 签呈默认布局模板 —— 对齐签呈 DEMO HTML 样式
 * 技术小白通过 FcDesigner 改字段配置
 * 开发者通过模板设计器的 Monaco Editor 改此 HTML
 *
 * 可用变量（通过 props 传入）：
 *   modelValue  — 表单数据（响应式对象）
 *   readonly    — 是否只读模式
 *   fieldLabels    — 字段标签映射 { fieldName: title }，来自 fields_config
 *   contactOptions — 联系人选项 { receiver: [], attender: [], ccList: [] }
 *
 * 可用组件（全局注册或通过 components 传入）：
 *   Element Plus 组件 — el-input / el-radio-group / el-date-picker / el-button
 *   RichTextEditor   — 富文本编辑器（需注册为全局组件）
 *
 * CSS 通过 layout_css 字段从 DB 加载，或内嵌在此模板中
 */

export const DEFAULT_LAYOUT_HTML = `
<!-- ======== 顶部无框双栏：Add/Fax + PROPOSER ======== -->
<table class="no-border-table">
  <tr>
    <td width="65%">
      Add：{{ modelValue.addText || '济南市历城区' }}<br />
      Fax：{{ modelValue.fax || '0531-88639863' }}
    </td>
    <td width="35%" class="text-right">
      <span class="proposer-wrap-outer">
        <span class="proposer-wrap-inner">
          PROPOSER：{{ modelValue.companyCode || '公司W2026010101' }}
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
    <td width="33%">{{ fieldLabels?.receiver || 'TO' }}：
      <template v-if="readonly"><span class="wave-text">{{ modelValue.receiver || '' }}</span></template>
      <el-select v-else v-model="modelValue.receiver" filterable clearable size="small" style="width:140px" placeholder="选择">
        <el-option v-for="opt in (contactOptions?.receiver || [])" :key="opt.value" :label="opt.label" :value="opt.value" />
      </el-select>
    </td>
    <td width="33%">{{ fieldLabels?.attender || 'ATT' }}：
      <template v-if="readonly"><span class="wave-text">{{ modelValue.attender || '' }}</span></template>
      <el-select v-else v-model="modelValue.attender" filterable clearable size="small" style="width:140px" placeholder="选择">
        <el-option v-for="opt in (contactOptions?.attender || [])" :key="opt.value" :label="opt.label" :value="opt.value" />
      </el-select>
    </td>
    <td width="33%">{{ fieldLabels?.ccList || 'CC' }}：
      <template v-if="readonly"><span class="wave-text">{{ modelValue.ccList || '' }}</span></template>
      <el-select v-else v-model="modelValue.ccList" filterable clearable size="small" style="width:140px" placeholder="选择">
        <el-option v-for="opt in (contactOptions?.ccList || [])" :key="opt.value" :label="opt.label" :value="opt.value" />
      </el-select>
    </td>
  </tr>
  <tr>
    <td>{{ fieldLabels?.tel || 'Tel' }}：<span class="wave-text">{{ modelValue.tel || '0531-88639870' }}</span></td>
    <td>{{ fieldLabels?.date || 'Date' }}：
      <template v-if="readonly"><span class="wave-text">{{ modelValue.date || '' }}</span></template>
      <el-date-picker v-else v-model="modelValue.date" type="date" value-format="YYYY-MM-DD" size="small" style="width:140px" />
    </td>
    <td>{{ fieldLabels?.page || 'Page' }}：<span class="wave-text">{{ modelValue.page || '' }}</span></td>
  </tr>
</table>

<!-- ======== About 行 ======== -->
<div class="about-row">
  <div>About：
    <template v-if="readonly">{{ modelValue.aboutText || '关于 ____(____) 政策申请' }}</template>
    <el-input v-else v-model="modelValue.aboutText" size="small" placeholder="关于 {客户简称(所属地区)} 政策申请" style="width:400px" />
  </div>
  <div class="customer-info-row">
    <span>{{ fieldLabels?.customerInfo || '客户信息' }}：</span>
    <template v-if="readonly">
      <span class="readonly-value">{{ modelValue.customerInfo }}</span>
    </template>
    <template v-else>
      <el-input v-model="modelValue.customerInfo" placeholder="请填写客户信息" class="customer-input" size="small"
        @keyup.enter="onCustomerEnter?.(modelValue.customerInfo)" />
      <el-button class="ref-btn" size="small" @click="onCustomerRef?.()">参照</el-button>
    </template>
  </div>
</div>

<!-- ======== 主体内容带边框表格 ======== -->
<table class="border-table">
  <tr>
    <td width="15%" style="font-weight:bold;">&#xF006;</td>
    <td style="font-weight:bold;">{{ fieldLabels?._contentHeader || '内　容　描　述' }}</td>
  </tr>
  <tr>
    <td>{{ fieldLabels?.reasonType || '提案原因1' }}</td>
    <td>
      <div style="display:flex;align-items:center;gap:8px;flex-wrap:wrap;">
        <template v-if="readonly">{{ modelValue.reasonType }}</template>
        <el-input v-else v-model="modelValue.reasonType" size="small" placeholder="输入提案原因" style="flex:1;min-width:120px;" />
      </div>
    </td>
  </tr>
  <tr>
    <td>{{ fieldLabels?.reasonDesc || '提案内容' }}</td>
    <td>
      <template v-if="readonly">
        <div class="rich-text-display" v-html="modelValue.reasonDesc"></div>
      </template>
      <RichTextEditor v-else v-model="modelValue.reasonDesc" placeholder="输入提案内容" />
    </td>
  </tr>

  <!-- 品牌是否延续 -->
  <tr>
    <td rowspan="2" v-html="fieldLabels?.brandContinued || '签呈品牌<br />是否延续'"></td>
    <td>
      <template v-if="readonly">
        {{ modelValue.brandContinued === '是' ? '是（&#10003;）' : '否（ ）' }}
        <span v-if="modelValue.brandContinued === '是'">　上次进货时间：{{ modelValue.brandLastDate }}</span>
      </template>
      <template v-else>
        <el-radio-group v-model="modelValue.brandContinued" size="small">
          <el-radio value="是">是（{{ modelValue.brandContinued === '是' ? '✓' : ' ' }}）</el-radio>
          <el-radio value="否">否（{{ modelValue.brandContinued === '否' ? '✓' : ' ' }}）</el-radio>
        </el-radio-group>
        <span v-if="modelValue.brandContinued === '是'" style="margin-left:8px;">
          上次进货时间：
          <el-input v-model="modelValue.brandLastDate" size="small" placeholder="输入日期" style="width:140px" />
        </span>
      </template>
    </td>
  </tr>
  <tr>
    <td v-if="readonly">
      <template v-if="modelValue.brandContinued === '否'">差异：{{ modelValue.brandDiff }}</template>
      <template v-else>差异：</template>
    </td>
    <td v-else>
      <template v-if="modelValue.brandContinued === '否'">
        差异：<el-input v-model="modelValue.brandDiff" size="small" style="width:300px" placeholder="输入差异说明" />
      </template>
      <template v-else>
        差异：<span style="color:#999;">（无需填写）</span>
      </template>
    </td>
  </tr>

  <!-- 价格是否延续 -->
  <tr>
    <td rowspan="2" v-html="fieldLabels?.priceContinued || '签呈价格<br />是否延续'"></td>
    <td>
      <template v-if="readonly">
        {{ modelValue.priceContinued === '是' ? '是（ ）' : '否（&#10003;）' }}
        <span v-if="modelValue.priceContinued === '是'">　上次进货时间：{{ modelValue.priceLastDate }}</span>
      </template>
      <template v-else>
        <el-radio-group v-model="modelValue.priceContinued" size="small">
          <el-radio value="是">是（{{ modelValue.priceContinued === '是' ? '✓' : ' ' }}）</el-radio>
          <el-radio value="否">否（{{ modelValue.priceContinued === '否' ? '✓' : ' ' }}）</el-radio>
        </el-radio-group>
        <span v-if="modelValue.priceContinued === '是'" style="margin-left:8px;">
          上次进货时间：
          <el-input v-model="modelValue.priceLastDate" size="small" placeholder="输入日期" style="width:140px" />
        </span>
      </template>
    </td>
  </tr>
  <tr>
    <td v-if="readonly">
      <template v-if="modelValue.priceContinued === '否'">差异：{{ modelValue.priceDiff }}</template>
      <template v-else>差异：</template>
    </td>
    <td v-else>
      <template v-if="modelValue.priceContinued === '否'">
        差异：<el-input v-model="modelValue.priceDiff" size="small" style="width:300px" placeholder="输入差异说明" />
      </template>
      <template v-else>
        差异：<span style="color:#999;">（无需填写）</span>
      </template>
    </td>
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
    <td rowspan="2" width="15%">{{ fieldLabels?._approval || '是否同意' }}</td>
    <td>
      是（<span class="signature-space">{{ modelValue.agreeSign || '&emsp;&emsp;' }}</span>）签字：{{ modelValue.agreeSign || '' }}
    </td>
  </tr>
  <tr>
    <td>
      否（<span class="signature-space">{{ modelValue.rejectSign || '&emsp;&emsp;' }}</span>）签字：{{ modelValue.rejectSign || '' }}
    </td>
  </tr>
</table>
`

/**
 * 默认 CSS 样式（与签呈 DEMO 样式一致）
 */
export const DEFAULT_LAYOUT_CSS = `
.sign-form-renderer {
  font-family: "SimSun", "宋体", serif;
  font-size: 14px;
  line-height: 1.6;
  padding: 10px;
  box-sizing: border-box;
  max-width: 210mm;
  margin: 0 auto;
}
table {
  border-collapse: collapse;
  width: 100%;
  margin: 6px 0;
}
.border-table td {
  border: 1px solid #333;
  padding: 9px 14px;
  vertical-align: top;
}
.no-border-table td {
  border: none;
  padding: 3px 0;
  vertical-align: middle;
}
.title-main + .no-border-table td {
  padding-left: 2em;
}
.text-right { text-align: right; }
.title-main {
  font-size: 40px;
  text-align: left;
  margin: 10px 0;
  padding-left: 28px;
  letter-spacing: 10px;
}
.wave-text {
  text-decoration: underline dashed black;
  text-decoration-thickness: 1px;
  text-underline-offset: 3px;
}
.proposer-wrap-outer {
  background: black;
  padding: 16px 18px;
  display: inline-block;
}
.proposer-wrap-inner {
  background: #87CEEB;
  padding: 4px 12px;
  white-space: nowrap;
  color: black;
}
.about-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin: 10px 0 5px 0;
  gap: 12px;
  font-size: 16px;
  font-family: "SimSun", "宋体", serif;
}
.about-row + .border-table {
  margin-top: 0;
}
.about-row > div:first-child {
  padding-left: 2em;
}
.customer-info-row {
  display: flex;
  align-items: center;
  gap: 8px;
}
.customer-info-row .el-input.customer-input {
  width: 160px;
}
.ref-btn {
  border: 1px solid #333;
  background: #f5f5f5;
  font-family: "SimSun", "宋体";
  font-size: 14px;
  cursor: pointer;
}
.readonly-value {
  padding: 2px 6px;
  border-bottom: 1px solid #999;
  min-width: 80px;
  display: inline-block;
}
.signature-space { letter-spacing: 8px; }
.rich-text-display { min-height: 40px; }
`
