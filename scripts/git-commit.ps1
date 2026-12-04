<#
.SYNOPSIS
    EAMS2026 Git 提交辅助脚本 — 遵循 Conventional Commits 规范
.DESCRIPTION
    流程：
      1. 检查 git 仓库，显示当前状态
      2. git add -A 暂存全部改动
      3. 生成提交消息（参数传入 或 交互式向导）
      4. 执行 git commit
      5. 询问是否推送到远程

    提交消息格式：type(scope): description

.PARAMETER Type
    提交类型：feat / fix / docs / refactor / chore / perf / style / test / build / ci / revert
.PARAMETER Scope
    影响范围（可选），如 erp / attendance / docs
.PARAMETER Message
    提交描述。与 -Type 同时提供时跳过交互向导。
.PARAMETER NoPush
    提交后不询问是否推送
.EXAMPLE
    .\scripts\git-commit.ps1
    .\scripts\git-commit.ps1 -Type feat -Scope erp -Message "add batch customer modify"
    .\scripts\git-commit.ps1 -Type fix -Message "fix login redirect"
    .\scripts\git-commit.ps1 -Type docs -Message "update api docs" -NoPush
.NOTES
    需在 git 仓库目录内运行。
#>

param(
    [ValidateSet("feat", "fix", "docs", "refactor", "chore", "perf", "style", "test", "build", "ci", "revert")]
    [string]$Type = "",
    [string]$Scope = "",
    [string]$Message = "",
    [string]$Proxy = "http://127.0.0.1:10808",
    [switch]$NoPush
)

$ErrorActionPreference = "Stop"

# ================================================================
#  辅助函数
# ================================================================
function Write-Step { param([string]$Message, [string]$Status = "INFO")
    $colorMap = @{ INFO = "Cyan"; OK = "Green"; WARN = "Yellow"; ERROR = "Red"; HEADER = "Magenta" }
    $c = $colorMap[$Status]; if (-not $c) { $c = "White" }
    Write-Host ("[{0}] {1}" -f $Status, $Message) -ForegroundColor $c
}

# 未显式传 -Proxy（走默认 V2rayN 地址）时，推送 GitHub 前先探测代理可达性
$proxyAutoDetect = -not $PSBoundParameters.ContainsKey('Proxy')

function Test-ProxyAlive {
    param([string]$ProxyUrl)
    try {
        $uri = [Uri]$ProxyUrl
        $client = New-Object System.Net.Sockets.TcpClient
        try {
            return $client.ConnectAsync($uri.Host, $uri.Port).Wait(2000) -and $client.Connected
        } finally {
            $client.Close()
        }
    } catch {
        return $false
    }
}

# 类型颜色映射（用于菜单展示）
$TypeColors = @{
    feat = "Green"; fix = "Red"; docs = "Blue"; refactor = "Yellow";
    chore = "Gray"; perf = "Cyan"; style = "DarkCyan"; test = "Magenta";
    build = "DarkYellow"; ci = "DarkGreen"; revert = "DarkRed"
}

function Select-CommitType {
    $types = @("feat", "fix", "docs", "refactor", "chore", "perf", "style", "test", "build", "ci", "revert")
    $descs = @(
        "新功能 (New feature)",
        "缺陷修复 (Bug fix)",
        "文档 (Documentation)",
        "重构 (Refactor)",
        "杂项 (Chores)",
        "性能优化 (Performance)",
        "格式/样式 (Style)",
        "测试 (Tests)",
        "构建 (Build)",
        "CI/CD",
        "回滚 (Revert)"
    )

    Write-Host "请选择提交类型:" -ForegroundColor White
    for ($i = 0; $i -lt $types.Count; $i++) {
        $color = $TypeColors[$types[$i]]
        Write-Host ("  [{0,2}] {1,-10} {2}" -f ($i + 1), $types[$i], $descs[$i]) -ForegroundColor $color
    }

    while ($true) {
        $choice = Read-Host "  输入数字 (1-$($types.Count))"
        $num = 0
        if ([int]::TryParse($choice, [ref]$num) -and $num -ge 1 -and $num -le $types.Count) {
            return $types[$num - 1]
        }
        Write-Host "  无效输入，请重新输入" -ForegroundColor Yellow
    }
}

# ================================================================
#  缓存配置与函数 — 脚本中断后可恢复
# ================================================================
$CacheFile = Join-Path $PSScriptRoot ".git-commit-cache.json"

function Save-CommitCache {
    param(
        [string]$Subject,
        [string]$CommitHash = "",
        [string[]]$PendingRemotes = @(),
        [string]$State = "committed"
    )
    $cache = @{
        subject        = $Subject
        commitHash     = $CommitHash
        pendingRemotes = @($PendingRemotes)
        state          = $State
        savedAt        = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    }
    $cache | ConvertTo-Json | Set-Content -Path $CacheFile -Encoding UTF8
    Write-Step "已缓存提交状态: $CacheFile" "INFO"
}

function Load-CommitCache {
    if (-not (Test-Path $CacheFile)) { return $null }
    try {
        return (Get-Content $CacheFile -Raw | ConvertFrom-Json)
    } catch {
        Write-Step "缓存文件损坏，已忽略: $_" "WARN"
        return $null
    }
}

