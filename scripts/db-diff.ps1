<#
.SYNOPSIS
    EAMS2026 数据库差异对比与增量更新 — 对比开发环境和生产环境数据库，仅应用差异
.DESCRIPTION
    从开发库和生产库分别导出 schema-only dump，使用 migra 对比生成差异 DDL，
    经人工确认后应用到生产库。不删除生产数据库，仅执行 CREATE/ALTER/DROP 语句。
    默认阻止 DROP 操作，需 -AllowDrops 参数授权。
    可选 -SyncData 参数同步开发库新增数据行到生产库。

    流程：
      1. 导出开发库 schema  → dev_schema.sql
      2. 导出生产库 schema  → prod_schema.sql
      3. migra 对比        → diff.sql
      4. 显示变更报告，人工确认
      5. (可选) 同步数据行  → data.sql
      6. 应用差异到生产库

.PARAMETER DevHost
    开发库主机，默认 localhost
.PARAMETER DevDbName
    开发库名称，默认 eams2026
.PARAMETER DevDbUser
    开发库用户，默认 postgres
.PARAMETER DevDbPort
    开发库端口，默认 5432
.PARAMETER ProdHost
    生产库主机，默认 192.168.101.37
.PARAMETER ProdDbName
    生产库名称，默认 eams2026
.PARAMETER ProdDbUser
    生产库用户，默认 eams_user
.PARAMETER ProdDbPort
    生产库端口，默认 5432
.PARAMETER ProdSshUser
    生产服务器 SSH 用户，默认 root
.PARAMETER DiffOnly
    仅生成差异文件，不应用到生产库
.PARAMETER AutoApply
    跳过人工确认，自动应用差异（危险操作，慎用）
.PARAMETER OutputDir
    差异文件输出目录，默认 scripts/db-diff-output/
.PARAMETER AcceptHostKeys
    自动接受 SSH 主机密钥
.PARAMETER AllowDrops
    允许在差异 SQL 中包含 DROP TABLE/COLUMN/FUNCTION 等破坏性操作
.PARAMETER SyncData
    同步开发库新增数据行到生产库（使用 INSERT ON CONFLICT DO NOTHING）
.EXAMPLE
    .\scripts\db-diff.ps1
    .\scripts\db-diff.ps1 -DiffOnly
    .\scripts\db-diff.ps1 -DevDbName eams2026_dev -ProdDbName eams2026
    .\scripts\db-diff.ps1 -SyncData
    .\scripts\db-diff.ps1 -AllowDrops -SyncData
.NOTES
    依赖：PuTTY (plink.exe), PostgreSQL (pg_dump.exe), Python + migra (+ psycopg2)
    migra 首次运行会自动通过 pip 安装（含 psycopg2-binary）。
#>

param(
    [string]$DevHost     = "localhost",
    [string]$DevDbName   = "eams2026",
    [string]$DevDbUser   = "postgres",
    [int]$DevDbPort      = 5432,

    [string]$ProdHost    = "192.168.101.37",
    [string]$ProdDbName  = "eams2026",
    [string]$ProdDbUser  = "eams_user",
    [int]$ProdDbPort     = 5432,
    [string]$ProdSshUser = "root",

    [switch]$DiffOnly,
    [switch]$AutoApply,
    [switch]$AllowDrops,
    [switch]$SyncData,
    [string]$OutputDir   = "",
    [switch]$AcceptHostKeys
)

# ================================================================
#  路径配置
# ================================================================
$ScriptDir  = $PSScriptRoot
if (-not $ScriptDir) { $ScriptDir = "." }
$RepoRoot   = Split-Path $ScriptDir -Parent

if (-not $OutputDir) {
    $OutputDir = Join-Path $ScriptDir "db-diff-output"
}

$PgDump     = "D:\Scoop\apps\postgresql\current\bin\pg_dump.exe"
$PgBin      = "D:\Scoop\apps\postgresql\current\bin"

# migra 配置
$MigraCmd     = "migra"

# PuTTY
$PuTTY_Url = "https://the.earth.li/~sgtatham/putty/latest/w64/"

# 时间戳
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

