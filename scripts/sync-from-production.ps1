<#
.SYNOPSIS
    从生产数据库备份 → 传输到本地 → 恢复到本地开发环境
.DESCRIPTION
    一键同步生产库到本地开发环境：
      1. SSH 连接生产服务器 (lxc137, 192.168.101.37)
      2. pg_dump 全量备份生产数据库
      3. SCP 下载备份文件到本地
      4. 删除本地旧库 → 创建新库 → pg_restore 恢复
.PARAMETER Hostname
    生产服务器 IP，默认 192.168.101.37
.PARAMETER DbName
    数据库名，默认 eams2026
.PARAMETER DbPort
    PostgreSQL 端口，默认 5432
.PARAMETER SkipDownload
    跳过下载（仅本地恢复），需配合 -LocalDumpFile 指定已有备份文件
.PARAMETER SkipRestore
    跳过本地恢复（仅备份下载），备份文件保存在 backups/production/ 目录
.PARAMETER LocalDumpFile
    指定本地已有的 dump 文件路径（跳过备份+下载，仅恢复）
.PARAMETER AcceptHostKeys
    自动接受主机密钥（首次连接时用）
.PARAMETER BackupDir
    备份文件本地保存目录，默认 backups/production/
.EXAMPLE
    .\scripts\sync-from-production.ps1                          # 全流程：备份 → 下载 → 恢复
    .\scripts\sync-from-production.ps1 -SkipRestore             # 仅下载备份到本地，不恢复
    .\scripts\sync-from-production.ps1 -SkipDownload            # 仅恢复本地已有备份
    .\scripts\sync-from-production.ps1 -LocalDumpFile "backups/production/eams2026_20260630.dump"   # 从指定文件恢复
.NOTES
    依赖 PuTTY (plink.exe + pscp.exe) 和本地 pg_dump / pg_restore / psql。
    本地 PostgreSQL 工具路径默认使用 Scoop 安装路径，可按需修改 $LocalPgBin。
    生产库不做删除操作，仅通过 pg_dump 读取备份，安全只读。
#>

param(
    [string]$Hostname = "192.168.101.37",
    [string]$DbName = "eams2026",
    [int]$DbPort = 5432,
    [switch]$SkipDownload,
    [switch]$SkipRestore,
    [string]$LocalDumpFile = "",
    [switch]$AcceptHostKeys,
    [string]$BackupDir = ""
)

# ── 配置 ──
$Config = @{
    SshUser       = "root"
    RemoteBackup  = "/db/backups/eams"
    PuTTY_Url     = "https://the.earth.li/~sgtatham/putty/latest/w64/"
    LocalPgBin    = "D:\Scoop\apps\postgresql\current\bin"   # 本地 PostgreSQL 工具目录
    LocalAppUser  = "eams_user"                              # 程序端连接用户（恢复后对象属主）
    LocalAppsettings = Join-Path $PSScriptRoot "..\src\EAMS2026.Api\appsettings.json"   # 从中解析 eams_user 密码
}

# 默认备份目录
if (-not $BackupDir) {
    $ProjectRoot = Split-Path $PSScriptRoot -Parent
    $BackupDir = "$ProjectRoot\backups\production"
}

# ── 辅助函数 ──
function Write-Step {
    param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO="Cyan"; OK="Green"; WARN="Yellow"; ERROR="Red"; HEADER="Magenta" }
    $c = $colorMap[$Status]
    if (-not $c) { $c = "White" }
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
    } catch {
        Write-Step "下载失败: $_" "ERROR"
        exit 1
    }
}

