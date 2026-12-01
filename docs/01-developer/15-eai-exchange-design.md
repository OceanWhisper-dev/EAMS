# U8 EAI 数据交换模块设计文档（EAIExchange Web 化）

> 来源：`Project_to_be_Imported/EAIExchange_0.3`（.NET Framework 4.8 WinForms 工具，含 erpEAI/exchangeModel/DALDBSESSION 三个工程）
> 版本：v0.9.26325.002 | 状态：基础功能联调通过（查询测试/值替换/日志回放闭环；导入测试待月底）；生产库执行迁移脚本后即可上线
> 最后更新：2026-10-17

## 联调修复记录（2026-10-17）

| # | 问题 | 修复 |
|---|------|------|
| 1 | U8 EAI 返回 `dsc="无法解析XML"`——请求声明 utf-16 与实际 UTF-8 字节不一致（XmlWriter 建在 StringWriter 上声明恒取 TextWriter） | `Serialize` 改建在 MemoryStream + `UTF8Encoding(false)`（无 BOM），声明与字节一致 |
| 2 | 响应 GB2312 乱码；且 .NET 8 下 GB2312 未注册会抛异常 | 静态构造注册 `CodePagesEncodingProvider`；优先按响应 Content-Type charset 解码，无头时 UTF-8 严格解码 → GB2312 兜底 |
| 3 | 替换规则空源值 `String.Replace("")` 抛 ArgumentException | 空源值按整值替换处理（防崩）；随后语义收紧为必填校验（见 #4） |
| 4 | 用户要求源值/目标值必填 | 前端表头红星 + 保存校验；服务层同规则兜底；整值替换规范写法：源值=`*` |
| 5 | 「带入导入测试」文本框为空——导入面板 lazy 懒挂载时 props.xml 已就绪但 watch 未触发 | `importXml` 用 props 初始化；父组件每次带入递增 `xmlSeq` 强制刷新（同值重复带入也覆盖） |
| 6 | 页面滚动时账套/单据选择条吸附体验不佳（遮挡/透字） | 改为 Teleport+fixed 窗口右上角只读悬浮文字（滚出视口显示、滚回顶部隐藏，IntersectionObserver 驱动） |

## 1. 功能定位

通过 U8 官方 EAI 接口（HTTP POST XML 至 `http://{u8srv}/u8eai/import.asp`）对 U8 单据族执行 **Query / Add / Delete / Edit** 四类操作。核心能力：

- **元数据驱动**：单据目录（EAI_Operation）、节点-字段映射（EAI_RsXml）、XML 模板（EAI_Template）、外部账套（EAI_SenderAccount）全部来自 `UFMeta_{账套}` 元数据库，无需为每张单据写代码
- **可视化配置**：按 账套+单据 配置查询条件（字段比较器或整段 SQL 脚本）与值替换规则（文本/正则/整值 `*`/取自其他节点）
- **查询→导入调试闭环**：查询测试（XML 往返预览）→ 结果一键转导入请求（交换 sender/receiver）→ 执行并全文留痕日志（可从日志回放重导）

## 2. 组件迁移映射（源码事实 → EAMS2026）

| 旧（EAIExchange_0.3） | 新（EAMS2026） | 说明 |
|----|----|------|
| `Form1` 6 Tab | `views/erp/eai/EaiExchange.vue` 单页 5 区 | UI 重构，逻辑等价 |
| `erpEAI/eaiHelper` | `Infrastructure/Services/Erp/EaiClient.cs` | XML 构造照搬（XmlDocument .NET 8 可用）；HTTP 换注入的 `HttpClient` |
| `exchange.DAL.dalFilter/dalReplace/dalLog` | `Application/Services/Erp/EaiExchangeService.cs` + PG 仓储 | Dos.ORM → EF Core/Dapper 风格 |
| `dalDBSession`（appDBConn/erpDBConn） | `ErpConnectionFactory`（U8 连接派生 UFMeta 连接） | 不再独立配置库；凭据复用现有 U8 连接串派生 `InitialCatalog=UFMeta_{账套}` |
| `Filter/Replace/Log/Vouch` 四表（SQL 库 EAIExchange） | PG 辅助库三表 `eai_filter`/`eai_replace`/`eai_log` | **Vouch 表不迁移**：其 vouchId 自增仅为主键，改用 `vouch_name` 关联，单据目录每次从 UFMeta 动态读 |
| `HttpGetPost`（gb2312 读/utf-8 写，600s） | `HttpClient` + GB2312 响应自适应解码 | 超时保留 600s |
| `App.config`（⚠️ sa 明文等凭据） | appsettings `EaiSettings`（不迁移任何凭据） | 生产值部署时配置 |
| 远程账套机制（remoteAccIDs/remoteKey/DynamicSrvUrl 动态解析 VPN IP） | **不迁移**（已停用） | 仅保留本地通道 `LocalSrv/LocalPort` |

