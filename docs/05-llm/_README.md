# LLM 文档说明

> 目标读者：AI 编码助手（Cursor、Copilot、AtomCode 等）
> 最后更新：2026-07-02

---

## 这个文件夹是写给 AI 读的

这不是给人类阅读的文档。这份文档的目的是让 AI 编码助手在**一次上下文中**获得项目的完整技术全貌，避免因为上下文不足而生成不匹配的代码。

## 人类阅读建议

如果你是**人类开发者**，请前往 [`01-developer/`](../01-developer/) 目录。

## 文档清单

| 序号 | 文件名 | 类型 | 说明 |
|------|--------|------|------|
| 01 | `01-project-map.md` | 🟢 evergreen | 项目目录结构 + 每个文件夹的作用 + 关键文件清单 |
| 02 | `02-entity-schema.md` | 🔵 version-locked | 完整数据库表结构（字段名/类型/长度/约束/默认值/外键） |
| 03 | `03-api-contract.md` | 🔵 version-locked | 每个 API 端点的请求/响应完整格式 |
| 04 | `04-dependency-graph.md` | 🟢 evergreen | NuGet + npm + 内部依赖关系（文本化 DAG） |
| 05 | `05-decision-log.md` | 🟢 evergreen | 所有技术决策 + 理由 + 被否的替代方案 |
| 06 | `06-code-patterns.md` | 🟢 evergreen | 项目中反复出现的编码模式（BaseController.ExecuteAsync、VouchModifyResult 等） |
| 07 | `07-config-schema.md` | 🔵 version-locked | appsettings.json 完整结构 + 每个字段的用途 |

## 阅读建议（给 AI）

当被问到需要理解项目来生成代码时，依次加载：
1. `01-project-map.md` — 了解项目范围和文件组织
2. `02-entity-schema.md` — 了解数据模型
3. `03-api-contract.md` — 了解 API 约定
4. `04-dependency-graph.md` — 了解依赖关系
5. `05-decision-log.md` — 了解为什么这样做而非那样做
6. `06-code-patterns.md` — 了解代码风格和模式
7. `07-config-schema.md` — 了解配置结构

> 🟢 evergreen = 持续维护
> 🔵 version-locked = 随项目版本更新