# ================================================================
#  辅助函数
# ================================================================
function Write-Step { param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO="Cyan"; OK="Green"; WARN="Yellow"; ERROR="Red"; HEADER="Magenta" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

function Ensure-PuttyTool {
    param([string]$ExeName, [string]$UrlSuffix)
    $localPath = Join-Path $ScriptDir $ExeName
    if (Test-Path $localPath) { return $localPath }
    $sysPath = (Get-Command $ExeName -ErrorAction SilentlyContinue).Source
    if ($sysPath) { return $ExeName }
    Write-Step "$ExeName 未找到，正在从官网下载..." "WARN"
    try {
        Invoke-WebRequest -Uri ($PuTTY_Url + $UrlSuffix) -OutFile $localPath -UseBasicParsing
        Write-Step "下载完成: $localPath" "OK"
        return $localPath
    } catch { Write-Step "下载失败: $_" "ERROR"; exit 1 }
}

function Get-SshPassword {
    param([string]$TargetHost)
    $securePwd = Read-Host -Prompt "请输入 ${ProdSshUser}@${TargetHost} 的密码" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

function Get-PgPassword {
    param([string]$TargetHost, [string]$DbUser)
    $securePwd = Read-Host -Prompt "请输入 PostgreSQL 用户 ${DbUser}@${TargetHost} 的密码" -AsSecureString
    $cred = New-Object System.Management.Automation.PSCredential("user", $securePwd)
    return $cred.GetNetworkCredential().Password
}

# ================================================================
#  入口
# ================================================================
Clear-Host
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  EAMS2026 — 数据库差异对比与增量更新" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  开发库: ${DevHost}:${DevDbPort}/${DevDbName} (${DevDbUser})" -ForegroundColor Gray
Write-Host "  生产库: ${ProdHost}:${ProdDbPort}/${ProdDbName} (${ProdDbUser})" -ForegroundColor Gray
Write-Host "  输出:   $OutputDir" -ForegroundColor Gray
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# ================================================================
#  步骤 0：准备环境
# ================================================================
Write-Step "步骤 0/6：准备环境" "HEADER"

# 创建输出目录
if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

# 检查 pg_dump
if (-not (Test-Path $PgDump)) {
    Write-Step "pg_dump 未找到: $PgDump" "ERROR"
    Write-Step "请确认 PostgreSQL 已安装到 D:\Scoop\apps\postgresql\current" "ERROR"
    exit 1
}
Write-Step "pg_dump 就绪" "OK"

# 检查/安装 migra (PostgreSQL schema diff 工具)
try {
    $migraPath = (Get-Command $MigraCmd -ErrorAction Stop).Source
    Write-Step "migra 就绪: $migraPath" "OK"
} catch {
    Write-Step "migra 未安装，正在通过 pip 安装..." "WARN"
    try {
        $pipResult = & pip install migradiff psycopg2-binary 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Step "migra 安装完成" "OK"
        } else {
            throw "pip install 失败 (exit: $LASTEXITCODE)`n$pipResult"
        }
    } catch {
        Write-Step "migra 安装失败: $_" "ERROR"
        Write-Step "请手动安装: pip install migradiff" "WARN"
        exit 1
    }
}

# 准备 SSH 工具（用于连接生产库）
$plink = Ensure-PuttyTool plink.exe plink.exe
$pscp  = Ensure-PuttyTool pscp.exe  pscp.exe
$sshOpts = @("-batch")
if ($AcceptHostKeys) { $sshOpts += "-hostkey", "*" }

# 获取密码
$sshPassword = Get-SshPassword $ProdHost
$pwdArg = @("-pw", $sshPassword)
$prodPassword = Get-PgPassword $ProdHost $ProdDbUser

# 获取开发库密码
if ($DevHost -eq "localhost" -or $DevHost -eq "127.0.0.1") {
    $devPassword = Read-Host -Prompt "请输入本地 PostgreSQL 用户 ${DevDbUser} 的密码"
} else {
    $devPassword = Get-PgPassword $DevHost $DevDbUser
}

function Invoke-Ssh {
    param([string]$RemoteCommand)
    $fullArgs = $sshOpts + @("-ssh", "-l", $ProdSshUser) + $pwdArg + @($ProdHost, $RemoteCommand)
    & $plink @fullArgs 2>&1
}

function Invoke-Scp {
    param([string]$LocalPath, [string]$RemotePath)
    $fullArgs = $sshOpts + @("-scp", "-l", $ProdSshUser) + $pwdArg + @($LocalPath, "${ProdHost}:${RemotePath}")
    & $pscp @fullArgs 2>&1
}

# 测试 SSH 连接
Write-Step "测试 SSH 连接..." "INFO"
$sshTest = Invoke-Ssh "echo OK"
$sshTestStr = $sshTest -join "`n"
if ($sshTestStr -match "OK") {
    Write-Step "SSH 连接成功" "OK"
} else {
    Write-Step "SSH 连接失败: $sshTestStr" "ERROR"
    exit 1
}

# ================================================================
#  步骤 1：导出开发库 schema
# ================================================================
Write-Step "步骤 1/6：导出开发库 schema" "HEADER"

$devSchemaFile = Join-Path $OutputDir "dev_schema_${Timestamp}.sql"
$env:PGPASSWORD = $devPassword

$devArgs = @(
    "-h", $DevHost,
    "-p", $DevDbPort,
    "-U", $DevDbUser,
    "-d", $DevDbName,
    "--schema-only",
    "--no-owner",
    "--no-acl",
    "-f", $devSchemaFile
)

Write-Step "正在导出开发库 schema..." "INFO"
& $PgDump @devArgs 2>&1 | Out-Null
$devExit = $LASTEXITCODE

Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue

if ($devExit -ne 0 -or -not (Test-Path $devSchemaFile)) {
    Write-Step "开发库 schema 导出失败 (exit: $devExit)" "ERROR"
    exit 1
}
$devSize = (Get-Item $devSchemaFile).Length
Write-Step "开发库 schema 导出完成: ${devSize} bytes" "OK"

# ================================================================
#  步骤 2：导出生产库 schema
# ================================================================
Write-Step "步骤 2/6：导出生产库 schema" "HEADER"

$prodSchemaFile = Join-Path $OutputDir "prod_schema_${Timestamp}.sql"
$prodRemoteFile = "/tmp/prod_schema_${Timestamp}.sql"

Write-Step "正在从生产库导出 schema..." "INFO"
$dumpResult = Invoke-Ssh "PGPASSWORD='$prodPassword' pg_dump -h localhost -p $ProdDbPort -U $ProdDbUser -d $ProdDbName --schema-only --no-owner --no-acl -f $prodRemoteFile 2>&1; echo PGDUMP_EXIT:`$?"

if ($dumpResult -notmatch "PGDUMP_EXIT:0") {
    Write-Step "生产库 schema 导出失败: $dumpResult" "ERROR"
    exit 1
}

# 下载到本地
Write-Step "正在下载生产库 schema 文件..." "INFO"
$scpResult = Invoke-Scp $prodSchemaFile $prodRemoteFile
if ($LASTEXITCODE -ne 0) {
    # pscp 方向: 从远程下载到本地，需要调换参数
    # pscp 用法: pscp [options] user@host:source target
    $fullArgs = $sshOpts + @("-scp", "-l", $ProdSshUser) + $pwdArg + @("${ProdHost}:${prodRemoteFile}", $prodSchemaFile)
    & $pscp @fullArgs 2>&1 | Out-Null
}

if (-not (Test-Path $prodSchemaFile)) {
    Write-Step "生产库 schema 文件下载失败" "ERROR"
    exit 1
}

# 清理远程临时文件
Invoke-Ssh "rm -f $prodRemoteFile" | Out-Null

$prodSize = (Get-Item $prodSchemaFile).Length
Write-Step "生产库 schema 导出完成: ${prodSize} bytes" "OK"

# ================================================================
#  步骤 3：migra 对比生成差异 SQL
# ================================================================
Write-Step "步骤 3/6：migra 对比生成差异 SQL" "HEADER"

$diffFile = Join-Path $OutputDir "diff_${Timestamp}.sql"
$psqlExe = Join-Path $PgBin "psql.exe"

Write-Step "正在对比 schema..." "INFO"

# migra --from-file 不读取 PG* 环境变量（用 OS 用户名连接），
# 改用显式连接字符串方式：创建临时库加载生产库 schema → 直接对比
$tempDbName = "eams2026_diff_prod_${Timestamp}"
$escapedPwd = [System.Uri]::EscapeDataString($devPassword)

# 确保有密码环境变量供 psql/pg_dump 使用
$env:PGPASSWORD = $devPassword

# 1) 创建临时数据库
Write-Step "创建临时数据库 $tempDbName ..." "INFO"
$createDbResult = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d postgres -c "CREATE DATABASE $tempDbName" 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "临时数据库创建失败: $createDbResult" "ERROR"
    Write-Step "请确保 PostgreSQL 用户 '$DevDbUser' 有 CREATEDB 权限" "WARN"
    exit 1
}