## 3. 数据模型（PG 辅助库，迁移脚本 `Migrations/schema/eai_schema.sql`）

```
eai_filter（查询条件）          eai_replace（值替换规则）           eai_log（交换日志）
  id BIGSERIAL PK                id BIGSERIAL PK                    id BIGSERIAL PK
  acc_id VARCHAR(10) NOT NULL    acc_id VARCHAR(10) NOT NULL        log_date TIMESTAMP DEFAULT NOW()
  vouch_name VARCHAR(100) NOT NULL（代替旧 vouchId 外键）              log_proc VARCHAR(10) NOT NULL  -- Query/Add/Delete/Edit
  filter_field VARCHAR(200)      acc_id VARCHAR(10)                 log_vouch VARCHAR(100) NOT NULL
  filter_comp VARCHAR(10)        vouch_name VARCHAR(100) NOT NULL   log_import TEXT NOT NULL      -- 请求 XML 全文
  filter_value VARCHAR(510)      repl_node VARCHAR(200)             log_result TEXT               -- 响应 XML 全文
  filter_link VARCHAR(10)        repl_src TEXT                      created_at/created_by
  filter_where_script TEXT       repl_des TEXT                      （索引：log_date、log_vouch、acc_id+vouch_name）
  filter_display VARCHAR(200)    repl_is_regex BOOLEAN
  created_at/created_by          repl_from_node VARCHAR(200)       -- 回放重导：按 id 取 log_import/log_result
                                 repl_index INT
                                 created_at/created_by
```

- 配置隔离键：`acc_id + vouch_name`（对齐原 accId+vouchId 语义，去 Vouch 依赖）
- 三表 DDL 幂等（IF NOT EXISTS）；菜单/权限种子进 `Migrations/basedata/eai_data.sql`

## 4. 后端设计

### 4.1 EaiClient（Infrastructure/Services/Erp/EaiClient.cs）

| 方法 | 对应旧逻辑 | 要点 |
|------|-----------|------|
| `GetVouchsAsync(accId)` | `eaiHelper.getVouchs` | 读 `UFMeta_{accId}.EAI_Operation`（Name='DIR'）解析单据目录（vouchName/family/display） |
| `GetVouchNodesAsync(accId, vouchName)` | `getVouchNodes` | 读 `EAI_RsXml`（Name='{vouch}XmlRS'）解析节点/字段/标题 |
| `BuildQueryXmlAsync(vouch, filters)` | `queryXmlRequest` + `setVouchXmlRequest` | 有 `filterWhereScript` → `<sql>` 脚本模块；否则逐条 `<field name/operation/value/logic/display>`（日期值格式化 yyyy-MM-dd） |
| `PostEaiAsync(accId, proc, vouchName, xml)` | `doEaiDistribute` | URL 由 `EaiSettings` 拼装（本地/远程）；**每次调用全文写 eai_log**；HttpClient 超时 600s |
| `BuildImportXmlAsync(vouch, proc, xml, senderAccId)` | `ImportXmlRequest` | 校验 roottag=单据名、数据行 ≥1；交换 sender/receiver、置 proc |

- UFMeta 连接：`ErpConnectionFactory.CreateMetaConnection(accountSet)`——平台路径与 U8 年度库连接一致（Windows=SqlClient，Linux=ODBC/FreeTDS），凭据复用 erp_settings_datasource 连接串仅替换库名（凭据零新增）
- XML 编码：请求 UTF-8（对齐旧 PostDataToUrl）；响应优先按 XML 声明探测，回退 GB2312

### 4.2 Controller：`api/erp/eai`（页面权限 `erp_eai`）

