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
      }
    }
  }
})