function Clear-CommitCache {
    if (Test-Path $CacheFile) {
        Remove-Item $CacheFile -Force
        Write-Step "已清除缓存" "OK"
    }
}

# 状态显示映射
$StateNames = @{
    committed = "已提交未推送"
    pushed    = "已推送"
    aborted   = "中断"
}

# ================================================================
#  推送流程（独立函数，供正常流程与缓存恢复共用）
#  策略：逐个推送所有远程；失败的保留在缓存中，下次运行自动重试
# ================================================================
function Invoke-PushFlow {
    param([string[]]$InitialRemotes = @())

    # 检查是否有远程仓库
    $allRemotes = @(git remote)
    if ($allRemotes.Count -eq 0) {
        Write-Step "未配置远程仓库，跳过推送" "INFO"
        return
    }

    if (-not $NoPush) {
        $pushChoice = Read-Host "  是否推送到远程仓库? (y/N)"
        if ($pushChoice -notmatch '^[yY]') {
            Write-Step "已跳过推送，可稍后手动执行 git push" "INFO"
            return
        }
    } else {
        Write-Step "已指定 -NoPush，跳过推送" "INFO"
        return
    }

    $currentBranch = git branch --show-current

    # 确定待推送远程列表：
    #  - 有缓存（上次失败的重试项）→ 只推这些
    #  - 无缓存 → 推送全部远程
    $targets = if ($InitialRemotes.Count -gt 0) {
        @($InitialRemotes | Where-Object { $_ -in $allRemotes })
    } else {
        $allRemotes
    }

    if ($targets.Count -eq 0) {
        Write-Step "没有需要推送的远程" "WARN"
        return
    }

    # 显示待推送远程列表
    Write-Host "  待推送远程仓库:" -ForegroundColor White
    foreach ($r in $targets) {
        $url = (git remote get-url $r)
        Write-Host "    $r → $url" -ForegroundColor Gray
    }
    Write-Host ""

    # 逐个推送所有远程，失败的不中断，继续尝试其他远程
    # GitHub 走 V2rayN 本地代理（$Proxy，仅本次命令生效，不污染全局配置）；gitcode 等国内远程直连
    $failedRemotes = @()
    foreach ($targetRemote in $targets) {
        Write-Step "正在推送到 $targetRemote ..." "INFO"
        $remoteUrl = (git remote get-url $targetRemote)
        if ($Proxy -and $remoteUrl -match 'github\.com') {
            if ($proxyAutoDetect -and -not (Test-ProxyAlive $Proxy)) {
                Write-Step "代理（$Proxy）不可达，请检查 V2rayN 是否已开启" "ERROR"
                $failedRemotes += $targetRemote
                continue
            }
            # per-URL 代理（全局 .gitconfig 的 http.<url>.proxy）优先级高于 http.proxy，
            # 必须显式覆盖，否则走全局残留的旧端口代理导致推送失败
            git -c http.proxy=$Proxy -c https.proxy=$Proxy `
                -c "http.https://github.com.proxy=$Proxy" -c "http.http://github.com.proxy=$Proxy" `
                push $targetRemote $currentBranch
        } else {
            git push $targetRemote $currentBranch
        }
        if ($LASTEXITCODE -eq 0) {
            Write-Step "推送成功 → $targetRemote" "OK"
        } else {
            Write-Step "推送到 $targetRemote 失败" "WARN"
            $failedRemotes += $targetRemote
        }
    }

    if ($failedRemotes.Count -eq 0) {
        # 全部推送成功 → 清除缓存
        Write-Step "全部远程推送成功！" "OK"
        Clear-CommitCache
    } else {
        # 有失败 → 写入缓存，下次运行自动重试
        Write-Step "$($failedRemotes.Count) 个远程推送失败: $($failedRemotes -join ', ')" "WARN"
        Write-Host ""
        Write-Host "  推送失败的远程已记录到缓存，再次执行本脚本将自动重试。" -ForegroundColor Yellow
        Write-Host "  也可手动执行:" -ForegroundColor Gray
        foreach ($r in $failedRemotes) {
            Write-Host "    git push $r $currentBranch" -ForegroundColor DarkGray
        }
        Save-CommitCache -Subject $subject -CommitHash $commitHash -PendingRemotes $failedRemotes
        exit 1
    }
}

# ================================================================
#  入口
# ================================================================
Clear-Host
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  EAMS2026 — Git 提交辅助" -ForegroundColor Cyan
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host ""

# 检查 git 是否可用
$gitExe = (Get-Command git -ErrorAction SilentlyContinue).Source
if (-not $gitExe) {
    Write-Step "git 未找到，请先安装 Git" "ERROR"
    exit 1
}

# 检查是否在 git 仓库内
git rev-parse --is-inside-work-tree 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Step "当前目录不在 git 仓库中" "ERROR"
    exit 1
}

