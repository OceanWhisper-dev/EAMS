# 数据库备份与恢复（小白版）

> 属于：03-operator | 类型：evergreen | 最后更新：2026-08-18
> 本文件面向不熟悉数据库的新手，请按顺序逐步操作，每步都有「看到什么算成功」。

---

## 〇、推荐：系统设置 → 数据库备份（页面操作，DB-BACKUP）

登录 EAMS → 系统管理 → **数据库备份**（`/system/db-backup`），可在页面完成：

- **定时备份**：配置「启用定时备份 + 每日执行时刻 + 保留份数」→ 保存，每天自动备份
- **手动备份**：点「立即备份」立刻执行一次
- **下载**：历史列表点「下载」，保存 `.dump` 文件到本地
- **恢复**：历史列表点「恢复」（覆盖当前库，恢复前自动备份当前库）；或「跨环境恢复」上传其他环境的 `.dump` → 检查 → 确认恢复

**看到什么算成功**：历史列表出现 `success` 记录；下载弹出另存对话框。

> 备份在**数据库所在服务器**执行（方案 A：如生产 lxc137 经 SSH 远程执行），页面只发起与展示；
> 备份文件默认生成在数据库服务器 `/db/backups/eams`。

---

## 一、最简单的方式：一键备份（推荐小白使用）

在项目根目录打开 **PowerShell**，执行：

```powershell
.\scripts\backup.ps1
```

**自动完成**：源码备份 + 数据库备份 + 配置脱敏 + 完整性检查，全部自动处理。

**看到什么算成功**：屏幕显示各步骤 `OK`，最后提示备份完成，`backups/` 目录下出现新文件夹。

---

## 二、只备份数据库（如果只要数据文件）

```powershell
& "D:\Scoop\apps\postgresql\current\bin\pg_dump.exe" -h localhost -U postgres -d eams2026 -F c -b -v -f "backups\eams2026_database.backup"
```

> 弹出密码提示时输入数据库密码。
> **看到什么算成功**：命令执行完没有红色报错，`backups\eams2026_database.backup` 文件已生成。

---

## 三、恢复数据库（把备份导回去）

> ⚠️ **恢复前先确认目标数据库存在**，不存在先建：
> ```sql
> CREATE DATABASE eams2026;
> ```

```bash
pg_restore -h localhost -U postgres -d eams2026 -v eams2026_database.backup
```

**看到什么算成功**：执行末尾显示 `completed`，没有 `ERROR` 字样。恢复后打开系统登录试试能否正常使用。

---

## 四、备份完整性检查（防止备份白做）

| 检查项 | 怎么查 | 正常结果 |
|--------|--------|---------|
| 文件数量 | `(Get-ChildItem -Recurse $BackupDir).Count` | 数字合理（几十~上百） |
| 关键文件 | 看 Program.cs、核心 .vue、SQL 脚本在不在 | 都在 |
| 配置脱敏 | 打开 appsettings.json 看有没有明文密码 | 没有（是 `__CHANGE_ME__` 或空） |
| 排除项 | 确认 bin/obj/node_modules 没被打包 | 没有 |

---

## 五、发布包和备份的区别（搞清楚就不纠结）

| 维度 | 发布包 `publish/{版本}/` | 备份 `backups/{版本}/` |
|------|--------------------------|------------------------|
| 用途 | 直接交给部署方用 | 源码归档、历史追溯 |
| 内容 | API 程序 + 前端文件 + 数据库 dump + 文档 | 全量源码 + 脱敏配置 + 数据库 dump |
| 能否直接部署 | ✅ 能 | ❌ 不能（需先编译） |
| 怎么生成 | `backup.ps1 -UpdatePublishDump` | `backup.ps1` |

> **推荐流程**：开发完成 → 执行 `backup.ps1 -UpdatePublishDump` → 自动完成「备份 + 发布包」→ 把 `publish/{版本}/` 打包交付部署。
