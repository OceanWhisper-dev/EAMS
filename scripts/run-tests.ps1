<#
.SYNOPSIS
    EAMS2026 一键自动化测试
.DESCRIPTION
    依次执行：
      1. 后端单元/集成测试（dotnet test）
      2. 前端类型检查（vue-tsc）
      3. 前端生产构建（vite build）
    任一步骤失败即退出并返回非 0，便于接入 CI / 本地回归。
.PARAMETER SkipFrontend
    跳过前端步骤（仅跑后端测试）
.PARAMETER SkipBackend
    跳过后端测试（仅跑前端）
.PARAMETER NoBuild
    前端只做类型检查，不执行 vite build（更快）
.EXAMPLE
    .\scripts\run-tests.ps1
    .\scripts\run-tests.ps1 -NoBuild
.NOTES
    dotnet 路径：优先使用 dotnet8 SDK（项目锁定 .NET 8），见项目说明。
#>

param(
    [switch]$SkipFrontend,
    [switch]$SkipBackend,
    [switch]$NoBuild
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path $PSScriptRoot -Parent

function Write-Step { param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO="Cyan"; OK="Green"; WARN="Yellow"; ERROR="Red"; HEADER="Magenta" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

# 确定 dotnet 命令：优先项目约定的 dotnet8 SDK 路径
$dotnet = "D:\Scoop\apps\dotnet8-sdk\current\dotnet.exe"
if (-not (Test-Path $dotnet)) {
    $dotnet = (Get-Command dotnet -ErrorAction SilentlyContinue).Source
    if (-not $dotnet) { Write-Step "未找到 dotnet SDK（预期 D:\Scoop\apps\dotnet8-sdk\current\dotnet.exe 或 PATH 中的 dotnet）" "ERROR"; exit 1 }
}
Write-Step "使用 dotnet: $dotnet" "INFO"

# 检查 node/npm
if (-not $SkipFrontend) {
    if (-not (Get-Command npm -ErrorAction SilentlyContinue)) { Write-Step "未找到 npm，前端步骤不可用（可用 -SkipFrontend 跳过）" "ERROR"; exit 1 }
}

$failCount = 0

# ── 1. 后端测试 ──
if (-not $SkipBackend) {
    Write-Step "步骤 1/3：后端 dotnet test" "HEADER"
    Push-Location (Join-Path $repoRoot "src\EAMS2026.Tests")
    try {
        & $dotnet test EAMS2026.Tests.csproj --nologo
        if ($LASTEXITCODE -ne 0) { $failCount++ ; Write-Step "后端测试失败" "ERROR" }
        else { Write-Step "后端测试通过" "OK" }
    } finally { Pop-Location }
} else {
    Write-Step "跳过后端测试" "WARN"
}

# ── 2. 前端类型检查 ──
if (-not $SkipFrontend) {
    Write-Step "步骤 2/3：前端 vue-tsc 类型检查" "HEADER"
    Push-Location (Join-Path $repoRoot "src\EAMS2026.Web")
    try {
        & npx vue-tsc -b
        if ($LASTEXITCODE -ne 0) { $failCount++ ; Write-Step "前端类型检查失败" "ERROR" }
        else { Write-Step "前端类型检查通过" "OK" }
    } finally { Pop-Location }

    # ── 3. 前端生产构建 ──
    if (-not $NoBuild) {
        Write-Step "步骤 3/3：前端 vite build" "HEADER"
        Push-Location (Join-Path $repoRoot "src\EAMS2026.Web")
        try {
            & npx vite build
            if ($LASTEXITCODE -ne 0) { $failCount++ ; Write-Step "前端构建失败" "ERROR" }
            else { Write-Step "前端构建通过" "OK" }
        } finally { Pop-Location }
    } else {
        Write-Step "跳过 vite build（-NoBuild）" "WARN"
    }
} else {
    Write-Step "跳过前端步骤" "WARN"
}

# ── 汇总 ──
Write-Host ""
if ($failCount -eq 0) {
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host "  全部测试通过！" -ForegroundColor Green
    Write-Host "==============================================" -ForegroundColor Green
    exit 0
} else {
    Write-Host "==============================================" -ForegroundColor Red
    Write-Host "  共 $failCount 个步骤失败，请检查上方输出" -ForegroundColor Red
    Write-Host "==============================================" -ForegroundColor Red
    exit 1
}
