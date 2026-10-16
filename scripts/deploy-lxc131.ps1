<#
.SYNOPSIS
    Deploy lxc131 (192.168.101.31) - .NET API
.DESCRIPTION
    Backup current API -> deploy new version -> restart service -> verify.
.PARAMETER PublishDir
    Publish directory, default publish/v0.8.26289.08010
.PARAMETER Host
    Target server IP, default 192.168.101.31
.PARAMETER ApiPath
    API deploy path, default /var/www/eams/api
.PARAMETER ServiceName
    systemd service name, default eams-api
.PARAMETER ApiPort
    API port, default 5106
.PARAMETER SkipVerify
    Skip health check verification
.PARAMETER AcceptHostKeys
    Auto-accept host keys
.EXAMPLE
    .\scripts\deploy-lxc131.ps1
    .\scripts\deploy-lxc131.ps1 -PublishDir "publish/v0.8.26289.08010"
.NOTES
    Requires PuTTY (plink.exe + pscp.exe), auto-download if missing.
#>

param(
    [string]$PublishDir = "D:\Codes\Projects\eams2026\publish\v0.8.26289.08010",
    [string]$Hostname = "192.168.101.31",
    [string]$ApiPath = "/var/www/eams/api",
    [string]$ServiceName = "eams-api",
    [int]$ApiPort = 5106,
    [switch]$SkipVerify,
    [switch]$AcceptHostKeys
)

$Config = @{
    SshUser      = "root"
    BackupRoot   = "/var/backups/eams"
    PuTTY_Url    = "https://the.earth.li/~sgtatham/putty/latest/w64/"
}

function Write-Step { param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO="Cyan"; OK="Green"; WARN="Yellow"; ERROR="Red"; HEADER="Magenta" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

function Ensure-PuttyTool {
    param([string]$ExeName, [string]$UrlSuffix)
    $localPath = Join-Path $PSScriptRoot $ExeName
    if (Test-Path $localPath) { return $localPath }
    $sysPath = (Get-Command $ExeName -ErrorAction SilentlyContinue).Source
    if ($sysPath) { return $ExeName }
    Write-Step "$ExeName not found, downloading from official site..." "WARN"
    try {
        Invoke-WebRequest -Uri ($Config.PuTTY_Url + $UrlSuffix) -OutFile $localPath -UseBasicParsing
        Write-Step "Downloaded: $localPath" "OK"
        return $localPath
    } catch { Write-Step "Download failed: $_" "ERROR"; exit 1 }
}

function Get-SshPassword {
    $securePwd = Read-Host -Prompt "Enter root@${Hostname} password" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

# Auto-detect latest publish directory
if (-not $PSBoundParameters.ContainsKey('PublishDir')) {
    $publishRoot = Join-Path (Split-Path $PSScriptRoot -Parent) "publish"
    if (Test-Path $publishRoot) {
        $latest = Get-ChildItem $publishRoot -Directory | Where-Object { $_.Name -match '^v' } | Sort-Object Name -Descending | Select-Object -First 1
        if ($latest) { $PublishDir = "publish/$($latest.Name)" }
    }
}

# --- Entry ---
Clear-Host
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  EAMS2026 - Deploy lxc131 (.NET API)" -ForegroundColor Cyan
Write-Host "  Target: ${Hostname}:${ApiPort}" -ForegroundColor Cyan
Write-Host "  Path:   $ApiPath" -ForegroundColor Cyan
Write-Host "  Pkg:    $PublishDir" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Test-Path "$PublishDir/api")) { Write-Step "Publish dir not found: $PublishDir/api" "ERROR"; exit 1 }

$plink = Ensure-PuttyTool plink.exe plink.exe
$pscp  = Ensure-PuttyTool pscp.exe  pscp.exe
$sshOpts = @("-batch")
if ($AcceptHostKeys) { $sshOpts += "-hostkey", "*" }
$sshUser = $Config.SshUser

function Invoke-Ssh {
    param([string]$RemoteCommand)
    $fullArgs = $sshOpts + @("-ssh", "-l", $sshUser) + $pwdArg + @($Hostname, $RemoteCommand)
    & $plink @fullArgs 2>&1
}