# 2) 加载生产库 schema 到临时库
Write-Step "加载生产库 schema 到临时库..." "INFO"
$loadResult = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d $tempDbName -f $prodSchemaFile 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Step "生产库 schema 加载失败: $loadResult" "ERROR"
    & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d postgres -c "DROP DATABASE IF EXISTS $tempDbName" 2>&1 | Out-Null
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
    exit 1
}

# 3) 用显式连接字符串运行 migra 对比（方向: prod→dev，生成升级 SQL）
$prodConn = "postgresql://${DevDbUser}:${escapedPwd}@${DevHost}:${DevDbPort}/${tempDbName}"
$devConn  = "postgresql://${DevDbUser}:${escapedPwd}@${DevHost}:${DevDbPort}/${DevDbName}"
# 加 --force-destructive 让 migra 生成完整 diff，DROP 安全由脚本自己的 AllowDrops 机制控制
$diffOutput = & $MigraCmd --force-destructive $prodConn $devConn 2>&1
$diffExit = $LASTEXITCODE

# 4) 清理临时数据库
Write-Step "清理临时数据库..." "INFO"
& $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d postgres -c "DROP DATABASE IF EXISTS $tempDbName" 2>&1 | Out-Null
Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue

# migra 退出码: 0=无差异, 1=错误, 2=有差异（正常）
if ($diffExit -eq 1) {
    Write-Step "migra 执行失败 (exit: $diffExit)" "ERROR"
    Write-Step "输出: $diffOutput" "ERROR"
    exit 1
}

