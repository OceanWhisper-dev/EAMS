<#
.SYNOPSIS
    EAMS 通知客户端（服务 + 托盘）发布打包脚本 —— 从源码构建待部署文件，含版本目录。
.DESCRIPTION
    读取版本号（NotifyAgent.Service.csproj 的 <Version>，缺失时回退 Api.csproj，再缺失用日期），
    dotnet publish service/tray 到 publish/notify-agent/v{版本}_{时间戳}/，
    并把两个安装器脚本（命令行 + GUI）与 README.txt 一并放入，打包拷到员工机即可安装。
.EXAMPLE
    .\scripts\publish-notify-agent.ps1
.NOTES
    本脚本必须保存为带 BOM 的 UTF-8（Windows PowerShell 5.1 中文兼容）。
#>

param(
    [string]$RepoRoot = "D:\Codes\Projects\eams2026",
    # 默认框架依赖发布（包小，GUI 安装向导会预检员工机 dotnet 8 并引导下载）；
    # 加 -SelfContained 则发布自包含版（.NET Runtime 打进包内，员工机免装 runtime，包大）
    [switch]$SelfContained
)

try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$dotnetExe  = "D:\Scoop\apps\dotnet8-sdk\current\dotnet.exe"
$publishRoot = Join-Path $RepoRoot "publish"
$svcProject = Join-Path $RepoRoot "src\EAMS.NotifyAgent.Service\EAMS.NotifyAgent.Service.csproj"
$trayProject = Join-Path $RepoRoot "src\EAMS.NotifyAgent.Tray\EAMS.NotifyAgent.Tray.csproj"
$apiCsproj  = Join-Path $RepoRoot "src\EAMS2026.Api\EAMS2026.Api.csproj"
# 自包含目标运行时（员工机均为 x64 Windows）
$rid = "win-x64"

function Write-Step {
    param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO = "Cyan"; OK = "Green"; WARN = "Yellow"; ERROR = "Red" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

# ---- 版本号：NotifyAgent.Service.csproj <Version> 优先，回退 Api.csproj，再回退日期 ----
$version = $null
foreach ($f in @($svcProject, $apiCsproj)) {
    if (Test-Path $f) {
        $m = [regex]::Match((Get-Content $f -Raw), '<Version>(.+?)</Version>')
        if ($m.Success -and $m.Groups[1].Value) { $version = $m.Groups[1].Value.Trim(); break }
    }
}
if (-not $version) { $version = Get-Date -Format "yyyyMMdd-HHmm" }
$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$targetRoot = Join-Path $publishRoot "notify-agent\v$version`_$stamp"

Write-Step "版本: $version"
Write-Step "输出: $targetRoot"

# ---- 构建 ----
# 框架依赖模式：GUI 安装向导会预检员工机 dotnet 8 Desktop Runtime 并引导下载
# -SelfContained：自包含发布（运行时打进包内，员工机免装）
$publishArgs = @("publish", $svcProject, "-c", "Release", "--nologo", "-v", "q")
if ($SelfContained) { $publishArgs += @("-r", $rid, "--self-contained", "true") }

Write-Step "Publishing Service ... ($([string]::Join(' ', $publishArgs)))" "INFO"
& $dotnetExe @publishArgs -o (Join-Path $targetRoot "service")
if ($LASTEXITCODE -ne 0) { Write-Step "Service publish 失败" "ERROR"; exit 1 }

$publishArgs = @("publish", $trayProject, "-c", "Release", "--nologo", "-v", "q")
if ($SelfContained) { $publishArgs += @("-r", $rid, "--self-contained", "true") }
Write-Step "Publishing Tray ... ($([string]::Join(' ', $publishArgs)))" "INFO"
& $dotnetExe @publishArgs -o (Join-Path $targetRoot "tray")
if ($LASTEXITCODE -ne 0) { Write-Step "Tray publish 失败" "ERROR"; exit 1 }

# ---- 安装器脚本（命令行 + GUI） ----
Copy-Item -Path (Join-Path $PSScriptRoot "install-notify-agent.ps1")     -Destination $targetRoot -Force
Copy-Item -Path (Join-Path $PSScriptRoot "install-notify-agent-gui.ps1") -Destination $targetRoot -Force

# ---- README ----
$readme = @"
EAMS 通知客户端发布包
版本: $version
打包时间: $(Get-Date -Format "yyyy-MM-dd HH:mm")

目录说明:
  service\  Windows 服务端 (EAMS.NotifyAgent.Service)
  tray\     托盘程序 (EAMS.NotifyAgent.Tray)
  install-notify-agent.ps1      命令行安装器
  install-notify-agent-gui.ps1  GUI 安装向导

安装（员工机管理员 PowerShell）:
  .\install-notify-agent-gui.ps1
  或
  .\install-notify-agent.ps1 -SharedToken "<令牌>" -Extensions "<分机>" -User "<工号>"

详细说明: docs/notify/03-deployment.md 第 2 节
"@
Set-Content -Path (Join-Path $targetRoot "README.txt") -Value $readme -Encoding UTF8

Write-Step "打包完成: $targetRoot" "OK"
Write-Step "员工机验证清单见 docs/notify/03-deployment.md 2.3（服务注册 / 托盘 / 弹窗链路）" "OK"