# ================================================================
#  缓存检测：脚本中断后可恢复（必须在"工作区干净"检查之前，
#  因为提交已成功但推送失败时，工作区是干净的）
# ================================================================
$cache = Load-CommitCache
$resumePush = $false
$resumeSubject = ""

if ($cache) {
    Write-Host ""
    Write-Step "检测到上次中断的缓存内容:" "WARN"
    $stateName = if ($StateNames[$cache.state]) { $StateNames[$cache.state] } else { $cache.state }
    Write-Host "  [提交消息] $($cache.subject)" -ForegroundColor Yellow
    if ($cache.commitHash) { Write-Host "  [commit]    $($cache.commitHash)" -ForegroundColor Gray }
    # 兼容旧版缓存字段 targetRemote，新版为 pendingRemotes
    $pendingList = if ($cache.pendingRemotes) { @($cache.pendingRemotes) } elseif ($cache.targetRemote) { @($cache.targetRemote) } else { @() }
    if ($pendingList.Count -gt 0) {
        Write-Host "  [待推远程]  $($pendingList -join ', ')" -ForegroundColor Gray
    }
    Write-Host "  [状态]      $stateName" -ForegroundColor Gray
    Write-Host "  [缓存时间]  $($cache.savedAt)" -ForegroundColor Gray
    Write-Host ""

    $useCache = Read-Host "  是否使用缓存继续? (y=继续 / n=放弃缓存重新开始)"
    if ($useCache -match '^[yY]') {
        # 校验缓存的 commit 是否仍存在
        if ($cache.commitHash) {
            git cat-file -t $cache.commitHash 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) {
                Write-Step "commit $($cache.commitHash) 仍存在，恢复推送流程" "OK"
                $resumePush = $true
                $resumeSubject = $cache.subject
            } else {
                Write-Step "缓存中的 commit $($cache.commitHash) 已不存在（可能已被撤销），清除缓存" "WARN"
                Clear-CommitCache
            }
        } else {
            Write-Step "缓存无 commit，恢复提交消息流程" "INFO"
            $resumeSubject = $cache.subject
        }
    } else {
        Write-Step "放弃缓存，重新开始" "WARN"
        Clear-CommitCache
    }
    Write-Host ""
}

# 缓存恢复模式：直接进入推送流程（重试 pendingRemotes）
if ($resumePush) {
    $subject = $resumeSubject
    $commitHash = $cache.commitHash
    Invoke-PushFlow -InitialRemotes $pendingList
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Green
    Write-Host "  提交完成！" -ForegroundColor Green
    Write-Host "================================================================" -ForegroundColor Green
    exit 0
}

# ================================================================
#  步骤 1：显示当前状态
# ================================================================
Write-Step "当前分支与状态:" "HEADER"
git status --short
Write-Host ""

$statusLines = git status --porcelain
if (-not $statusLines) {
    Write-Step "工作区干净，没有可提交的改动" "OK"
    exit 0
}

# ================================================================
#  步骤 2：暂存全部改动
# ================================================================
Write-Step "git add -A 暂存全部改动..." "INFO"
git add -A
if ($LASTEXITCODE -ne 0) {
    Write-Step "git add 失败" "ERROR"
    exit 1
}
Write-Step "已暂存:" "OK"
git status --short
Write-Host ""

# ================================================================
#  步骤 3：生成提交消息
# ================================================================
Write-Step "生成提交消息..." "HEADER"

# 判断是否交互模式：未通过参数提供 Type 或 Message
$interactive = (-not $Type) -or (-not $Message)

# 类型
if (-not $Type) {
    $Type = Select-CommitType
}

# 范围（可选）
if ($interactive) {
    $ScopeInput = Read-Host "  影响范围 Scope (可选，直接回车跳过，如 erp)"
    if ($ScopeInput) { $Scope = $ScopeInput.Trim() }
}

# 描述
if (-not $Message) {
    while (-not $Message) {
        $Message = (Read-Host "  提交描述 Message").Trim()
        if (-not $Message) { Write-Host "  描述不能为空" -ForegroundColor Yellow }
    }
}

# 拼装提交消息
if ($Scope) {
    $subject = "${Type}(${Scope}): ${Message}"
} else {
    $subject = "${Type}: ${Message}"
}

Write-Host ""
Write-Step "提交消息: $subject" "OK"
Write-Host ""

# ================================================================
#  步骤 4：确认并提交
# ================================================================
$confirm = Read-Host "  确认提交? (y/N)"
if ($confirm -notmatch '^[yY]') {
    Write-Step "用户取消提交" "WARN"
    exit 0
}

git commit -m $subject
if ($LASTEXITCODE -ne 0) {
    Write-Step "git commit 失败" "ERROR"
    exit 1
}

$commitHash = (git rev-parse --short HEAD).Trim()

Write-Step "提交成功:" "OK"
git log -1 --oneline
Write-Host ""

# 写入缓存：推送成功后自动清除；若中断（推送失败/放弃），下次运行可恢复
Save-CommitCache -Subject $subject -CommitHash $commitHash

# ================================================================
#  步骤 5：询问是否推送（支持备用远程降级 + 中断恢复）
# ================================================================
Invoke-PushFlow

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  提交完成！" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