if ([string]::IsNullOrWhiteSpace($diffOutput)) {
    Write-Step "开发库与生产库 schema 完全一致，无需更新！" "OK"
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Green
    Write-Host "  数据库 schema 无差异，无需更新" -ForegroundColor Green
    Write-Host "================================================================" -ForegroundColor Green
    if (-not $SyncData) { exit 0 }
    Write-Step "但 -SyncData 已启用，将继续处理数据同步..." "WARN"
    $schemaOnly = $true
}

# ──────────────────────────────────────────────
# 写入差异文件（在 DROP 检测之前，确保文件始终被保存）
# ──────────────────────────────────────────────
$hasSchemaChanges = -not [string]::IsNullOrWhiteSpace($diffOutput)
if ($hasSchemaChanges) {
    $diffHeader = @"
-- ================================================================
--  EAMS2026 数据库差异 SQL
--  生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
--  源: 生产库 (${ProdHost}:${ProdDbName}) → 目标: 开发库 (${DevHost}:${DevDbName})
--  注意: 请人工审查后再执行！
-- ================================================================

"@

    Set-Content -Path $diffFile -Value ($diffHeader + $diffOutput) -Encoding UTF8
    $diffLines = ($diffOutput -split "`n").Count
    Write-Step "差异 SQL 已生成: $diffFile (${diffLines} 行)" "OK"
}

# ──────────────────────────────────────────────
# DROP 语句安全检测 — 默认阻止删除操作
# ──────────────────────────────────────────────
$dropPattern = 'DROP\s+(TABLE|COLUMN|FUNCTION|VIEW|SEQUENCE|INDEX|TRIGGER|TYPE|SCHEMA|DOMAIN)'
$dropMatches = [regex]::Matches($diffOutput, $dropPattern, 'IgnoreCase')
$hasDrops = $dropMatches.Count -gt 0

