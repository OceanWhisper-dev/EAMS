import { createApp } from 'vue'
import { createPinia } from 'pinia'
import ElementPlus from 'element-plus'
import 'element-plus/dist/index.css'
import zhCn from 'element-plus/es/locale/lang/zh-cn'
import App from './App.vue'
import router from './router'
import { permission } from './directives/permission'
import './styles/global.css'

// ===== 签呈运行时渲染所需全局组件 =====
import RichTextEditor from '@/views/oa/SignForm/components/RichTextEditor.vue'

/**
 * EAMS2026 企业管理系统 - 前端入口
 *
 * 初始化顺序：
 * 1. 创建 Vue 应用实例
 * 2. 注册 Pinia（状态管理）
 * 3. 配置 Vue Router（路由管理）
 * 4. 注册 Element Plus UI 组件库（中文语言包）
 * 5. 注册自定义权限指令 v-permission
 * 6. 注册签呈运行时编译所需的全局组件（RichTextEditor）
 * 7. 挂载到 #app 元素
 */
const app = createApp(App)

app.use(createPinia())
app.use(router)
app.use(ElementPlus, { locale: zhCn })
app.directive('permission', permission)

// 注册 RichTextEditor 为全局组件（供运行时编译的布局模板使用）
app.component('RichTextEditor', RichTextEditor)

app.mount('#app')