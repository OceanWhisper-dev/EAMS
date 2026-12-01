<#
.SYNOPSIS
    EAMS 通知客户端（服务 + 托盘）一键安装/升级/卸载 —— 在员工机上以管理员身份执行。
.DESCRIPTION
    目录约定：脚本与 service\、tray\ 两个发布目录放在一起（打包为同一个文件夹拷到员工机）。
    安装：拷贝产物 → 按参数生成两份配置 → 注册并启动 Windows 服务 → 托盘自启动并拉起。
    升级：重复执行即可（自动停旧服务/托盘 → 覆盖拷贝 → 重新生成配置 → 启动）。
    卸载：-Uninstall（停止并删除服务、清除自启动；安装目录保留提示手动删）。
.EXAMPLE
    .\install-notify-agent.ps1 -SharedToken "生产令牌" -Extensions "91,93" -User "028"
    .\install-notify-agent.ps1 -SharedToken "生产令牌" -Extensions "91" -User "028" -Machine "TEST-PC"
    .\install-notify-agent.ps1 -Uninstall
.NOTES
    必须以管理员身份运行。本脚本必须保存为带 BOM 的 UTF-8（Windows PowerShell 5.1 中文兼容）。
#>
param(
    [string]$ServerUrl   = "ws://192.168.101.31:5116/notify/",
    [string]$SharedToken = "",
    [string]$Machine     = "",      # 留空则自动取本机计算机名
    [string]$Extensions  = "",      # 本机分机号，多个用英文逗号分隔，如 91,93
    [string]$User        = "",      # 工号，如 028
    [string]$EamsBaseUrl = "http://192.168.101.32/",
    [string]$InstallDir  = "C:\Program Files\EAMS\NotifyAgent",
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"
$svcName = "EAMS.NotifyAgent"
# 空值防御：GUI/调用方显式传空字符串会覆盖 param 默认值，必须回落
if (-not $InstallDir)  { $InstallDir  = "C:\Program Files\EAMS\NotifyAgent" }
if (-not $SourceRoot)  { $SourceRoot  = $PSScriptRoot }
if (-not $ServerUrl)   { $ServerUrl   = "ws://192.168.101.31:5116/notify/" }
if (-not $EamsBaseUrl) { $EamsBaseUrl = "http://192.168.101.32/" }
$svcDir  = Join-Path $InstallDir "service"
$trayDir = Join-Path $InstallDir "tray"
$svcExe  = Join-Path $svcDir  "EAMS.NotifyAgent.Service.exe"
$trayExe = Join-Path $trayDir "EAMS.NotifyAgent.Tray.exe"
$runKey  = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"

function Write-Step {
    param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO = "Cyan"; OK = "Green"; WARN = "Yellow"; ERROR = "Red" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    # Write-Output（非 Write-Host）：GUI 安装向导经 2>&1 管道捕获执行进度
    Write-Output ("[{0}] {1}" -f $Status, $Message)
}

# ---- 管理员检查 ----
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Step "请以管理员身份运行此脚本（右键 PowerShell → 以管理员身份运行）" "ERROR"
    exit 1
}

if ($Uninstall) {
    Write-Step "卸载客户端 ..." "INFO"
    sc.exe stop $svcName 2>$null | Out-Null
    sc.exe delete $svcName 2>$null | Out-Null
    Get-Process "EAMS.NotifyAgent.Tray" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Remove-ItemProperty -Path $runKey -Name "EAMS.NotifyAgent.Tray" -ErrorAction SilentlyContinue
    Write-Step "已卸载服务与自启动（安装目录 $InstallDir 未删除，可手动清理）" "OK"
    exit 0
}

