<#
.SYNOPSIS
    Deploy EAMS.Notifier (通知/告警中间件) to lxc131 (192.168.101.31)
.DESCRIPTION
    Publish EAMS.Notifier -> backup remote -> deploy -> restart eams-notifier -> verify.
    前置（首次部署一次性）：
      1. lxc131 建 /var/www/eams/notifier 目录与 /etc/eams-notifier.env（含 Notifier__SharedToken 等，不进代码库）
      2. 安装 scripts/eams-notifier.service 到 /etc/systemd/system/
    设计文档: docs/01-developer/16-notify-framework-design.md 第 9 节
.EXAMPLE
    .\scripts\deploy-lxc131-notifier.ps1
.NOTES
    Requires PuTTY (plink.exe + pscp.exe), auto-download if missing.
    ⚠️ 本脚本必须保存为带 BOM 的 UTF-8（Windows PowerShell 5.1 对无 BOM ps1 按 GBK 解析会乱码）
#>

param(
    [string]$Hostname = "192.168.101.31",
    [string]$RemotePath = "/var/www/eams/notifier",
    [string]$ServiceName = "eams-notifier",
    [int]$ListenPort = 5116,
    [switch]$SkipVerify,
    [switch]$FirstTime,
    [string]$PgConnectionString = "",
    [string]$SharedToken = "",
    [string]$ListenHost = "*"
)

$Config = @{
    SshUser    = "root"
    BackupRoot = "/var/backups/eams"
}