function Get-SshPassword {
    $securePwd = Read-Host -Prompt "请输入 root@${Hostname} 的密码" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

function Test-LocalPgTool {
    param([string]$ToolName)
    $toolPath = "$($Config.LocalPgBin)\$ToolName.exe"
    if (Test-Path $toolPath) { return $toolPath }
    $sysPath = (Get-Command $ToolName -ErrorAction SilentlyContinue).Source
    if ($sysPath) { return $sysPath }
    return $null
}

# ── 入口 ──
Clear-Host
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host "  EAMS2026 — 从生产库同步到本地开发环境" -ForegroundColor Cyan
Write-Host "  生产服务器: ${Hostname}:${DbPort}" -ForegroundColor Cyan
Write-Host "  数据库:     ${DbName}" -ForegroundColor Cyan
Write-Host "  本地路径:   ${BackupDir}" -ForegroundColor Cyan
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host ""

# 创建本地备份目录
$null = New-Item -ItemType Directory -Path $BackupDir -Force -ErrorAction SilentlyContinue

# 时间戳
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$dumpFileName = "${DbName}_${timestamp}.dump"
$localDumpPath = "$BackupDir\$dumpFileName"

# ── 如果指定了 LocalDumpFile，直接使用它 ──
if ($LocalDumpFile) {
    if (-not (Test-Path $LocalDumpFile)) {
        Write-Step "指定的本地备份文件不存在: $LocalDumpFile" "ERROR"
        exit 1
    }
    Write-Step "使用指定的本地备份文件: $LocalDumpFile" "OK"
    $localDumpPath = $LocalDumpFile
}

# ════════════════════════════════════════════════════════
#  阶段一：从生产库备份并下载
# ════════════════════════════════════════════════════════
if (-not $SkipDownload -and -not $LocalDumpFile) {
    Write-Host ""
    Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta
    Write-Host "  阶段 1/3：连接生产服务器并备份数据库" -ForegroundColor Magenta
    Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta

    # 检查 PuTTY 工具
    $plink = Ensure-PuttyTool plink.exe plink.exe
    $pscp  = Ensure-PuttyTool pscp.exe  pscp.exe

    $sshOpts = @("-batch")
    if ($AcceptHostKeys) { $sshOpts += "-hostkey", "*" }
    $sshUser = $Config.SshUser

    # ---- 辅助函数（与 deploy-lxc137.ps1 一致） ----
    function Invoke-Ssh {
        param([string]$RemoteCommand)
        $fullArgs = $sshOpts + @("-ssh", "-l", $sshUser) + $pwdArg + @($Hostname, $RemoteCommand)
        & $plink @fullArgs 2>&1
    }

    function Invoke-Scp {
        param([string]$LocalPath, [string]$RemotePath)
        $fullArgs = $sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + @($LocalPath, "${Hostname}:${RemotePath}")
        & $pscp @fullArgs 2>&1
    }

    function Invoke-ScpDownload {
        param([string]$RemotePath, [string]$LocalPath)
        # pscp 下载: pscp [options] host:remote_path local_path
        $fullArgs = $sshOpts + @("-scp", "-l", $sshUser) + $pwdArg + @("${Hostname}:${RemotePath}", $LocalPath)
        & $pscp @fullArgs 2>&1
    }

    # 获取 SSH 密码
    $plainPwd = Get-SshPassword
    $pwdArg = @("-pw", $plainPwd)

    # 测试 SSH 连接
    Write-Step "测试 SSH 连接..." "INFO"
    $test = Invoke-Ssh "echo OK"
    $testStr = $test -join "`n"
    if ($testStr -match "^OK$") {
        Write-Step "连接成功" "OK"
    } elseif ($testStr -match "host key is not cached") {
        Write-Step "主机密钥未缓存，正在自动接受..." "WARN"
        $hostKey = $null
        # 尝试多种密钥指纹格式（与 deploy-lxc137.ps1 一致）
        if ($testStr -match "ssh-\S+\s+\d+\s+(SHA256:\S+)") {
            $hostKey = $Matches[1]
        } elseif ($testStr -match "SHA256:\S+") {
            $hostKey = $Matches[0]
        } elseif ($testStr -match "(ssh-\S+\s+\d+\s+\S+)") {
            $hostKey = $Matches[1]
        }
        if ($hostKey) {
            Write-Step "密钥指纹: $hostKey" "INFO"
            $sshOpts += "-hostkey", $hostKey
            $test = Invoke-Ssh "echo OK"
            if (($test -join "`n") -match "^OK$") {
                Write-Step "连接成功" "OK"
            } else {
                Write-Step "连接失败" "ERROR"
                Write-Host "plink 输出: $test" -ForegroundColor Red
                $plainPwd = $null; [System.GC]::Collect()
                exit 1
            }
        } else {
            Write-Step "无法提取密钥指纹，连接失败" "ERROR"
            Write-Host "plink 输出: $testStr" -ForegroundColor Red
            $plainPwd = $null; [System.GC]::Collect()
            exit 1
        }
    } else {
        Write-Step "连接失败" "ERROR"
        Write-Host "plink 输出: $testStr" -ForegroundColor Red
        $plainPwd = $null; [System.GC]::Collect()
        exit 1
    }

    # 创建远程备份目录（确保 postgres 用户可写）
    Invoke-Ssh "mkdir -p $($Config.RemoteBackup)" | Out-Null
    Invoke-Ssh "chown postgres:postgres $($Config.RemoteBackup)" | Out-Null

    # 生产库备份
    $remoteDump = "$($Config.RemoteBackup)/${dumpFileName}"
    Write-Step "生产库 pg_dump 备份中..." "INFO"
    $backupResult = Invoke-Ssh "sudo -u postgres pg_dump -F c -Z 6 $DbName -f $remoteDump 2>&1; echo ""EXIT:`$?"""
    if (($backupResult -join "`n") -match "EXIT:0") {
        Write-Step "生产库备份完成" "OK"
    } else {
        Write-Step "生产库备份失败" "ERROR"
        Write-Host "  pg_dump 输出: $backupResult" -ForegroundColor Red
        $plainPwd = $null; [System.GC]::Collect()
        exit 1
    }

    # 获取远程文件大小
    $remoteSizeResult = Invoke-Ssh "stat -c %s $remoteDump 2>/dev/null"
    $remoteSizeStr = ($remoteSizeResult -join " ").Trim()
    if ($remoteSizeStr -match '^\d+$') {
        $sizeMB = [math]::Round([double]$remoteSizeStr / 1MB, 2)
        Write-Step "远程备份文件大小: ${sizeMB} MB" "INFO"
    } else {
        Write-Step "远程备份文件大小: (未知)" "WARN"
    }

    # 下载备份到本地
    Write-Step "正在下载备份文件到本地..." "INFO"
    Write-Step "  $remoteDump → $localDumpPath" "INFO"
    $scpResult = Invoke-ScpDownload $remoteDump $localDumpPath
    if (-not $scpResult -and $LASTEXITCODE -eq 0) { $scpResult = "" }
    if (Test-Path $localDumpPath) {
        $localSize = (Get-Item $localDumpPath).Length
        Write-Step ("本地备份下载完成: {0:N2} MB" -f ($localSize / 1MB)) "OK"
    } else {
        Write-Step "备份文件下载失败: $scpResult" "ERROR"
        $plainPwd = $null; [System.GC]::Collect()
        exit 1
    }

    # 清理远程临时备份文件
    Write-Step "清理远程临时文件..." "INFO"
    Invoke-Ssh "rm -f $remoteDump" | Out-Null

    # 清除敏感信息
    $plainPwd = $null
    [System.GC]::Collect()

    Write-Step "备份下载完成: $localDumpPath" "OK"

} elseif ($LocalDumpFile) {
    Write-Step "阶段 1/3：跳过备份（使用本地文件: $LocalDumpFile）" "WARN"
} else {
    Write-Step "阶段 1/3：跳过备份（-SkipDownload）" "WARN"
}

# 如果仅下载，退出
if ($SkipRestore) {
    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host "  备份下载完成！" -ForegroundColor Green
    Write-Host "  文件: $localDumpPath" -ForegroundColor Green
    Write-Host ""
    Write-Host "  可通过以下命令手动恢复：" -ForegroundColor Yellow
    Write-Host ("    scripts\sync-from-production.ps1 -LocalDumpFile `"$localDumpPath`"") -ForegroundColor Gray
    Write-Host "==============================================" -ForegroundColor Green
    exit 0
}

# ════════════════════════════════════════════════════════
#  阶段二：检查本地环境
# ════════════════════════════════════════════════════════
Write-Host ""
Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta
Write-Host "  阶段 2/3：检查本地开发环境" -ForegroundColor Magenta
Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta

# 确认备份文件存在
if (-not (Test-Path $localDumpPath)) {
    Write-Step "备份文件不存在: $localDumpPath" "ERROR"
    exit 1
}

# 检查本地 PostgreSQL 工具
$pgRestore = Test-LocalPgTool "pg_restore"
$psql      = Test-LocalPgTool "psql"

if (-not $pgRestore) {
    Write-Step "本地未找到 pg_restore，请安装 PostgreSQL 客户端" "ERROR"
    Write-Step "Scoop: scoop install postgresql" "INFO"
    Write-Step "或设置 Config.LocalPgBin 为正确的 PostgreSQL bin 路径" "INFO"
    exit 1
}
if (-not $psql) {
    Write-Step "本地未找到 psql，请安装 PostgreSQL 客户端" "ERROR"
    exit 1
}

Write-Step "pg_restore: $pgRestore" "OK"
Write-Step "psql:       $psql" "OK"

# ════════════════════════════════════════════════════════
#  阶段三：恢复到本地开发数据库
# ════════════════════════════════════════════════════════
Write-Host ""
Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta
Write-Host "  阶段 3/3：恢复到本地开发数据库" -ForegroundColor Magenta
Write-Host "══════════════════════════════════════════════" -ForegroundColor Magenta

# 确认要恢复
Write-Host "  ⚠ 即将删除本地数据库 ${DbName} 并重建！" -ForegroundColor Red
Write-Host "  本地连接: Host=localhost;Port=${DbPort};Database=${DbName};Username=postgres" -ForegroundColor Yellow
Write-Host ""
$confirm = Read-Host -Prompt "  请输入 'YES' 确认恢复（其他任意键取消）"
if ($confirm -ne "YES") {
    Write-Step "用户取消恢复" "WARN"
    Write-Host ""
    Write-Host "备份文件保留在: $localDumpPath" -ForegroundColor Yellow
    Write-Host "可通过以下命令手动恢复:" -ForegroundColor Yellow
    Write-Host ("  pg_restore -h localhost -U postgres -d ${DbName} `"$localDumpPath`"") -ForegroundColor Gray
    exit 0
}

Write-Step "步骤 1/3：终止现有连接并删除本地数据库..." "HEADER"
Write-Step "正在终止数据库连接..." "INFO"
& $psql -h localhost -p $DbPort -U postgres -d postgres -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname='${DbName}' AND pid <> pg_backend_pid();" -o /dev/null -ErrorAction SilentlyContinue 2>&1 | Out-Null

# 删除旧库
Write-Step "正在删除旧数据库 ${DbName}..." "INFO"
$dropResult = & $psql -h localhost -p $DbPort -U postgres -d postgres -c "DROP DATABASE IF EXISTS ${DbName};" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "删除数据库失败: $dropResult" "ERROR"
    exit 1
}
Write-Step "旧数据库已删除" "OK"

Start-Sleep -Seconds 1

Write-Step "步骤 2/3：创建新数据库 ${DbName}..." "HEADER"
$createResult = & $psql -h localhost -p $DbPort -U postgres -d postgres -c "CREATE DATABASE ${DbName};" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "创建数据库失败: $createResult" "ERROR"
    exit 1
}
Start-Sleep -Seconds 1