if ($hasDrops) {
    Write-Step "========================================" "WARN"
    Write-Step "⚠ 检测到 $($dropMatches.Count) 个 DROP 操作！" "WARN"
    Write-Step "========================================" "WARN"
    # 提取所有含 DROP 的行
    $dropLines = ($diffOutput -split "`n") | Where-Object { $_ -match $dropPattern }
    foreach ($dl in $dropLines) { Write-Host "  → $dl" -ForegroundColor Red }

    if (-not $AllowDrops) {
        Write-Step "" "WARN"
        Write-Step "默认阻止 DROP 操作，已终止执行。" "ERROR"
        Write-Step "如果你确认需要执行删除，请添加 -AllowDrops 参数重新运行。" "WARN"
        Write-Step "差异 SQL 已保存到: $diffFile（可手动审查后执行）" "WARN"
        exit 1
    }
    Write-Step "已授权 -AllowDrops，将继续执行 DROP 操作" "WARN"
}

# ================================================================
#  步骤 4：数据同步（可选）
# ================================================================
Write-Step "步骤 4/6：数据同步" "HEADER"
$dataFile = $null
$dataTables = @()

if ($SyncData) {
    Write-Step "正在导出开发库数据行..." "INFO"
    $dataFile = Join-Path $OutputDir "data_${Timestamp}.sql"
    $env:PGPASSWORD = $devPassword

    # 1) 查询有主键的表（用于 ON CONFLICT DO NOTHING）
    $pkQuery = "SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE c.relkind = 'r' AND n.nspname NOT IN ('pg_catalog','information_schema') AND EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = c.oid AND contype = 'p')"
    $tablesWithPk = & $PgDump --dbname="host=$DevHost port=$DevDbPort dbname=$DevDbName user=$DevDbUser" --schema-only --section=pre-data --no-owner --no-acl 2>&1 | Out-Null
    # 使用 psql 查询有主键的表
    $psqlExe = Join-Path $PgBin "psql.exe"
    $pkResult = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d $DevDbName -t -A -c $pkQuery 2>&1
    $tablesWithPk = $pkResult -split "`n" | Where-Object { $_ -ne "" }
    Write-Step "发现 $($tablesWithPk.Count) 个有主键的表可安全同步数据" "OK"

    # 2) 查询无主键的表
    $noPkQuery = "SELECT n.nspname || '.' || c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE c.relkind = 'r' AND n.nspname NOT IN ('pg_catalog','information_schema') AND NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = c.oid AND contype = 'p')"
    $noPkResult = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d $DevDbName -t -A -c $noPkQuery 2>&1
    $tablesNoPk = $noPkResult -split "`n" | Where-Object { $_ -ne "" }

    # 3) 对有主键的表导出数据 → ON CONFLICT DO NOTHING
    $dataSqlLines = @()
    $dataSqlLines += "-- ================================================================"
    $dataSqlLines += "--  EAMS2026 开发库数据同步 SQL"
    $dataSqlLines += "--  生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    $dataSqlLines += "--  说明: 仅新增不覆盖（INSERT ON CONFLICT DO NOTHING）"
    $dataSqlLines += "-- ================================================================"
    $dataSqlLines += ""
    $dataSqlLines += "BEGIN;"
    $dataSqlLines += ""

    foreach ($table in $tablesWithPk) {
        Write-Step "  导出 $table 数据..." "INFO"
        # 对每个有主键的表单独导出
        $tableData = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d $DevDbName -t -A -c "SELECT count(*) FROM $table" 2>&1
        $rowCount = $tableData.Trim()
        if ($rowCount -gt 0) {
            $dataSqlLines += "-- Table: $table ($rowCount rows)"
            # 使用 pg_dump --data-only --column-inserts 导出单表数据
            $tableFile = Join-Path $OutputDir "tmp_${Timestamp}_$(($table -replace '[^a-zA-Z0-9_]', '_')).sql"
            Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
            $env:PGPASSWORD = $devPassword
            & $PgDump -h $DevHost -p $DevDbPort -U $DevDbUser -d $DevDbName --data-only --column-inserts --table $table -f $tableFile --no-owner --no-acl 2>&1 | Out-Null
            Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
            $env:PGPASSWORD = $devPassword

            if (Test-Path $tableFile) {
                # 将 INSERT 改为 INSERT ... ON CONFLICT DO NOTHING
                $rawSql = Get-Content $tableFile -Raw
                # 替换行末的 ; 为 ON CONFLICT DO NOTHING;
                $processed = $rawSql -replace ';$', ' ON CONFLICT DO NOTHING;'
                # 跳过 pg_dump 输出的注释行
                $sqlLines = $processed -split "`n" | Where-Object { $_ -notmatch '^--' -and $_ -notmatch '^SET ' -and $_ -notmatch '^SELECT pg_catalog' -and $_ -ne '' }
                $dataSqlLines += $sqlLines
                $dataSqlLines += ""
                Remove-Item $tableFile -Force
            }
            $dataTables += @{Table=$table; Rows=$rowCount; HasPK=$true}
        }
    }

    # 4) 警告无主键的表
    foreach ($table in $tablesNoPk) {
        $tableData = & $psqlExe -h $DevHost -p $DevDbPort -U $DevDbUser -d $DevDbName -t -A -c "SELECT count(*) FROM $table" 2>&1
        $rowCount = $tableData.Trim()
        if ($rowCount -gt 0) {
            Write-Step "⚠ 表 $table 无主键/唯一约束，跳过数据同步（$rowCount 行）" "WARN"
            $dataTables += @{Table=$table; Rows=$rowCount; HasPK=$false; Skipped=$true}
        }
    }

    $dataSqlLines += "COMMIT;"
    Set-Content -Path $dataFile -Value ($dataSqlLines -join "`n") -Encoding UTF8
    Write-Step "数据同步 SQL 已生成: $dataFile" "OK"

    if ($schemaOnly) {
        Write-Host ""
        Write-Step "仅数据同步模式完成，差异文件已保存" "OK"
        exit 0
    }

    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
} else {
    Write-Step "跳过（未启用 -SyncData）" "INFO"
}

