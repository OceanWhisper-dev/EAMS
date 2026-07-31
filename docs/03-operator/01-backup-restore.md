# 数据库备份与恢复

> 属于：03-operator | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 备份方案

### 推荐方式：一键脚本

```powershell
.\scripts\backup.ps1
```

自动完成：源码备份 + 数据库备份 + 配置脱敏 + 完整性检查。

### 仅数据库备份

```powershell
# 备份到 backups/
& "D:\Scoop\apps\postgresql\current\bin\pg_dump.exe" -h localhost -U postgres -d eams2026 -F c -b -v -f "backups\{version}\eams2026_database.backup"

# 备份到发布包
.\scripts\backup.ps1 -Version "v0.5.2026.0730_20260701-1430" -UpdatePublishDump
```

### 手动备份

```bash
pg_dump -h localhost -U postgres -d eams2026 -F c -b -v -f eams2026_database.backup
```

参数说明：
- `-F c` — 自定义格式（可压缩、可并行恢复）
- `-b` — 包含大对象
- `-v` — 冗长输出

## 2. 恢复数据库

```bash
pg_restore -h localhost -U postgres -d eams2026 -v eams2026_database.dump
```

> ⚠️ 恢复前确保目标数据库已创建：`CREATE DATABASE eams2026;`

## 3. 增量更新（生产环境）

```bash
.\scripts\deploy-lxc137.ps1 -Incremental
```

仅应用 schema 差异，不删除生产库数据。

## 4. 全量替换（生产环境）

```bash
.\scripts\deploy-lxc137.ps1
```

会备份当前库 → 删除 → 重建 → 恢复新备份。

---

## 5. 发布包与备份的关系

| 维度 | 发布包 `publish/{version}/` | 备份 `backups/{version}/` |
|------|----------------------------|--------------------------|
| **目的** | 交付给部署方直接使用 | 源码归档、历史追溯 |
| **内容** | API 二进制 + 前端静态文件 + 数据库 dump + 文档 | 全量源码 + 配置（脱敏）+ 数据库 dump |
| **是否可部署** | ✅ 直接可用 | ❌ 需先编译 |
| **数据来源** | `backup.ps1 -UpdatePublishDump` 同步 | `backup.ps1` 直接生成 |

> **推荐流程：** 开发完成后执行 `backup.ps1 -UpdatePublishDump` → 自动完成备份归档 + 发布包同步 → 将 `publish/{version}/` 打包交付部署。

---

## 6. 备份完整性检查

| 检查项 | 方法 |
|--------|------|
| 文件完整性 | `(Get-ChildItem -Recurse $BackupDir).Count` 确认数量 |
| 关键文件 | 检查 Program.cs、核心 .vue 文件、SQL 迁移脚本 |
| 配置脱敏 | 确认 appsettings.json 中无明文密码 |
| 排除项 | 确认 bin/obj/node_modules 未被包含 |
