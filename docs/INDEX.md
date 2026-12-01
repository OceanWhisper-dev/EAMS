# EAMS2026 文档地图

> 最后更新：2026-10-17 | 项目版本：v0.9.26325.002 | 代码分析基准：2026-10-16

---

## 你是谁？

| 如果你是... | 请打开这个文件夹 |
|-------------|----------------|
| 🖥️ **开发者**（后端/前端，需要看代码怎么组织、API 怎么调） | [`01-developer/`](01-developer/) |
| 🚀 **部署者**（负责上线升级、配置服务器） | [`02-deployer/`](02-deployer/) |
| 🔧 **运维管理者**（日常维护、备份、故障处理） | [`03-operator/`](03-operator/) |
| 🧑‍💼 **系统使用者**（日常操作系统的最终用户） | [`04-user/`](04-user/) |
| 🤖 **AI 编码助手**（需要项目完整上下文） | [`05-llm/`](05-llm/) |

## 想快速找到什么？

| 我想... | 去这里 |
|---------|-------|
| 搭建本地开发环境 | [`01-developer/_entry.md`](01-developer/_entry.md) |
| 查某个 API 的路由和参数 | [`01-developer/04-api-routes.md`](01-developer/04-api-routes.md) |
| 看发货签回/送货报表的设计 | [`01-developer/14-signback-send-delivery-report-design.md`](01-developer/14-signback-send-delivery-report-design.md) |
| 看 U8 EAI 数据交换（EAIExchange Web 化）的设计 | [`01-developer/15-eai-exchange-design.md`](01-developer/15-eai-exchange-design.md) |
| 看统一通知/告警框架（来电弹屏/打印后修改告警）的设计 | [`01-developer/16-notify-framework-design.md`](01-developer/16-notify-framework-design.md) |
| 通知/告警框架独立文档集（设计/配置/部署/操作/维护） | [`notify/README.md`](notify/README.md) |
| 看数据库表结构 | [`01-developer/03-entity-schema.md`](01-developer/03-entity-schema.md) |
| 部署到新服务器 | [`02-deployer/_entry.md`](02-deployer/_entry.md) |
| 备份数据库 | [`03-operator/01-backup-restore.md`](03-operator/01-backup-restore.md) |
| 新增一个用户 | [`04-user/02-system-admin.md`](04-user/02-system-admin.md) |
| 给 AI 提供完整项目上下文 | [`05-llm/_README.md`](05-llm/_README.md) |

## 目录结构速览

```
docs/
├── 📄 INDEX.md                 ← 你现在在这里
├── 📄 VERSIONS.md              ← 版本对照表
├── 📁 01-developer/            ← 给开发者
├── 📁 02-deployer/             ← 给部署者
├── 📁 03-operator/             ← 给运维管理者
├── 📁 04-user/                 ← 给最终使用者
├── 📁 05-llm/                  ← 给 AI 编码助手
├── 📁 _archive/                ← 旧版本归档
│   ├── v0.1/  v0.2/  v0.3/  v0.4.2026.0624/
│   └── non-project/            ← 非项目文档
└── 📄 项目启动命令.md           ← 测试用，不动
```

## 文档维护

文档管理规范见 [`.atomcode/skills/doc-management/`](../.atomcode/skills/doc-management/)。

核心规则：
- **version-locked 文档**（实体、API、部署、升级、LLM 契约）随项目版本更新，旧版归档
- **evergreen 文档**（架构、规范、操作手册、FAQ）持续维护，只记最后更新日期
- **版本号** = `{项目版本}_{当日MMdd-hhmm}`（小修可选后缀）
- **变更标记**：`🆕 版本号` = 新增，`✏️ 版本号` = 修改
