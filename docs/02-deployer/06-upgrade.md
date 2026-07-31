# 版本升级步骤

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.5.2026.0730

---

## v0.4.2026.0624 → v0.5.2026.0730

### 变更概要

本次升级**无需数据库迁移**，仅涉及前端依赖变更和代码调整。

### 升级步骤

1. **更新代码**
   ```bash
   git pull origin main
   git checkout v0.5.2026.0730
   ```

2. **重新安装前端依赖**
   ```bash
   cd src/EAMS2026.Web
   rm -rf node_modules
   npm cache clean --force
   npm install
   ```

3. **重新构建**
   ```bash
   # 前端
   npm run build
   
   # 后端
   dotnet publish -c Release -o ../../publish/api
   ```

4. **部署**
   - 停止旧服务
   - 更新 API 文件和前端静态文件
   - 启动新服务
   - 验证 Swagger 和核心功能

### 回滚步骤

1. 恢复旧版 API 文件
2. 恢复旧版前端文件
3. 重启服务
