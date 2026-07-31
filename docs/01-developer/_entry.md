# 开发者文档入口

> 目标读者：后端 / 前端开发者 | 最后更新：2026-07-02

---

## 如果你是第一次来

按这个顺序阅读：

```
① 01-architecture.md     ↓  理解系统架构（15 分钟）
② 02-tech-stack.md       ↓  了解技术栈（10 分钟）
③ 06-di-registry.md      ↓  看依赖注入注册关系（10 分钟）
④ 03-entity-schema.md    ↓  熟悉数据库表结构（20 分钟）
⑤ 04-api-routes.md       ↓  查 API 端点（20 分钟）
⑥ 05-frontend-map.md     ↓  理解前后端映射（10 分钟）
⑦ 07-security-model.md   ↓  了解安全设计（10 分钟）
⑧ 08-coding-standards.md ↓  遵守编码规范（10 分钟）
⑨ 09-test-guide.md       ↓  了解测试策略（10 分钟）
⑩ 10-performance.md      ↓  性能优化指南（10 分钟）
```

## 文档清单

| 序号 | 文件名 | 类型 | 说明 |
|------|--------|------|------|
| 01 | `01-architecture.md` | 🟢 evergreen | 四层架构、DDD、依赖方向、中间件管道 |
| 02 | `02-tech-stack.md` | 🟢 evergreen | 后端/前端技术栈 + 版本 + 选型理由 |
| 03 | `03-entity-schema.md` | 🔵 version-locked | 所有数据库表字段定义 |
| 04 | `04-api-routes.md` | 🔵 version-locked | 完整 API 端点清单 |
| 05 | `05-frontend-map.md` | 🟢 evergreen | 路由→页面→API 文件→Store 映射 |
| 06 | `06-di-registry.md` | 🟢 evergreen | Service/Repository 注册表 |
| 07 | `07-security-model.md` | 🟢 evergreen | JWT + RBAC + 数据权限设计 |
| 08 | `08-coding-standards.md` | 🟢 evergreen | C#/TS/Vue/SQL 编码规范 |
| 09 | `09-test-guide.md` | 🟢 evergreen | 测试策略 + API 测试说明 |
| 10 | `10-performance.md` | 🟢 evergreen | 性能优化 + VTable + N+1 防护 |

> 🟢 evergreen = 持续维护，不锁版本
> 🔵 version-locked = 随项目版本更新，旧版归档

## 跨目录参考

| 如果你想... | 去看 |
|-------------|------|
| 部署到服务器 | `02-deployer/` |
| 备份数据库 | `03-operator/01-backup-restore.md` |
| 给 AI 提供代码上下文 | `05-llm/` |
| 查看项目整体版本历史 | `../VERSIONS.md` |
