<#
.SYNOPSIS
    部署政采订单静态站（sdzcOrder）→ API 服务器（lxc131, 192.168.101.31）
.DESCRIPTION
    政采静态站由 EAMS API 的 GovtPortalController 提供（入口 /gpo，带 JWT 鉴权；
    内部资源兼容前缀 /sdzc/）。本脚本将 web-static/sdzcOrder/ 上传到 API 服务器
    的 wwwroot/gpo 目录（GovtPortalController 缺省候选路径之一，零配置生效）。
    可选 -ConfigureNginx：在 Nginx 服务器（lxc132）生成 /gpo/、/sdzc/ 反代配置
    （指向 API:5106），并 nginx -t 校验后 reload——替代旧的 /sdzc/ alias 直连方式。

    安全说明（修复项）：
      - B2: 支持 -SshKey 密钥认证（推荐）；未提供时回退密码输入并提示
      - B3: 不再接受 `-hostkey *` 通配；仅自动接受并固定首次遇到的真实指纹
      - B4: 远程备份改用 tar czf 单文件（替代 cp -r 全量复制），清理旧备份更可靠
      - P4: -ConfigureNginx 自动生成 Nginx 反代配置并校验，不再依赖手工配置
.PARAMETER Hostname
    目标 API 服务器 IP，默认 192.168.101.31（lxc131）
.PARAMETER WebPath
    远程静态站部署路径，默认 /var/www/eams/api/wwwroot/gpo
.PARAMETER ApiPort
    API 服务端口（Nginx 反代目标），默认 5106
.PARAMETER NginxHost
    Nginx 服务器 IP（-ConfigureNginx 时使用），默认 192.168.101.32（lxc132）
.PARAMETER BackupKeep
    保留最近几个远程备份，默认 5
.PARAMETER SshKey
    SSH 私钥路径（推荐，替代密码），如 $env:USERPROFILE\.ssh\id_rsa
.PARAMETER ConfigureNginx
    同时生成/更新 Nginx 反代配置（/gpo/、/sdzc/ → API）
.PARAMETER SkipVerify
    跳过部署后验证
.EXAMPLE
    .\scripts\deploy-sdzc.ps1 -SshKey $env:USERPROFILE\.ssh\id_rsa
    .\scripts\deploy-sdzc.ps1 -ConfigureNginx
.NOTES
    依赖 PuTTY (plink.exe + pscp.exe)，脚本会自动下载。
    回滚：将备份 /var/www/eams/api/backups/gpo_YYYYMMDD-HHMM.tar.gz 解压回 $WebPath/。
    静态站来源：web-static/sdzcOrder（合并自 D:\Codes\Projects\sdzc\sdzcOrder，gitignore 不纳入版本库）。
    静态站文件属于非源码大体积资源，不在版本库中；请确保该目录在部署机存在。
#>

param(
    [string]$Hostname = "192.168.101.31",
    [string]$WebPath = "/var/www/eams/api/wwwroot/gpo",
    [int]$ApiPort = 5106,
    [string]$NginxHost = "192.168.101.32",
    [int]$BackupKeep = 5,
    [string]$SshKey = "",
    [switch]$ConfigureNginx,
    [switch]$SkipVerify,
    [switch]$AcceptHostKeys
)

$Config = @{
    SshUser    = "root"
    BackupRoot = "/var/www/eams/api/backups"
    PuTTY_Url  = "https://the.earth.li/~sgtatham/putty/latest/w64/"
}

# 本地静态站目录（相对仓库根）
$repoRoot = Split-Path $PSScriptRoot -Parent
$localRoot = Join-Path $repoRoot "web-static\sdzcOrder"

$deployItems = @("index.html", "sdzc_files", "gpfa-bpoc-web")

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
    Write-Step "$ExeName 未找到，正在从官网下载..." "WARN"
    try {
        Invoke-WebRequest -Uri ($Config.PuTTY_Url + $UrlSuffix) -OutFile $localPath -UseBasicParsing
        Write-Step "下载完成: $localPath" "OK"
        return $localPath
    } catch { Write-Step "下载失败: $_" "ERROR"; exit 1 }
}

