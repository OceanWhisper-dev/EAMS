# 签呈可视化模板设计器 — 方案分析

> 属于：01-developer | 类型：proposal | 文档版本：v0.1 | 日期：2026-07-29

---

## 1. 背景

当前签呈模板设计器（`TemplateDesigner.vue`）使用 **FcDesigner**（`@form-create/designer`）进行字段设计，但**布局模板**仍需手动编写 Vue HTML 代码（通过 Monaco Editor），缺乏可视化拖放编辑能力。目标是对齐 C# WinForms 的可视化设计体验。

## 2. 当前架构

```
FcDesigner (可视化) → fields_config JSON → 存入 oa_sign_form_template.fields_config
                                                              ↓
Monaco Editor (手写 HTML) → layout_html → 存入 oa_sign_form_template.layout_html
                                                              ↓
DynamicFormRenderer → 加载 layout_html → 编译 Vue 组件 → 渲染表单
```

**问题**：布局和字段设计是分离的，布局需要手写 HTML。

## 3. 可选方案

### 方案 A：强化 FcDesigner（推荐）

**核心思路**：用 FcDesigner 生成的 JSON schema 直接驱动渲染，不再需要手写 `layout_html`。

```
FcDesigner (可视化) → vollstndiger JSON schema → 存入 fields_config
                                        ↓
AutoLayoutRenderer → 解析 JSON schema → 自动渲染表单
```

#### 3.1 FcDesigner 能力评估

| 能力 | 状态 | 说明 |
|------|------|------|
| 拖放组件到画布 | ✅ 已有 | 左侧组件拖到中间画布 |
| 编辑组件属性 | ✅ 已有 | 右侧属性面板 |
| 生成 JSON schema | ✅ 已有 | 可导出完整表单配置 |
| 渲染表单 | ✅ 已有 | `@form-create` 运行时支持 |
| 自定义组件 | ✅ 已有 | ErpProductRef、RichTextEditor 已注册 |
| 行/列布局 | ⚠️ 需开发 | 需自定义行容器组件 |
| 表格布局 | ⚠️ 需开发 | 签呈当前使用 HTML `<table>` 布局 |

#### 3.2 需开发的部分

| 工作 | 复杂度 | 说明 |
|------|--------|------|
| 自定义组件注册 | 低 | ERP参照、富文本注册到FcDesigner |
| AutoLayoutRenderer | 中 | 替代 DynamicFormRenderer，用 JSON 驱动渲染 |
| 行/分组容器组件 | 中 | 支持 Row 布局、分组标题 |
| 保存/加载流程调整 | 中 | JSON ↔ fields_config 双向同步 |
| 默认模板转换为 JSON | 低 | 将 defaultLayout.ts 转为 JSON 配置 |
| 数据迁移脚本 | 中 | 已有签呈的 layout_html 兼容处理 |

#### 3.3 改造后架构

```mermaid
graph TD
    A[FcDesigner 可视化设计] --> B[完整 JSON schema]
    B --> C[存入 fields_config]
    B --> D[AutoLayoutRenderer]
    D --> E[自动渲染表单]
    
    F[ERP参照组件] -->|注册| A
    G[富文本编辑器] -->|注册| A
    H[行容器组件] -->|注册| A
```

#### 3.4 风险

1. **FcDesigner 不支持绝对定位** — 组件按表单布局自动排列，不能像 WinForms 自由拖放
2. **签呈表格布局** — 当前 layout_html 使用 HTML `<table>`，需转为行/列 JSON 描述
3. **已有数据兼容** — 现有签呈的 layout_html 需要迁移

---

### 方案 B：集成 GrapesJS（备选）

GrapesJS 是一个 WYSIWYG HTML 构建器，支持拖放组件到页面任意位置。

| 项 | 说明 |
|----|------|
| 优点 | 真正的可视化 HTML 编辑，自由拖放 |
| 缺点 | 与 Vue 模板语法不兼容，需要大量适配工作 |
| 结论 | 不适合当前技术栈 |

---

### 方案 C：JSON 驱动 + 可视化辅助（较复杂）

将布局 HTML 改为 JSON 描述，开发自定义渲染器。

| 项 | 说明 |
|----|------|
| 优点 | 字段+布局统一为 JSON，可做可视化编辑器 |
| 缺点 | 开发量大，需自定义渲染引擎 |
| 结论 | 与方案 A 本质相同，但方案 A 有 FcDesigner 基础 |

---

## 4. 推荐方案

**方案 A**：基于现有 FcDesigner 增强，主要工作：

1. 在 FcDesigner 中注册签呈专用组件（ERP参照、富文本）
2. 开发 AutoLayoutRenderer 替代 DynamicFormRenderer
3. 将签呈默认布局（`defaultLayout.ts`）转为 FcDesigner JSON 配置
4. 移除"布局模板"和"样式"两个手写编码标签页
5. 提供数据迁移脚本兼容已有签呈

预计工作量：**7-10 天**