# ---- 回读旧配置（升级场景：本次未提供的参数沿用原值，避免升级静默改掉正确配置） ----
$oldAgent = $null
$oldEamsBaseUrl = ""
try {
    $oldSvcCfg = Get-Content (Join-Path $svcDir "appsettings.json") -Raw | ConvertFrom-Json
    $oldAgent = $oldSvcCfg.Agent
} catch { }
try {
    $oldTrayCfg = Get-Content (Join-Path $trayDir "agent-tray.json") -Raw | ConvertFrom-Json
    $oldEamsBaseUrl = $oldTrayCfg.eamsBaseUrl
} catch { }
if (-not $ServerUrl -and $oldAgent.ServerUrl)      { $ServerUrl = $oldAgent.ServerUrl }
if (-not $SharedToken -and $oldAgent.SharedToken)  { $SharedToken = $oldAgent.SharedToken }
if (-not $Machine -and $oldAgent.Machine)          { $Machine = $oldAgent.Machine }
if (-not $Extensions -and $oldAgent.Extensions)    { $Extensions = $oldAgent.Extensions }
if (-not $User -and $oldAgent.User)                { $User = $oldAgent.User }
if (-not $EamsBaseUrl -and $oldEamsBaseUrl)        { $EamsBaseUrl = $oldEamsBaseUrl }

# ---- 参数校验 ----
if (-not $SharedToken) { Write-Step "缺少 -SharedToken（与中间件 /etc/eams-notifier.env 中 Notifier__SharedToken 一致）" "ERROR"; exit 1 }
if (-not (Test-Path (Join-Path $SourceRoot "service\EAMS.NotifyAgent.Service.exe"))) {
    Write-Step "未找到发布产物（应存在 $SourceRoot\service\EAMS.NotifyAgent.Service.exe）" "ERROR"
    Write-Step "请将脚本与 service\、tray\ 两个目录放在同一文件夹后重试" "ERROR"
    exit 1
}
if (-not $Machine) { $Machine = $env:COMPUTERNAME }

# ---- 停旧（升级场景） ----
Write-Step "停止旧服务/托盘进程 ..." "INFO"
sc.exe stop $svcName 2>$null | Out-Null
Get-Process "EAMS.NotifyAgent.Tray" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue

# ---- 拷贝产物 ----
Write-Step "拷贝产物到 $InstallDir ..." "INFO"
New-Item -ItemType Directory -Force -Path $svcDir  | Out-Null
New-Item -ItemType Directory -Force -Path $trayDir | Out-Null
Copy-Item -Path (Join-Path $SourceRoot "service\*") -Destination $svcDir  -Recurse -Force
Copy-Item -Path (Join-Path $SourceRoot "tray\*")    -Destination $trayDir -Recurse -Force

# ---- 生成配置 ----
Write-Step "生成配置（ServerUrl=$ServerUrl, Machine=$Machine, Extensions=$Extensions, User=$User）..." "INFO"
$appsettings = @"
{
  "Agent": {
    "ServerUrl": "$ServerUrl",
    "SharedToken": "$SharedToken",
    "Machine": "$Machine",
    "Extensions": "$Extensions",
    "User": "$User",
    "PipeName": "EAMS.NotifyAgent.Tray"
  },
  "Logging": {
    "LogLevel": {
      "Default": "Information"
    }
  }
}
"@
Set-Content -Path (Join-Path $svcDir "appsettings.json") -Value $appsettings -Encoding UTF8

$agentTray = @"
{
  "pipeName": "EAMS.NotifyAgent.Tray",
  "eamsBaseUrl": "$EamsBaseUrl"
}
"@
Set-Content -Path (Join-Path $trayDir "agent-tray.json") -Value $agentTray -Encoding UTF8

# ---- 注册并启动服务 ----
Write-Step "注册并启动 Windows 服务 ..." "INFO"
# DOTNET_ROOT：员工机 dotnet 安装形态不一（官方安装器 / Scoop / Chocolatey / winget / zip），apphost
# 解析运行时可能失败（弹 "You must install .NET: Microsoft.NETCore.App 8.0.0 (x64)"）。
# 通用检测：执行 dotnet --list-runtimes，输出行尾方括号即运行时的**物理路径**
# （如 [C:\Program Files\dotnet\shared\Microsoft.WindowsDesktop.App]），上溯两级即 dotnet 根目录，
# 物理验证 shared\ 下 8.x 双运行时后作为 DOTNET_ROOT；注册表 InstallDir 与常见位置作兜底候选。
function Test-DotnetDir {
    param([string]$Dir)
    if (-not $Dir) { return $false }
    $core = Join-Path $Dir "shared\Microsoft.NETCore.App"
    $desk = Join-Path $Dir "shared\Microsoft.WindowsDesktop.App"
    if (-not (Test-Path $core) -or -not (Test-Path $desk)) { return $false }
    $has8Core = @(Get-ChildItem $core -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "8.*" }).Count -gt 0
    $has8Desk = @(Get-ChildItem $desk -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "8.*" }).Count -gt 0
    return ($has8Core -and $has8Desk)
}