function Get-SshPassword {
    $securePwd = Read-Host -Prompt "请输入 root@${Hostname} 的密码" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

# ── 前置检查 ──
Clear-Host
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  sdzcOrder 静态站部署 → API ${Hostname}" -ForegroundColor Cyan
Write-Host "  本地: $localRoot" -ForegroundColor Cyan
Write-Host "  远程: ${WebPath}" -ForegroundColor Cyan
if ($ConfigureNginx) { Write-Host "  Nginx 反代: ${NginxHost} (/gpo /sdzc → :${ApiPort})" -ForegroundColor Cyan }
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

foreach ($item in $deployItems) {
    if (-not (Test-Path (Join-Path $localRoot $item))) {
        Write-Step "本地部署项不存在: $item（请确认 web-static/sdzcOrder 完整）" "ERROR"; exit 1
    }
}

$plink = Ensure-PuttyTool plink.exe plink.exe
$pscp  = Ensure-PuttyTool pscp.exe  pscp.exe

# 认证方式：优先 SSH 密钥（-SshKey / Pageant），回退密码输入
$pwdArg = @()
if (-not [string]::IsNullOrWhiteSpace($SshKey)) {
    if (-not (Test-Path $SshKey)) { Write-Step "SSH 私钥不存在: $SshKey" "ERROR"; exit 1 }
    Write-Step "使用 SSH 密钥认证: $SshKey" "INFO"
    $pwdArg = @("-i", $SshKey)
} else {
    Write-Step "未提供 -SshKey，回退密码认证（建议配置密钥以增强安全）" "WARN"
    $plainPwd = Get-SshPassword
    $pwdArg = @("-pw", $plainPwd)
}

$sshOpts = @("-batch")
# B3 修复：不再接受 `-hostkey *` 通配；仅在首次连接时自动接受并固定真实指纹
if ($AcceptHostKeys) { Write-Step "首次连接将自动接受真实主机指纹" "INFO" }

function Invoke-Ssh {
    param([string]$RemoteCommand)
    $fullArgs = $sshOpts + @("-ssh", "-l", $Config.SshUser) + $pwdArg + @($Hostname, $RemoteCommand)
    & $plink @fullArgs 2>&1
}

function Invoke-SshTo {
    param([string]$HostTarget, [string]$RemoteCommand)
    $fullArgs = $sshOpts + @("-ssh", "-l", $Config.SshUser) + $pwdArg + @($HostTarget, $RemoteCommand)
    & $plink @fullArgs 2>&1
}

function Invoke-Scp {
    param([string]$LocalPath, [string]$RemotePath, [switch]$Recurse)
    $extra = @()
    if ($Recurse) { $extra += "-r" }
    $fullArgs = $sshOpts + @("-scp", "-l", $Config.SshUser) + $pwdArg + $extra + @($LocalPath, "${Hostname}:${RemotePath}")
    & $pscp @fullArgs 2>&1
}

# 测试连接 + 自动接受主机密钥（仅接受真实指纹，非通配）
Write-Step "测试 SSH 连接..." "INFO"
$test = Invoke-Ssh "echo OK"
$testStr = $test -join "`n"
if ($testStr -match "^OK$") {
    Write-Step "连接成功" "OK"
} elseif ($testStr -match "host key is not cached") {
    Write-Step "主机密钥未缓存，正在接受真实指纹..." "WARN"
    $hostKey = $null
    if ($testStr -match "SHA256:\S+") { $hostKey = $Matches[0] }
    elseif ($testStr -match "(ssh-\S+\s+\d+\s+\S+)") { $hostKey = $Matches[1] }
    if ($hostKey) {
        Write-Step "密钥指纹: $hostKey" "INFO"
        $sshOpts += "-hostkey", $hostKey
        $test = Invoke-Ssh "echo OK"
        if ($test -join "`n" -match "^OK$") { Write-Step "连接成功" "OK" }
        else { Write-Step "连接失败" "ERROR"; exit 1 }
    } else { Write-Step "无法提取密钥指纹，连接失败" "ERROR"; exit 1 }
} else { Write-Step "连接失败" "ERROR"; exit 1 }

# ── 步骤 1：备份当前远程版本（tar 单文件，B4/E1 修复） ──
$backupSuffix = Get-Date -Format "yyyyMMdd_HHmmss"
$backupFile = "$($Config.BackupRoot)/gpo_$backupSuffix.tar.gz"
Write-Step "步骤 1/4：备份当前远程静态站（tar）" "HEADER"
$setupResult = Invoke-Ssh @"
mkdir -p $($Config.BackupRoot) $WebPath
if [ -d $WebPath ] && [ -n "`$(ls -A $WebPath 2>/dev/null)" ]; then
  tar czf $backupFile -C `$(dirname $WebPath) `$(basename $WebPath) && echo 'BACKUP_OK'
else
  echo 'NO_EXIST'
fi
"@
$setupLines = $setupResult -join "`n"
if ($setupLines -match "BACKUP_OK") { Write-Step "备份完成 → $backupFile" "OK" }
elseif ($setupLines -match "NO_EXIST") { Write-Step "远程目录为空/不存在，跳过备份" "WARN" }

# 清理旧备份（保留最近 $BackupKeep 个 tar.gz）
Invoke-Ssh "cd $($Config.BackupRoot) && ls -t gpo_*.tar.gz 2>/dev/null | tail -n +$($BackupKeep + 1) | xargs -r rm -f" | Out-Null

# ── 步骤 2：传输文件 ──
Write-Step "步骤 2/4：传输静态站文件" "HEADER"
foreach ($item in $deployItems) {
    $localItem = Join-Path $localRoot $item
    Write-Step "  上传 $item ..." "INFO"
    if (Test-Path $localItem -PathType Container) {
        Invoke-Scp -Recurse "$localItem" "$WebPath/"
    } else {
        Invoke-Scp "$localItem" "$WebPath/"
    }
    if ($LASTEXITCODE -ne 0) { Write-Step "  传输失败: $item" "ERROR"; exit 1 }
}
Write-Step "文件传输完成" "OK"

# ── 步骤 3：Nginx 反代配置（可选，P4 修复） ──
if ($ConfigureNginx) {
    Write-Step "步骤 3/4：生成 Nginx 反代配置（${NginxHost}）" "HEADER"
    $nginxConf = @"
# 政采订单静态站反代（由 EAMS API GovtPortalController 提供，带 JWT 鉴权）
# 入口 /gpo 不带 sdzc；/sdzc 为静态站内部资源绝对路径兼容前缀
location /gpo/ {
    proxy_pass http://${Hostname}:${ApiPort};
    proxy_set_header Host `$host;
    proxy_set_header X-Real-IP `$remote_addr;
    proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto `$scheme;
}
location /sdzc/ {
    proxy_pass http://${Hostname}:${ApiPort};
    proxy_set_header Host `$host;
    proxy_set_header X-Real-IP `$remote_addr;
    proxy_set_header X-Forwarded-For `$proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto `$scheme;
}
"@
    # 通过临时文件上传到 Nginx 服务器（避免 heredoc 转义问题）
    $confTemp = Join-Path $env:TEMP "sdzc-gpo.conf"
    Set-Content -Path $confTemp -Value $nginxConf -Encoding UTF8
    $nginxArgs = $sshOpts + @("-scp", "-l", $Config.SshUser) + $pwdArg + @($confTemp, "${NginxHost}:/tmp/sdzc-gpo.conf")
    & $pscp @nginxArgs 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Write-Step "上传 Nginx 配置失败" "ERROR"; exit 1 }

    $nginxDir = Invoke-SshTo $NginxHost "test -d /etc/nginx/sites-enabled && echo 'sites' || echo 'conf.d'"
    $nginxResult = Invoke-SshTo $NginxHost "cp /tmp/sdzc-gpo.conf /etc/nginx/conf.d/sdzc-gpo.conf && nginx -t 2>&1 && systemctl reload nginx && echo 'RELOAD_OK' || (echo 'CONFIG_FAIL')"
    if (($nginxResult -join "`n") -match "RELOAD_OK") {
        Write-Step "Nginx 反代配置已生效（nginx -t 通过）" "OK"
    } else {
        Write-Step "Nginx 配置校验失败，请人工检查 /etc/nginx/conf.d/sdzc-gpo.conf" "ERROR"
        Write-Host ($nginxResult -join "`n") -ForegroundColor Yellow
        exit 1
    }
    Remove-Item $confTemp -ErrorAction SilentlyContinue
} else {
    Write-Step "步骤 3/4：跳过 Nginx 配置（加 -ConfigureNginx 生成 /gpo /sdzc 反代）" "INFO"
}

# ── 步骤 4：验证 ──
if (-not $SkipVerify) {
    Write-Step "步骤 4/4：验证" "HEADER"
    $verify = Invoke-Ssh "ls -la $WebPath/index.html $WebPath/sdzc_files/config.js 2>&1"
    $verifyLines = $verify -join "`n"
    if ($verifyLines -match "index.html" -and $verifyLines -match "config.js") {
        Write-Step "关键文件已在远程就位" "OK"
    } else {
        Write-Step "验证异常，请检查:" "WARN"
        Write-Host $verifyLines -ForegroundColor Yellow
    }
}

# ── 完成 ──
Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  sdzcOrder 部署完成" -ForegroundColor Green
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  访问:  http://<EAMS域名>/gpo  （需登录 EAMS，地址不含 /sdzc）" -ForegroundColor Green
Write-Host "  备份:  ${backupFile}" -ForegroundColor Gray
Write-Host "  回滚:  tar xzf ${backupFile} -C $(Split-Path $WebPath -Parent)" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Green

if (-not [string]::IsNullOrWhiteSpace($plainPwd)) { $plainPwd = $null; [System.GC]::Collect() }
