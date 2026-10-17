# 构建与发布

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.8.26290.08012

---

## 前端构建

```bash
cd src/EAMS2026.Web
npm install
npm run build    # 输出到 dist/
```

## 后端发布

```bash
cd src/EAMS2026.Api
dotnet publish -c Release -o ../../publish/api
```

## 发布目录结构

```
publish/
├── api/                    # 后端发布文件
│   ├── EAMS2026.Api.dll
│   ├── appsettings.json
│   └── ...
├── web/                    # 前端构建文件
│   ├── index.html
│   ├── assets/
│   └── ...
└── database/               # SQL 脚本
    └── *.sql
```

## 完整构建脚本

项目提供 PowerShell 一键发布脚本：

```powershell
.\scripts\publish.ps1
```

脚本参数（可跳过指定端构建，仅打包已有产物）：

```powershell
.\scripts\publish.ps1 -SkipBackend         # 仅跳过后端构建（保留已有 api/ 产物）
.\scripts\publish.ps1 -SkipFrontend        # 仅跳过前端构建（保留已有 web/dist 产物）
.\scripts\publish.ps1 -SkipBackend -SkipFrontend   # 前后端构建都跳过（仅打包 + 备份数据库）
.\scripts\publish.ps1 -SkipDatabase        # 跳过数据库备份
```
