# 构建与发布

> 属于：02-deployer | 类型：version-locked | 文档版本：v0.5.2026.0730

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
