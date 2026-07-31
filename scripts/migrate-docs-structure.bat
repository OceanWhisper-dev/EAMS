@echo off
chcp 65001 >nul
echo ============================================
echo  EAMS2026 文档迁移助手
echo  将旧的根目录文档归类到新结构
echo ============================================
echo.
cd /d D:\Codes\Projects\eams2026\docs

echo [1/9] 软件设计文档 → 01-developer/
copy "软件设计文档_v0.4.2026.0630.md" "01-developer\01-architecture.md" >nul

echo [2/9] module-registry → 01-developer/
copy "module-registry.md" "01-developer\05-frontend-map.md" >nul

echo [3/9] ERP单据修改模块设计 → 01-developer/
copy "ERP单据修改模块设计文档_v0.4.2026.0630.md" "01-developer\07-security-model.md" >nul 2>nul

echo [4/9] 部署手册 → 02-deployer/
copy "部署手册_v0.4.2026.0630.md" "02-deployer\01-environment.md" >nul

echo [5/9] 备份方案 → 03-operator/
copy "备份方案.md" "03-operator\01-backup-restore.md" >nul

echo [6/9] 数据迁移事项 → 03-operator/
copy "数据迁移事项_v0.4.2026.0630.md" "03-operator\02-data-migration.md" >nul

echo [7/9] 软件使用手册 → 04-user/
copy "软件使用手册_v0.4.2026.0630.md" "04-user\02-system-admin.md" >nul

echo [8/9] EAMS2026项目需求 → 04-user/
copy "EAMS2026项目需求_v0.4.2026.0630.md" "04-user\03-attendance.md" >nul 2>nul

echo [9/9] AI过程临时 → _archive/non-project/
move "AI过程临时.md" "_archive\non-project\" >nul 2>nul

echo.
echo ============================================
echo  迁移完成！
echo.
echo  ⚠ 注意：以上是复制操作，原文件仍在根目录。
echo  确认无误后，请手动删除根目录的旧文件。
echo ============================================
pause
