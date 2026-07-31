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

Write-Step "提交成功:" "OK"
git log -1 --oneline
Write-Host ""

# ================================================================
#  步骤 5：询问是否推送
# ================================================================
if (-not $NoPush) {
    # 检查是否有远程仓库
    $remotes = git remote
    if ($remotes) {
        $pushChoice = Read-Host "  是否推送到远程仓库? (y/N)"
        if ($pushChoice -match '^[yY]') {
            Write-Step "正在推送..." "INFO"
            git push
            if ($LASTEXITCODE -ne 0) {
                Write-Step "推送失败，请手动执行 git push" "WARN"
                exit 1
            }
            Write-Step "推送成功" "OK"
        } else {
            Write-Step "已跳过推送，可稍后手动执行 git push" "INFO"
        }
    } else {
        Write-Step "未配置远程仓库，跳过推送" "INFO"
    }
} else {
    Write-Step "已指定 -NoPush，跳过推送" "INFO"
}

Write-Host ""
Write-Host "================================================================" -ForegroundColor Green
Write-Host "  提交完成！" -ForegroundColor Green
Write-Host "================================================================" -ForegroundColor Green