# ================================================================
#  步骤 5：变更报告 — 结构 + 数据
# ================================================================
Write-Step "步骤 5/6：变更报告" "HEADER"

$createCount = ([regex]::Matches($diffOutput, 'CREATE\s+(TABLE|INDEX|SEQUENCE|FUNCTION|TRIGGER|VIEW|TYPE)', 'IgnoreCase')).Count
$alterCount  = ([regex]::Matches($diffOutput, 'ALTER\s+TABLE', 'IgnoreCase')).Count
$dropCount   = ([regex]::Matches($diffOutput, 'DROP\s+(TABLE|INDEX|SEQUENCE|FUNCTION|TRIGGER|VIEW|TYPE)', 'IgnoreCase')).Count

Write-Host ""
Write-Host "╔═══════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║              EAMS2026 — 数据库变更报告                    ║" -ForegroundColor Cyan
Write-Host "╚═══════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# ──── 结构变更 ────
Write-Host "【结构变更】" -ForegroundColor White
Write-Host "  CREATE:   $createCount 处" -ForegroundColor Green
Write-Host "  ALTER:    $alterCount 处" -ForegroundColor Yellow
if ($hasDrops) {
    Write-Host "  DROP:     $dropCount 处  ⚠" -ForegroundColor Red
} else {
    Write-Host "  DROP:     $dropCount 处" -ForegroundColor Gray
}
Write-Host ""

# ──── 差异预览（前 40 行） ────
if ($hasSchemaChanges) {
    Write-Host "  差异 SQL 预览（前 40 行）:" -ForegroundColor White
    Write-Host "────────────────────────────────────────────────────────────────" -ForegroundColor Gray
    $preview = $diffOutput -split "`n" | Select-Object -First 40
    foreach ($line in $preview) {
        $color = "Gray"
        if ($line -match '^\s*CREATE\s') { $color = "Green" }
        elseif ($line -match '^\s*ALTER\s') { $color = "Yellow" }
        elseif ($line -match '^\s*DROP\s') { $color = "Red" }
        elseif ($line -match '^\s*--') { $color = "DarkGray" }
        Write-Host "  $line" -ForegroundColor $color
    }
    $diffLines = ($diffOutput -split "`n").Count
    if ($diffLines -gt 40) {
        Write-Host "  ... (共 ${diffLines} 行，完整内容见 $diffFile)" -ForegroundColor DarkGray
    }
    Write-Host "────────────────────────────────────────────────────────────────" -ForegroundColor Gray
    Write-Host ""
}