function Write-Step { param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO="Cyan"; OK="Green"; WARN="Yellow"; ERROR="Red" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

function Ensure-PuttyTool {
    param([string]$ExeName, [string]$UrlSuffix)
    $localPath = Join-Path $PSScriptRoot $ExeName
    if (Test-Path $localPath) { return $localPath }
    $sysPath = (Get-Command $ExeName -ErrorAction SilentlyContinue).Source
    if ($sysPath) { return $ExeName }
    Write-Step "$ExeName not found, downloading..." "WARN"
    try {
        Invoke-WebRequest -Uri ("https://the.earth.li/~sgtatham/putty/latest/w64/" + $UrlSuffix) -OutFile $localPath -UseBasicParsing
        return $localPath
    } catch { Write-Step "Download failed: $_" "ERROR"; exit 1 }
}

# 1) 发布
Write-Step "Publishing EAMS.Notifier..." "INFO"
$dotnet = "D:\Scoop\apps\dotnet8-sdk\current\dotnet.exe"
$project = Join-Path $PSScriptRoot "..\src\EAMS.Notifier\EAMS.Notifier.csproj"
$publishDir = Join-Path $env:TEMP "eams-notifier-publish"
& $dotnet publish $project -c Release -o $publishDir --nologo -v q
if ($LASTEXITCODE -ne 0) { Write-Step "Publish failed" "ERROR"; exit 1 }
Write-Step "Published to $publishDir" "OK"

# 2) PuTTY 工具
$plink = Ensure-PuttyTool plink.exe plink.exe
$pscp  = Ensure-PuttyTool pscp.exe pscp.exe
$sshOpts = @("-batch")
$sshUser = $Config.SshUser

function Get-SshPassword {
    $securePwd = Read-Host -Prompt "Enter root@${Hostname} password" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

$plainPwd = Get-SshPassword
$pwdArg = @("-pw", $plainPwd)

function Invoke-Remote { param([string]$RemoteCommand)
    $fullArgs = $sshOpts + @("-ssh", "-l", $sshUser) + $pwdArg + @($Hostname, $RemoteCommand)
    & $plink @fullArgs 2>&1
}

# 测试连接 + 主机键自动接受（与 deploy-lxc131.ps1 相同模式：提取指纹加 -hostkey 重试）
Write-Step "Testing SSH connection..." "INFO"
$test = Invoke-Remote "echo OK"
$testStr = $test -join "`n"
if ($testStr -match "^OK$") {
    Write-Step "Connection OK" "OK"
} elseif ($testStr -match "host key is not cached") {
    Write-Step "Host key not cached, auto-accepting..." "WARN"
    $hostKey = $null
    if ($testStr -match "ssh-\S+\s+\d+\s+(SHA256:\S+)") { $hostKey = $Matches[1] }
    elseif ($testStr -match "SHA256:\S+") { $hostKey = $Matches[0] }
    if ($hostKey) {
        Write-Step "Key fingerprint: $hostKey" "INFO"
        $sshOpts += "-hostkey", $hostKey
        $test = Invoke-Remote "echo OK"
        if ($test -join "`n" -match "^OK$") { Write-Step "Connection OK" "OK" }
        else { Write-Step "Connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1 }
    } else {
        Write-Step "Cannot extract key fingerprint, connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1
    }
} else {
    Write-Step "Connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1
}

# 首次部署初始化（-FirstTime）：远端目录 + /etc/eams-notifier.env + systemd 单元（docs/notify/03-deployment.md 第 1 节）
if ($FirstTime) {
    if (-not $PgConnectionString -or -not $SharedToken) {
        Write-Step "FirstTime 需要提供 -PgConnectionString 与 -SharedToken" "ERROR"; exit 1
    }
    Write-Step "First-time init: creating dirs / env / systemd unit ..." "INFO"
    Invoke-Remote "mkdir -p $RemotePath $Config.BackupRoot" | Out-Null

    # env 本地生成（全 ASCII）→ pscp 上传 → chmod 600（凭据不出现在命令行）
    $envFile = Join-Path $env:TEMP "eams-notifier.env"
    @"
Notifier__ListenPort=$ListenPort
Notifier__ListenHost=$ListenHost
Notifier__SharedToken=$SharedToken
Notifier__PgConnectionString=$PgConnectionString
Pbx__Enabled=true
Pbx__TcpPort=8989
DispatchPoll__Enabled=true
DispatchPoll__DataSourceName=erp_u871_currentYear
DispatchPoll__AuxiliaryDatabase=ufdata_008
DispatchPoll__IntervalSeconds=30
"@ | Out-File -FilePath $envFile -Encoding ascii

    & $pscp ($sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + @($envFile, "${Hostname}:/etc/eams-notifier.env")) 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Step "env 上传失败" "ERROR"; exit 1 }
    Invoke-Remote "chmod 600 /etc/eams-notifier.env" | Out-Null
    Remove-Item $envFile -Force

    $svcLocal = Join-Path $PSScriptRoot "eams-notifier.service"
    & $pscp ($sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + @($svcLocal, "${Hostname}:/etc/systemd/system/eams-notifier.service")) 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Step "systemd 单元上传失败" "ERROR"; exit 1 }
    Invoke-Remote "systemctl daemon-reload; systemctl enable $ServiceName" | Out-Null
    Write-Step "First-time init done" "OK"
}

# 3) 远端备份
Write-Step "Backing up remote $RemotePath ..." "INFO"
Invoke-Remote ("if [ -d {0} ]; then tar czf {1}/notifier-`$(date +%Y%m%d_%H%M%S).tar.gz -C {0} . ; fi" -f $RemotePath, $Config.BackupRoot) | Out-Null

# 4) 停服 → 上传 → 启服
Write-Step "Stopping service $ServiceName ..." "INFO"
Invoke-Remote "systemctl stop $ServiceName 2>/dev/null; true" | Out-Null

Write-Step "Uploading files..." "INFO"
& $pscp ($sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + @("-r", ($publishDir + "\*"), "${Hostname}:$RemotePath/")) 2>&1 | Select-Object -Last 3
if ($LASTEXITCODE -ne 0) { Write-Step "Upload failed（见上方 pscp 输出）" "ERROR"; exit 1 }

Write-Step "Starting service $ServiceName ..." "INFO"
$boot = Invoke-Remote "systemctl daemon-reload; systemctl enable $ServiceName 2>/dev/null; systemctl restart $ServiceName; sleep 2; systemctl is-active $ServiceName"
Write-Step "Service status: $boot" "OK"
if ("$boot".Trim() -ne 'active') { Write-Step "Service did not reach active state（见上方输出）" "ERROR"; exit 1 }

# 5) 验证
if (-not $SkipVerify) {
    Write-Step "Verifying (journal last 10 lines)..." "INFO"
    Invoke-Remote "journalctl -u $ServiceName -n 10 --no-pager" | ForEach-Object { Write-Host $_ }
}

Write-Step "Deploy done. 端口 $ListenPort 需在防火墙放行（办公网段 TCP）。" "OK"