function Find-DotnetDir {
    # 1) 主动候选：PATH dotnet 所在目录 + 注册表 InstallDir + 常见位置
    $dirs = @()
    $cmd = Get-Command dotnet -ErrorAction SilentlyContinue
    if ($cmd -and $cmd.Source) { $dirs += (Split-Path $cmd.Source) }
    try {
        $reg = (Get-ItemProperty "HKLM:\SOFTWARE\dotnet\Setup\InstalledOptions" -ErrorAction SilentlyContinue).InstallDir
        if ($reg) { $dirs += $reg }
    } catch { }
    $dirs += @(
        "C:\Program Files\dotnet",
        "D:\Program Files\dotnet",
        (Join-Path $env:USERPROFILE "scoop\apps\dotnet-sdk\current"),
        (Join-Path $env:USERPROFILE "scoop\apps\dotnet8-sdk\current"),
        "D:\Scoop\apps\dotnet-sdk\current",
        "D:\Scoop\apps\dotnet8-sdk\current",
        "C:\Scoop\apps\dotnet-sdk\current",
        "C:\Scoop\apps\dotnet8-sdk\current"
    )
    foreach ($d in ($dirs | Select-Object -Unique)) {
        if (Test-DotnetDir $d) { return $d }
    }
    # 2) 兜底：执行 PATH dotnet 的 --list-runtimes，从输出方括号提取真实运行时根目录
    #    （PATH 里的可能是 Scoop/Chocolatey shim，本身不含运行时，但转发执行能暴露真实位置）
    if ($cmd) {
        try {
            $out = & $cmd.Source --list-runtimes 2>$null
            foreach ($line in $out) {
                if ($line -match "Microsoft\.WindowsDesktop\.App 8\.\d+\.\d+ \[(.+)\]") {
                    $root = Split-Path (Split-Path $Matches[1])
                    if (Test-DotnetDir $root) { return $root }
                }
            }
        } catch { }
    }
    return $null
}

$dotnetDir = Find-DotnetDir
if ($dotnetDir) {
    [Environment]::SetEnvironmentVariable("DOTNET_ROOT", $dotnetDir, "Machine")
    [Environment]::SetEnvironmentVariable("DOTNET_ROOT_X64", $dotnetDir, "Machine")
    $env:DOTNET_ROOT = $dotnetDir
    $env:DOTNET_ROOT_X64 = $dotnetDir
    Write-Step "已设置 DOTNET_ROOT=$dotnetDir" "OK"
} else {
    Write-Step "未探测到包含 .NET 8 运行时的 dotnet 目录，托盘/服务可能无法启动" "WARN"
}
$svcExists = (sc.exe query $svcName 2>$null | Out-String).Trim()
if (-not $svcExists -or $svcExists -match "1060") {
    sc.exe create $svcName binPath= "`"$svcExe`"" start= auto | Out-Null
    sc.exe description $svcName "EAMS 通知/告警接收服务" | Out-Null
}
sc.exe start $svcName | Out-Null

# ---- 托盘自启动 + 当次会话拉起 ----
Write-Step "注册托盘自启动 ..." "INFO"
if (-not (Test-Path $runKey)) { New-Item -Path $runKey -Force | Out-Null }
Set-ItemProperty -Path $runKey -Name "EAMS.NotifyAgent.Tray" -Value "`"$trayExe`""
Start-Process $trayExe

# ---- 验证 ----
Start-Sleep -Seconds 3
$state = (sc.exe query $svcName | Out-String)
if ($state -match "RUNNING") { Write-Step "服务运行中" "OK" } else { Write-Step "服务未运行（查事件查看器：应用程序，来源 EAMS.NotifyAgent）" "ERROR" }
Write-Step "完成。验证清单见 docs/notify/03-deployment.md 2.3（托盘图标 / 中间件注册日志 / 弹窗链路）" "OK"