# ──── 数据同步报告 ────
if ($SyncData -and $dataTables.Count -gt 0) {
    $dataTableCount = ($dataTables | Where-Object { $_.Skipped -ne $true }).Count
    $dataRowCount  = ($dataTables | Where-Object { $_.Skipped -ne $true } | ForEach-Object { [int]$_.Rows } | Measure-Object -Sum).Sum
    $skippedCount  = ($dataTables | Where-Object { $_.Skipped -eq $true }).Count

    Write-Host "【数据同步】" -ForegroundColor White
    Write-Host "  将同步 $dataTableCount 个表共 $dataRowCount 行数据（INSERT ON CONFLICT DO NOTHING）" -ForegroundColor Green
    if ($skippedCount -gt 0) {
        Write-Host "  ⚠ $skippedCount 个表因无主键被跳过" -ForegroundColor Yellow
        foreach ($t in $dataTables) { if ($t.Skipped) { Write-Host "    跳过: $($t.Table)（$($t.Rows) 行）" -ForegroundColor DarkGray } }
    }
    Write-Host ""
}

# ──── 确认 ────
Write-Host "═══════════════════════════════════════════════════════════════" -ForegroundColor Yellow

if ($DiffOnly) {
    Write-Step "仅对比模式，差异文件已保存" "OK"
    Write-Host "  差异 SQL:     $diffFile" -ForegroundColor Gray
    if ($dataFile) { Write-Host "  数据同步 SQL: $dataFile" -ForegroundColor Gray }
    Write-Host "  生产库 schema: $prodSchemaFile" -ForegroundColor Gray
    Write-Host "  开发库 schema: $devSchemaFile" -ForegroundColor Gray
    exit 0
}

Write-Host ""
Write-Host "  ⚠ 即将对生产库 (${ProdHost}:${ProdDbName}) 执行上述变更：" -ForegroundColor Red
Write-Host "    • 结构变更: $createCount 个 CREATE, $alterCount 个 ALTER, $dropCount 个 DROP" -ForegroundColor $(if ($hasDrops) {"Red"} else {"Gray"})
if ($SyncData -and $dataTableCount -gt 0) {
    Write-Host "    • 数据同步: $dataTableCount 个表, $dataRowCount 行" -ForegroundColor Green
}
Write-Host ""

if (-not $AutoApply) {
    $confirm = Read-Host -Prompt "  请输入 'YES' 确认执行（其他任意键取消）"
    if ($confirm -ne "YES") {
        Write-Step "用户取消执行" "WARN"
        Write-Host ""
        Write-Host "  差异 SQL 文件已保存: $diffFile" -ForegroundColor Gray
        if ($dataFile) { Write-Host "  数据同步 SQL:       $dataFile" -ForegroundColor Gray }
        Write-Host "  可手动执行:" -ForegroundColor Gray
        Write-Host "    psql -h $ProdHost -U $ProdDbUser -d $ProdDbName -f $diffFile" -ForegroundColor DarkGray
        if ($dataFile) { Write-Host "    psql -h $ProdHost -U $ProdDbUser -d $ProdDbName -f $dataFile" -ForegroundColor DarkGray }
        exit 0
    }
}

# ================================================================
#  步骤 6：应用差异到生产库
# ================================================================
Write-Step "步骤 6/6：应用差异到生产库" "HEADER"

# 备份生产库（仅 schema，仅当有结构变更时）
if ($hasSchemaChanges) {
    Write-Step "正在备份生产库 schema（变更前）..." "INFO"
    $backupFile = "/tmp/prod_schema_backup_${Timestamp}.sql"
    $backupResult = Invoke-Ssh "PGPASSWORD='$prodPassword' pg_dump -h localhost -p $ProdDbPort -U $ProdDbUser -d $ProdDbName --schema-only --no-owner --no-acl -f $backupFile 2>&1; echo BACKUP_EXIT:`$?"
    if ($backupResult -notmatch "BACKUP_EXIT:0") {
        Write-Step "schema 备份失败，但继续执行" "WARN"
    } else {
        Write-Step "schema 备份完成: $backupFile" "OK"
    }
}

