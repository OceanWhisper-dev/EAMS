# Move archive files to new _archive structure
# Run from docs/ directory

$root = "D:\Codes\Projects\eams2026\docs"
Set-Location $root

$moves = @(
    # v0.1
    @{src="archive\EAMS2026项目需求_v0.1.260526.md"; dst="_archive\v0.1\"},
    @{src="archive\考勤模块设计文档_v0.1-attendance.md"; dst="_archive\v0.1\"},
    @{src="archive\软件使用手册_v0.1.260526.md"; dst="_archive\v0.1\"},
    @{src="archive\软件设计文档_v0.1.260526.md"; dst="_archive\v0.1\"},
    # v0.2
    @{src="archive\EAMS2026项目需求_v0.2.260605.md"; dst="_archive\v0.2\"},
    @{src="archive\报表模块设计文档_v0.1.260605.md"; dst="_archive\v0.2\"},
    @{src="archive\考勤模块设计文档_v0.2-attendance.md"; dst="_archive\v0.2\"},
    @{src="archive\考勤模块设计文档_v0.2.260605.md"; dst="_archive\v0.2\"},
    @{src="archive\软件使用手册_v0.2.20260611.md"; dst="_archive\v0.2\"},
    @{src="archive\软件使用手册_v0.2.260605.md"; dst="_archive\v0.2\"},
    @{src="archive\软件设计文档_v0.2.20260611.md"; dst="_archive\v0.2\"},
    @{src="archive\软件设计文档_v0.2.260605.md"; dst="_archive\v0.2\"},
    @{src="archive\数据迁移事项_v0.2.20260611.md"; dst="_archive\v0.2\"},
    @{src="archive\部署v1.0.20260605.md"; dst="_archive\v0.2\"},
    @{src="archive\部署手册_v0.2.20260611.md"; dst="_archive\v0.2\"},
    # v0.3
    @{src="archive\ERP单据修改模块设计文档_v0.4.260614.md"; dst="_archive\v0.3\"},
    @{src="archive\数据迁移事项_v0.3.260613.md"; dst="_archive\v0.3\"},
    @{src="archive\软件使用手册_v0.3.260613.md"; dst="_archive\v0.3\"},
    @{src="archive\软件设计文档_v0.3.260613.md"; dst="_archive\v0.3\"},
    @{src="archive\部署手册_v0.3.260613.md"; dst="_archive\v0.3\"},
    # v0.4.2026.0624
    @{src="archive\EAMS2026项目需求_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\ERP单据修改模块设计文档_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\数据迁移事项_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\软件使用手册_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\软件设计文档_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\部署手册_v0.4.2026.0624.md"; dst="_archive\v0.4.2026.0624\"},
    @{src="archive\部署手册_v0.4.260618.md"; dst="_archive\v0.4.2026.0624\"},
    # non-project
    @{src="archive\EAMS2026项目需求_旧版V1.0.md"; dst="_archive\non-project\"},
    @{src="archive\EAMS_4.6三模块迁移分析报告.md"; dst="_archive\non-project\"},
    @{src="archive\configuration.md"; dst="_archive\non-project\"},
    @{src="archive\system-logging.md"; dst="_archive\non-project\"},
    @{src="archive\拆分可行性分析.md"; dst="_archive\non-project\"},
    @{src="archive\换班申请功能设计方案.md"; dst="_archive\non-project\"}
)

# Also move 软件设计文档_v0.3.260613.md which may have been left behind
$addMoves = @(
    @{src="archive\软件设计文档_v0.3.260613.md"; dst="_archive\v0.3\"},
    @{src="archive\软件使用手册_v0.3.260613.md"; dst="_archive\v0.3\"}
)
$moves += $addMoves

foreach ($m in $moves) {
    if (Test-Path $m.src) {
        Move-Item $m.src $m.dst -Force
        Write-Host "Moved: $($m.src) -> $($m.dst)"
    } else {
        Write-Host "SKIP (not found): $($m.src)"
    }
}

# Remove empty archive directory
if (Test-Path "archive") {
    $remaining = Get-ChildItem "archive" -Recurse
    if (-not $remaining) {
        Remove-Item "archive" -Recurse
        Write-Host "Removed empty archive/ directory"
    } else {
        Write-Host "WARNING: archive/ still has files:"
        $remaining | ForEach-Object { Write-Host "  $($_.FullName)" }
    }
}

Write-Host "=== Archive migration complete ==="