# 验证数据库创建成功
$verifyResult = & $psql -h localhost -p $DbPort -U postgres -d $DbName -c "SELECT 1;" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "数据库创建验证失败: $verifyResult" "ERROR"
    exit 1
}
Write-Step "数据库创建成功" "OK"

# ── 保证本地 eams_user 角色存在（程序端连接用户，恢复后对象属主） ──
$appUser = $Config.LocalAppUser
$appUserPwd = $null
if (Test-Path $Config.LocalAppsettings) {
    try {
        $connStr = (Get-Content $Config.LocalAppsettings -Raw | ConvertFrom-Json).ConnectionStrings.DefaultConnection
        if ($connStr -match "Username=$appUser.*?Password=([^;]+)") { $appUserPwd = $Matches[1] }
    } catch { }
}
if (-not $appUserPwd) {
    Write-Step "未能从 appsettings.json 解析 $appUser 密码，请手动输入" "WARN"
    $securePwd = Read-Host -Prompt "请输入本地 $appUser 的密码" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    $appUserPwd = $cred.GetNetworkCredential().Password
}
$roleExists = ((& $psql -h localhost -p $DbPort -U postgres -d postgres -t -A -c "SELECT 1 FROM pg_roles WHERE rolname='$appUser';" 2>&1) -join "").Trim()
if ($roleExists -ne "1") {
    Write-Step "本地角色 $appUser 不存在，正在创建..." "INFO"
    $createRoleResult = & $psql -h localhost -p $DbPort -U postgres -d postgres -v ON_ERROR_STOP=1 -c "CREATE ROLE $appUser LOGIN PASSWORD '$appUserPwd';" 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Step "创建角色 $appUser 失败: $createRoleResult" "ERROR"
        exit 1
    }
    Write-Step "角色 $appUser 已创建" "OK"
} else {
    Write-Step "本地角色 $appUser 已存在" "OK"
}

