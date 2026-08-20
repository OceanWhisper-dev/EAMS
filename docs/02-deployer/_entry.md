# 部署者文档入口

> 目标读者：负责上线、升级、配置服务器的人 | 最后更新：2026-07-02

---

## 如果你是第一次部署

按这个顺序操作：

```
① 01-environment.md          ↓  确认环境满足要求
② 03-configuration.md        ↓  配置 appsettings.json
③ 05-database-init.md        ↓  初始化数据库
④ 02-build-and-publish.md    ↓  构建并发布
⑤ 04-nginx-setup.md          ↓  配置反向代理
⑥ _checklist.md              ↓  部署后逐项检查
```

## 文档清单

| 序号 | 文件名 | 类型 | 说明 |
|------|--------|------|------|
| 01 | `01-environment.md` | 🟢 evergreen | 软硬件/网络/端口要求 |
| 02 | `02-build-and-publish.md` | 🔵 version-locked | 构建命令 + 发布目录结构 |
| 03 | `03-configuration.md` | 🟢 evergreen | appsettings.json 逐字段说明 |
| 04 | `04-nginx-setup.md` | 🟢 evergreen | Nginx 反向代理配置示例 |
| 05 | `05-database-init.md` | 🟢 evergreen | 建库 + 建表 + 种子数据 |
| 06 | `06-upgrade.md` | 🔵 version-locked | 从上一版本升级的步骤 |
| 07 | `07-signform-deploy.md` | 🟢 evergreen | 签呈模块发布部署方案 |
| 08 | `08-schema-diff-tools.md` | 🟢 evergreen | 增量更新工具调研与选型 |
| 09 | `09-tax-deploy.md` | 🟢 evergreen | 税票模块发布部署方案 |
| - | `_checklist.md` | 🟢 evergreen | 部署前后检查清单 |

> 🟢 evergreen = 持续维护，不锁版本
> 🔵 version-locked = 随项目版本更新，旧版归档

## 跨目录参考

| 如果你想... | 去看 |
|-------------|------|
| 运维日常维护 | `03-operator/_entry.md` |
| 查看版本变更历史 | `../VERSIONS.md` |
