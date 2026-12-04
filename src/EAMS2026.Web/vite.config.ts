import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { resolve } from 'path'

export default defineConfig({
  plugins: [vue()],
  resolve: {
    alias: {
      '@': resolve(__dirname, 'src'),
      // 使用完整版 Vue（含运行时编译器），支持动态编译模板
      'vue': 'vue/dist/vue.esm-bundler.js'
    }
  },
  build: {
    // 阈值取 4500：monaco 分包约 4.3MB（gzip 1.1MB）是编辑器本体固定体积，
    // 高于该值才告警，既消除日常构建的大包噪音，又保留对异常膨胀的提示
    chunkSizeWarningLimit: 4500,
    rollupOptions: {
      output: {
        // 手动分包：把大体积/独立演进的依赖拆为独立 chunk，避免单一巨型 bundle 与首屏阻塞；
        // 各库独立成包后，单独升级时其余 chunk 哈希不变，浏览器缓存可复用
        manualChunks(id: string) {
          if (!id.includes('node_modules')) return
          // 注意顺序：先匹配更具体的包名，避免 'vue-router' 被 'vue' 前缀误命中
          if (id.includes('monaco-editor')) return 'monaco'
          if (id.includes('@visactor')) return 'vtable'
          if (id.includes('echarts') || id.includes('zrender')) return 'echarts'
          if (id.includes('xlsx')) return 'xlsx'
          if (id.includes('element-plus')) return 'element-plus'
          if (id.includes('@microsoft/signalr')) return 'signalr'
          if (id.includes('axios')) return 'axios'
          if (id.includes('dayjs')) return 'dayjs'
          if (id.includes('vue-router') || id.includes('pinia')) return 'vue-vendor'
          if (id.includes('vue')) return 'vue-vendor'
          return 'vendor'
        }
      }
    }
  },
  server: {
    host: '0.0.0.0',  // 监听所有网络接口，允许局域网内其他设备访问
    port: 5173,
    proxy: {
      '/api': {
        target: 'http://localhost:5106',
        changeOrigin: true
      },
      '/hubs': {
        target: 'http://localhost:5106',
        changeOrigin: true,
        ws: true
      },
      // 政采订单静态站：入口 /gpo 与内部资源兼容前缀 /sdzc 均由后端 API
      // GovtPortalController 提供（JWT 鉴权），开发环境代理到后端，与生产 Nginx 反代行为一致
      '/gpo': {
        target: 'http://localhost:5106',
        changeOrigin: true
      },
      '/sdzc': {
        target: 'http://localhost:5106',
        changeOrigin: true
      },
      // PDF 工具箱（XCPDF）静态文件：由后端 UseStaticFiles 提供 wwwroot/tools/pdf-tool，
      // 开发环境代理到后端，与生产 Nginx 反代 /tools 的行为一致
      '/tools': {
        target: 'http://localhost:5106',
        changeOrigin: true
      }
    }
  }
})