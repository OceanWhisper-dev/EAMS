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
    rollupOptions: {
      output: {
        // 手动分包：把大体积依赖拆为独立 chunk，避免单一巨型 bundle 与首屏阻塞
        manualChunks(id: string) {
          if (!id.includes('node_modules')) return
          // 注意顺序：先匹配更具体的包名，避免 'vue-router' 被 'vue' 前缀误命中
          if (id.includes('monaco-editor')) return 'monaco'
          if (id.includes('@visactor')) return 'vtable'
          if (id.includes('echarts')) return 'echarts'
          if (id.includes('xlsx')) return 'xlsx'
          if (id.includes('element-plus')) return 'element-plus'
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
      }
    }
  }
})