# 应用结构差异
if ($hasSchemaChanges) {
    Write-Step "正在上传结构差异 SQL..." "INFO"
    $remoteDiffFile = "/tmp/diff_${Timestamp}.sql"
    $fullArgs = $sshOpts + @("-scp", "-l", $ProdSshUser) + $pwdArg + @($diffFile, "${ProdHost}:${remoteDiffFile}")
    & $pscp @fullArgs 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Step "上传失败" "ERROR"
        exit 1
    }
    Write-Step "上传完成" "OK"

    Write-Step "正在应用结构差异到生产库..." "INFO"
    $applyResult = Invoke-Ssh "PGPASSWORD='$prodPassword' psql -h localhost -p $ProdDbPort -U $ProdDbUser -d $ProdDbName -v ON_ERROR_STOP=1 -f $remoteDiffFile 2>&1; echo APPLY_EXIT:`$?"
    Invoke-Ssh "rm -f $remoteDiffFile" | Out-Null

    if ($applyResult -notmatch "APPLY_EXIT:0") {
        Write-Step "结构差异应用出现错误:" "ERROR"
        Write-Host $applyResult -ForegroundColor Red
        Write-Host ""
        Write-Step "生产库 schema 备份: $backupFile" "WARN"
        Write-Step "可回滚: psql -h $ProdHost -U $ProdDbUser -d $ProdDbName -f $backupFile" "WARN"
        exit 1
    }
    Write-Step "结构差异应用成功！" "OK"
}

# 应用数据同步
if ($SyncData -and $dataFile -and (Test-Path $dataFile)) {
    Write-Step "正在上传数据同步 SQL..." "INFO"
    $remoteDataFile = "/tmp/data_${Timestamp}.sql"
    $fullArgs = $sshOpts + @("-scp", "-l", $ProdSshUser) + $pwdArg + @($dataFile, "${ProdHost}:${remoteDataFile}")
    & $pscp @fullArgs 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Step "数据文件上传失败" "ERROR"
        exit 1
    }
    Write-Step "上传完成" "OK"

    Write-Step "正在同步数据行到生产库（INSERT ON CONFLICT DO NOTHING）..." "INFO"
    # 数据同步使用 ON_ERROR_STOP=0 以便跳过无唯一约束表的错误
    $dataResult = Invoke-Ssh "PGPASSWORD='$prodPassword' psql -h localhost -p $ProdDbPort -U $ProdDbUser -d $ProdDbName -f $remoteDataFile 2>&1; echo DATA_EXIT:`$?"
    Invoke-Ssh "rm -f $remoteDataFile" | Out-Null

    Write-Step "数据同步完成" "OK"
    $syncFileDisplay = $dataFile
}

# ================================================================
#  完成
# ================================================================
Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  数据库增量更新完成！" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
if ($hasSchemaChanges) {
    Write-Host "  差异 SQL:      $diffFile" -ForegroundColor Gray
}
if ($dataFile -and (Test-Path $dataFile)) {
    Write-Host "  数据同步 SQL:  $dataFile" -ForegroundColor Gray
}
Write-Host "  生产库 schema: $prodSchemaFile" -ForegroundColor Gray
Write-Host "  开发库 schema: $devSchemaFile" -ForegroundColor Gray
if ($hasSchemaChanges) {
    Write-Host "  生产库备份:    ${ProdHost}:$backupFile" -ForegroundColor Gray
    Write-Host ""
    Write-Host "  回滚命令（如需要）:" -ForegroundColor Yellow
    Write-Host "    psql -h $ProdHost -U $ProdDbUser -d $ProdDbName -f $backupFile" -ForegroundColor Gray
}
Write-Host "================================================================" -ForegroundColor Green

# 清理密码变量
$sshPassword = $null; $prodPassword = $null; $devPassword = $null
[System.GC]::Collect()