# PostgreSQL 15+ 的 public schema 仅库主可写，恢复前必须先把库属主改为 eams_user，否则所有 CREATE 都会 permission denied
Write-Step "设置数据库属主为 $appUser（恢复前提）..." "INFO"
$ownerResult = & $psql -h localhost -p $DbPort -U postgres -d postgres -v ON_ERROR_STOP=1 -c "ALTER DATABASE ${DbName} OWNER TO $appUser;" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "设置数据库属主失败: $ownerResult" "ERROR"
    exit 1
}
$null = & $psql -h localhost -p $DbPort -U postgres -d $DbName -v ON_ERROR_STOP=1 -c "GRANT ALL ON SCHEMA public TO $appUser;" 2>&1
Write-Step "数据库属主已设为 $appUser" "OK"

Write-Step "步骤 3/3：从备份文件恢复..." "HEADER"
Write-Step "恢复中，请耐心等待..." "INFO"
# --no-owner 跳过 dump 里的 ALTER OWNER 语句，配合 --role 让所有对象直接以 eams_user 身份创建（需先已把库属主设为 eams_user）
$restoreResult = & $pgRestore -h localhost -p $DbPort -U postgres -d $DbName --role=$appUser --no-owner --no-acl -j 4 $localDumpPath 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Step "数据库恢复成功" "OK"
} else {
    # pg_restore 通常有很多非致命警告，检查是否真的有表（-A 避免 "(1 row)" 干扰，join 归一为数组/多行输出）
    $tableCount = ((& $psql -h localhost -p $DbPort -U postgres -d $DbName -t -A -c "SELECT count(*) FROM information_schema.tables WHERE table_schema='public';" 2>&1) -join "").Trim()
    if ($tableCount -match '^\d+$' -and [int]$tableCount -gt 0) {
        Write-Step "数据库恢复完成（有 ${tableCount} 张表，非致命警告已忽略）" "OK"
    } else {
        Write-Step "数据库恢复可能失败: $restoreResult" "ERROR"
        Write-Step "可尝试手动恢复：pg_restore -h localhost -U postgres -d ${DbName} `"$localDumpPath`"" "INFO"
        exit 1
    }
}

# 验证（库属主已在恢复前设为 eams_user，--no-owner + --role 保证对象属主一致）
Write-Step "正在验证本地数据库..." "HEADER"
$finalCount = ((& $psql -h localhost -p $DbPort -U postgres -d $DbName -t -A -c "SELECT count(*) FROM information_schema.tables WHERE table_schema='public';" 2>&1) -join "").Trim()
Write-Step "本地数据库 ${DbName} 包含 ${finalCount} 张表" "OK"
$ownerCount = ((& $psql -h localhost -p $DbPort -U postgres -d $DbName -t -A -c "SELECT count(*) FROM pg_tables WHERE schemaname='public' AND tableowner='$appUser';" 2>&1) -join "").Trim()
Write-Step "属主为 $appUser 的表: ${ownerCount}/${finalCount}" "INFO"
if ($ownerCount -ne $finalCount) {
    Write-Step "警告：存在非 $appUser 属主的表，请检查 pg_restore 输出" "WARN"
}

# ── 完成 ──
Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  同步完成！" -ForegroundColor Green
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  生产备份:  $localDumpPath" -ForegroundColor Gray
Write-Host "  生产大小:  $("{0:N2} MB" -f ((Get-Item $localDumpPath).Length / 1MB))" -ForegroundColor Gray
Write-Host "  本地表数:  ${finalCount}" -ForegroundColor Gray
Write-Host ""
Write-Host "  本地连接:  Host=localhost;Port=${DbPort};Database=${DbName}" -ForegroundColor Yellow
Write-Host "  备份保留:  ${localDumpPath}" -ForegroundColor Yellow
Write-Host "==============================================" -ForegroundColor Green