| 方法 | 路径 | 说明 | 按钮权限 |
|------|------|------|---------|
| GET | /api/erp/eai/vouchs?accId= | 单据目录 | erp_eai |
| GET | /api/erp/eai/nodes?accId=&vouchName= | 节点字段映射 | erp_eai |
| GET | /api/erp/eai/filters | 条件列表（accId+vouchName） | erp_eai:config |
| POST | /api/erp/eai/filters | 条件整表保存（更新带 id/新增 id=0/删除未提交行，语义对齐原保存逻辑） | erp_eai:config |
| GET | /api/erp/eai/where-script | SQL 脚本条件 | erp_eai:config |
| POST | /api/erp/eai/replaces | 替换规则整表保存（语义同上；替换节点/源值/目标值必填，来源节点模式除外） | erp_eai:config |
| POST | /api/erp/eai/query-test | 查询测试（构建 XML→POST→应用替换→返回请求/响应 XML） | erp_eai:query |
| POST | /api/erp/eai/import-test | 导入测试（body 含 proc/senderAccId/xml；服务端重构建导入请求） | erp_eai:import |
| GET | /api/erp/eai/logs | 日志分页（日期范围/单据/proc/关键字模糊） | erp_eai |
| GET | /api/erp/eai/logs/{id} | 日志详情（请求/响应全文） | erp_eai |

- 值替换（`replaceNodeValue`）四规则在服务端实现：文本 Replace / 正则 Matches 逐个替换 / `src="*"` 整值 / `replFromNode` 取全文档同名节点文本（对齐旧工具 `//` 全局搜索语义，非严格兄弟节点）
- 安全：替换/查询的 `filterWhereScript` 仅为发给 U8 EAI 的 XML 片段（不直接在本系统执行 SQL）；import 操作必须 `erp_eai:import` 权限 + 前端二次确认 + 全文日志

### 4.3 配置（appsettings.example.json 新增 `EaiSettings`）

```jsonc
"EaiSettings": {
  "UriPath": "/u8eai/import.asp",
  "LocalSrv": "u8srv", "LocalPort": 80,
  "TimeoutSeconds": 600
}
```

## 5. 前端设计（views/erp/eai/）

单页 5 区（Tab），顶部常驻 **账套 + 单据** 两个下拉（联动加载节点字段）：

1. **查询条件**：表格行内编辑（字段下拉=节点字段映射、比较器、值、连接符），支持整段 SQL 脚本模式切换
2. **值替换**：表格行内编辑（节点、源值、目标值、正则开关、来源节点、序号）
3. **查询测试**：请求/响应 XML 双栏预览 + 执行按钮（`erp_eai:query`）
4. **导入测试**：proc 选择（Add/Edit/Delete）+ 目标账套 + XML 文本框（可从查询结果一键带入）；执行前二次确认（`erp_eai:import`）
5. **日志**：分页列表（时间/单据/proc），行展开看请求/响应全文，行内「回放导入」快捷按钮

## 6. 权限与菜单种子（eai_data.sql）

- 权限码：`erp_eai`（页面菜单，path=/erp/eai-exchange）、`erp_eai:query`、`erp_eai:import`、`erp_eai:config`（button，页面内 Tab）
- 授权：超管默认；税票/ERP 管理员按需
- 遵循发货签回模式：侧边栏仅一个入口，功能 Tab 走按钮权限

## 7. U8 数据安全约束（LLM 代码生成必读，对齐 05-llm/03-api-contract）

| # | 约束 | 说明 |
|---|------|------|
| 1 | import 必须 `erp_eai:import` + 二次确认 + eai_log 全文留痕 | Add/Edit/Delete 直接写 U8 单据 |
| 2 | EAI 地址仅服务端拼装 | URIPath/端口不下发前端 |
| 3 | 凭据零新增 | UFMeta 连接由现有 U8 连接串派生 |
| 4 | filterWhereScript 原样透传 EAI，不在本系统执行 | 不引入本系统 SQL 注入面；脚本质量由使用者负责（与旧工具一致） |
| 5 | 每次交换（成功或失败）均写 eai_log | 对齐旧 doEaiDistribute 行为 |

## 8. 实施阶段与验证

| 阶段 | 内容 | 验证 |
|------|------|------|
| 1 | PG 迁移脚本（eai_schema.sql + eai_data.sql） | psql 幂等重跑；权限码/菜单就位 |
| 2 | 后端：EaiClient → EaiExchangeService → Controller | dotnet build；用真实账套跑 GetVouchs/GetVouchNodes（只读 UFMeta） |
| 3 | 前端：EaiExchange.vue 5 区 | npm run build；条件/替换 CRUD 往返 |
| 4 | 文档：API 路由/实体/LLM 契约/用户手册增量；VERSIONS 记录 | 对照 04-api-routes 抽查 |

**风险**：① u8srv 需已部署 U8 EAI 组件（旧工具在用，大概率就绪）；② 响应 GB2312 编码需实测；③ 600s 长事务占用 HTTP 连接——阶段 2 实测后再决定是否异步化。
