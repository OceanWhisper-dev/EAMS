# 方案 A 实施包：未开票发货单 VBA 调 EAMS API（权限控制）

目录：`tests/tax/VBA_方案A/`

## 文件清单

| 文件 | 内容 | 导入方式 |
|---|---|---|
| `modApi.bas` | HTTP 请求（WinHttp）+ 轻量 JSON 解析 + 6 个 API 封装，**含分页拉取** | VBA 编辑器 → 文件 → 导入文件 |
| `modLogin.bas` | EnsureLogin / 登录框 / Windows 凭据管理器限时免登（**CredWrite P/Invoke**，不再用 cmdkey） | 同上 |
| `modDispatch.bas` | 按钮宏改造：刷新 / 生成 / 导出 + 勾选表字段映射常量 | 同上 |
| `frmLogin.frm` | 登录框（用户名/密码/记住密码） | 同上（导入 UserForm） |

**编码说明**：4 个文件均为 **GBK 编码**（CRLF 行尾），导入时无需额外设置。

## 导入步骤

1. 打开 `发货单_批量开票模板20260821.xlsm`，按 `Alt+F11` 进 VBA 编辑器；
2. **先移除旧直连逻辑**（防误用）：
   - 删除 `FlushDispatchData` / `InsertCheckingLog` / `taxGenerateTaxInvoiceData` 等直连 U8 的模块（或整体备份后删）；
   - 工具 → 引用 → 取消勾选 `Microsoft ActiveX Data Objects …`（如仍在使用可暂留）；
3. 依次导入上述 4 个文件（文件 → 导入文件）；
4. 清理配置区：
   - 删除/清空 `connStr_u8`、`connStr_ufdata` 单元格内容（**含明文 sa 密码**）；
   - 在「按钮_dflTax」sheet 新增命名单元格 `apiUrl`（如 `http://192.168.101.32:8080/api`）与 `templateId`（EAMS 生效模板版本 ID，**导出/生成后保存文件时必填**）；
5. 接线按钮宏：
   - 「刷新数据」按钮 → `RefreshDispatch`（modDispatch）；
   - 「生成」按钮 → `GenerateInvoices`（modDispatch）；
   - 「导出」按钮 → `ExportInvoices`（modDispatch，可选）；
   - ThisWorkbook 的 `Workbook_Open` 加一行：`Call modDispatch.InitWorkbook`（或让用户点刷新时自动登录）。

## 用户操作流程

### 刷新
点击「刷新数据」→ 输入查询日期范围 → 自动拉取未开票发货单，写入勾选表。
**日期列显示格式为 `yyyy-mm-dd`**（API 返回 ISO 字符串，自动转为 Excel 日期，列格式已预设）。

### 生成
1. 在勾选表的「发票流水号」列（COL_TAXAUTOID）手动录入发票号；
2. 点「生成」→ 后端建批次 + 生成发票数据；
3. **自动弹出文件另存为对话框**，默认文件名 `开票模板_{批次ID}.xlsx`；
4. 选择保存位置后确定 → 文件下载到本地；
5. 若取消保存 → 提示"生成完成但未保存文件"，可稍后点「导出」按钮下载。

### 导出
1. 点「导出」→ 输入批次 ID → **弹出另存为对话框**（不再硬编码桌面路径）；
2. 选择保存位置后确定 → 下载完成。

## 字段映射说明

勾选表列序与 API 字段映射见 `modDispatch.bas` 顶部常量（COL_XXX，36 列）。
**导入后务必与模板 20260821 实际表头核对一遍**：模板若改了列序，需同步调整常量。

## 配置说明

| 配置项 | 单元格名称 | 说明 |
|---|---|---|
| `apiUrl` | 命名单元格 | EAMS 后端地址，如 `http://192.168.101.32:8080/api` |
| `templateId` | 命名单元格 | 开票模板版本 ID（从 Web 端获取），**导出时必填** |

## 账号与权限

操作员需在 EAMS 有账号，并拥有 `erp_tax:batch-invoice` 权限（建批次/生成接口要求）。首次使用在 Web 端创建账号并授权。

## 凭据管理

勾选"记住密码"后，用户名/密码通过 **CredWrite P/Invoke** 写入 Windows 凭据管理器（`EAMS2026` 目标名），**不再经过 `cmdkey` 命令行**，避免密码含 `&`、`|` 等特殊字符时的命令注入风险，密码也不会出现在进程命令行中。

下次打开工作簿时自动用存储凭据登录换取新 JWT（Token 有效期 480 分钟）。

## 关键风险（导入时注意）

1. **列序核对**：API JSON 键顺序 ≠ Excel 列顺序，必须按常量映射，不能按顺序硬编码；
2. **日期格式**：API `ddate` 为 ISO 字符串（`2026-08-20T09:20:16+08:00`），已由 `FixDate` 转 Excel 日期，列格式已设为 `yyyy-mm-dd`；
3. **数量/金额**：JSON 数字 → Excel 数值，`NumOrNull` 处理空值；
4. **idlsid 隐藏列**：必须保留（批次回传用），刷新时同步写入；
5. **备注标志**（"上午送/款到送"等）在 `cMemo` 字段 → `COL_CMEMO` 列；
6. **勾选表刷新策略**：当前实现为清空重填（`ClearDispatchSheet`）——若需保留已填流水号，改该函数只清只读列即可；
7. **分页拉取**：`ApiQueryDispatch` 支持自动翻页（每页 10000 行，上限 100 页），超 1 万行数据不会截断；
8. **PowerShell 执行策略**：凭据读写需要 `powershell.exe` 可执行，VBA 内部已传 `-ExecutionPolicy Bypass`，若组策略禁止则免登失效；
9. **64 位 Office 兼容**：凭据结构体按 x64 布局定义，若在 32 位 Office 运行发现免登异常，需调整 `CREDENTIAL` 结构体内存对齐。

## 故障排查

| 现象 | 排查 |
|---|---|
| 刷新后无数据 | 检查 `apiUrl` 配置、后端是否启动、网络是否可达 |
| 401 错误 | 账号密码或权限不足（需 `erp_tax:batch-invoice`） |
| 生成失败 | 检查 `templateId` 配置、后端日志 |
| 导出失败 | 检查 `templateId`、磁盘写入权限、防火墙是否拦截 POST 文件流 |
| 免登失效 | 检查凭据管理器是否存有 `EAMS2026` 凭据、PowerShell 执行策略 |
| 登录框控件类错误 | `frmLogin.frm` 导入到 Excel VBA 环境即可（`frmLogin.log` 是在 VB6 中导入的记录） |
| 编译错误"变量未定义" | 检查 4 个模块是否已全部导入，`modApi.bas` 中的 `JQ` 常量已改为 `Public`，modDispatch 依赖它 |