function Invoke-Scp {
    param([string]$LocalPath, [string]$RemotePath, [switch]$Recurse)
    $extra = @()
    if ($Recurse) { $extra += "-r" }
    $fullArgs = $sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + $extra + @($LocalPath, "${Hostname}:${RemotePath}")
    & $pscp @fullArgs 2>&1
}

# --- Password ---
$plainPwd = Get-SshPassword
$pwdArg = @("-pw", $plainPwd)

# Test connection + auto-accept host key
Write-Step "Testing SSH connection..." "INFO"
$test = Invoke-Ssh "echo OK"
$testStr = $test -join "`n"
if ($testStr -match "^OK$") {
    Write-Step "Connection OK" "OK"
} elseif ($testStr -match "host key is not cached") {
    Write-Step "Host key not cached, auto-accepting..." "WARN"
    $hostKey = $null
    if ($testStr -match "ssh-\S+\s+\d+\s+(SHA256:\S+)") { $hostKey = $Matches[1] }
    elseif ($testStr -match "SHA256:\S+") { $hostKey = $Matches[0] }
    elseif ($testStr -match "(ssh-\S+\s+\d+\s+\S+)") { $hostKey = $Matches[1] }
    if ($hostKey) {
        Write-Step "Key fingerprint: $hostKey" "INFO"
        $sshOpts += "-hostkey", $hostKey
        $test = Invoke-Ssh "echo OK"
        if ($test -join "`n" -match "^OK$") { Write-Step "Connection OK" "OK" }
        else { Write-Step "Connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1 }
    } else {
        Write-Step "Cannot extract key fingerprint, connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1
    }
} else {
    Write-Step "Connection failed" "ERROR"; Write-Host "plink output: $test" -ForegroundColor Red; exit 1
}

# --- Step 1: Backup + create target dir (combined) ---
$backupSuffix = (Get-Date -Format "yyyyMMdd_HHmmss")
$backupDir = "$($Config.BackupRoot)/api_$backupSuffix"

# 方案 A（DB-PGDUMP 重构）：数据库备份/恢复由 PG 所在 LXC（lxc137）通过 SSH 远程执行（Backup:SshHost 配置），
# lxc131 无需安装 postgresql-client。部署仅提示 SSH 配置要求，不安装任何客户端。
Write-Step "Step 0/5: Check backup remote mode config (方案 A)" "HEADER"
if ($null -ne $env:EAMS_BACKUP_SSH_HOST -or $null -ne $env:EAMS_BACKUP_SSH_KEY) {
    Write-Step "已配置 Backup:SshHost（lxc137 远程执行备份）——需确保 lxc131 → lxc137 SSH 免密可用" "OK"
} else {
    Write-Step "未配置 Backup:SshHost：数据库备份将按本地模式执行（需本机 pg_dump）；生产建议配置 lxc137 远程模式" "WARN"
}

Write-Step "Step 1/5: Backup current API + prepare target dir" "HEADER"
$setupResult = Invoke-Ssh @"
mkdir -p $($Config.BackupRoot)
if [ -d $ApiPath ]; then
  cp -r $ApiPath $backupDir && echo 'BACKUP_OK'
else
  echo 'NO_EXIST'
fi
mkdir -p $ApiPath/logs && echo 'DIR_OK'
"@
$setupLines = $setupResult -join "`n"
if ($setupLines -match "BACKUP_OK") { Write-Step "Backup done → $backupDir" "OK" }
elseif ($setupLines -match "NO_EXIST") { Write-Step "Remote dir not exist, skip backup" "WARN" }

# --- Step 2: Transfer files (preserve production config) ---
Write-Step "Step 2/5: Transfer API files (preserving production config)" "HEADER"

# Backup production appsettings.json before overwriting (合并检测+备份为一次 SSH)
$hasProdCfg = Invoke-Ssh @"
if [ -f $ApiPath/appsettings.json ]; then
  cp $ApiPath/appsettings.json /tmp/appsettings.json.prod.bak && echo 'HAS_CFG'
else
  echo 'NO_CFG'
fi
"@

$hasCfgLine = ($hasProdCfg -join "`n")
$hasCfg = $hasCfgLine -match "HAS_CFG"

Invoke-Scp -Recurse "$PublishDir/api/*" "$ApiPath/"
if ($LASTEXITCODE -ne 0) {
    if ($hasCfg) { Invoke-Ssh "cp /tmp/appsettings.json.prod.bak $ApiPath/appsettings.json 2>/dev/null" | Out-Null }
    Write-Step "Transfer failed" "ERROR"; exit 1
}

# Restore production config + remove dev config (合并为一次 SSH)
if ($hasCfg) {
    $restoreResult = Invoke-Ssh @"
cp /tmp/appsettings.json.prod.bak $ApiPath/appsettings.json && rm -f /tmp/appsettings.json.prod.bak && rm -f $ApiPath/appsettings.Development.json && echo 'RESTORE_OK'
"@
    Write-Step "Production appsettings.json restored" "OK"
} else {
    Invoke-Ssh "rm -f $ApiPath/appsettings.Development.json" | Out-Null
    Write-Step "No existing appsettings.json found, using packaged version" "WARN"
}

Write-Step "Files transferred (backup kept at $backupDir)" "OK"

# --- Step 4: Configure systemd and restart ---
Write-Step "Step 4/5: Configure systemd service and restart" "HEADER"
$svcContent = @"
[Unit]
Description=EAMS2026 API Server
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=$ApiPath
ExecStart=/usr/bin/dotnet $ApiPath/EAMS2026.Api.dll
Restart=always
RestartSec=10
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=ASPNETCORE_URLS=http://0.0.0.0:${ApiPort}
# DB-ENVF 修复：部署会整体覆盖本 unit 文件，EnvironmentFile 必须写进模板，
# 否则部署后 Backup__SshHost 等环境变量丢失（备份退回本地模式报"未找到 pg_dump"）。
# DB-ENVF v3：统一用 /etc/eams-api.env（与服务名 eams-api 一致，生产已按此命名）；
# 注意勿用 eams2026-api.env——文件名不统一曾致 "Failed to load environment files" 启动失败。
EnvironmentFile=/etc/eams-api.env
StandardOutput=journal
StandardError=journal
SyslogIdentifier=eams-api
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
"@
$svcTemp = [System.IO.Path]::GetTempFileName()
$svcContent | Out-File $svcTemp -Encoding ASCII
Invoke-Scp $svcTemp "/etc/systemd/system/${ServiceName}.service"
Remove-Item $svcTemp -Force
$remoteCmd = "systemctl daemon-reload; systemctl enable " + $ServiceName + "; systemctl restart " + $ServiceName
Invoke-Ssh $remoteCmd | Out-Null

# --- Step 4+5: Verify service + port (combined retry loop) ---
if (-not $SkipVerify) {
    Write-Step "Step 4/5: Verify service is running and port ${ApiPort} is listening" "HEADER"
    $maxRetries = 8
    $verified = $false
    for ($i = 1; $i -le $maxRetries; $i++) {
        $checkResult = Invoke-Ssh ("if systemctl is-active " + $ServiceName + " >/dev/null 2>&1; then echo 'SVC_ACTIVE'; ss -tlnp 2>/dev/null | grep -q ':" + $ApiPort + " ' && echo 'PORT_OK' || echo 'PORT_PENDING'; else echo 'SVC_PENDING'; fi")
        $checkLines = $checkResult -join "`n"
        $svcOk = $checkLines -match "SVC_ACTIVE"
        $portOk = $checkLines -match "PORT_OK"
        if ($svcOk -and $portOk) {
            Write-Step "  Service running" "OK"
            Write-Step "  API listening on port ${ApiPort}" "OK"
            $verified = $true
            break
        }
        if ($i -lt $maxRetries) { Start-Sleep -Milliseconds 1000 }
    }
    if (-not $verified) { Write-Step "  Service status: check manually (journalctl -u ${ServiceName})" "WARN" }
}

# --- Done ---
Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  lxc131 deploy complete" -ForegroundColor Green
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  Logs:    journalctl -u ${ServiceName} -f" -ForegroundColor Gray
Write-Host "  Restart: systemctl restart ${ServiceName}" -ForegroundColor Gray
Write-Host "  Rollback: restore from backup" -ForegroundColor Yellow
Write-Host "           rm -rf $ApiPath/*; cp -r ${backupDir}/* $ApiPath/; systemctl restart ${ServiceName}" -ForegroundColor Yellow
Write-Host "  Backup:  ${backupDir}/" -ForegroundColor Gray
Write-Host "==============================================" -ForegroundColor Green

$plainPwd = $null; [System.GC]::Collect()
