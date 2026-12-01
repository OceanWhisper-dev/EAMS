<#
.SYNOPSIS
    EAMS 通知客户端 GUI 安装向导 —— 在员工机上以管理员身份执行。
.DESCRIPTION
    图形界面版安装器：窗体内输入参数并执行安装/升级/卸载，实际安装逻辑复用同目录的
    install-notify-agent.ps1（两方案并存：本 GUI 适合非命令行用户）。
    目录约定：GUI 脚本与 install-notify-agent.ps1、service\、tray\ 发布目录在同一文件夹。
    兼容 Windows PowerShell 5.1 与 pwsh 7（语法用 ::new()，勿用 New-Object Type(args) 内联构造——
    命令解析模式下运算符参数会把变量解析成数组导致 op_Subtraction 之类的报错）。
.NOTES
    必须以管理员身份运行。本脚本必须保存为带 BOM 的 UTF-8（Windows PowerShell 5.1 中文兼容）。
#>
param()

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$installer = Join-Path $PSScriptRoot "install-notify-agent.ps1"
if (-not (Test-Path $installer)) {
    [System.Windows.Forms.MessageBox]::Show("未找到共享安装脚本：$installer", "错误", "OK", "Error") | Out-Null
    exit 1
}

# ---- 管理员检查 ----
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    [System.Windows.Forms.MessageBox]::Show("请以管理员身份运行此脚本（右键 PowerShell → 以管理员身份运行）", "权限不足", "OK", "Error") | Out-Null
    exit 1
}

# ---- 窗体 ----
$form = [System.Windows.Forms.Form]::new()
$form.Text = "EAMS 通知客户端安装向导"
$form.ClientSize = [System.Drawing.Size]::new(640, 600)
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.StartPosition = "CenterScreen"

function Add-Field {
    param([string]$Label, [string]$Value, [string]$Hint, [int]$Y)
    $lbl = [System.Windows.Forms.Label]::new()
    $lbl.Text = $Label
    $lbl.Location = [System.Drawing.Point]::new(16, $Y)
    $lbl.Size = [System.Drawing.Size]::new(180, 18)
    $form.Controls.Add($lbl)

    $txt = [System.Windows.Forms.TextBox]::new()
    $txt.Location = [System.Drawing.Point]::new(200, ($Y - 2))
    $txt.Size = [System.Drawing.Size]::new(420, 22)
    $txt.Text = $Value
    $form.Controls.Add($txt)

    $hintLabel = [System.Windows.Forms.Label]::new()
    $hintLabel.Text = $Hint
    $hintLabel.Location = [System.Drawing.Point]::new(200, ($Y + 18))
    $hintLabel.Size = [System.Drawing.Size]::new(420, 16)
    $hintLabel.ForeColor = [System.Drawing.Color]::Gray
    $hintLabel.Font = [System.Drawing.Font]::new($hintLabel.Font.FontFamily, 7.5)
    $form.Controls.Add($hintLabel)

    return $txt
}

$txtServer  = Add-Field -Label "中间件地址(ServerUrl)" -Value "ws://192.168.101.31:5116/notify/" -Hint "中间件 WebSocket 地址（lxc131），生产默认即可" -Y 20
$txtToken   = Add-Field -Label "共享令牌(SharedToken)" -Value "" -Hint "必须与中间件 /etc/eams-notifier.env 的 Notifier__SharedToken 一致" -Y 70
$txtExt     = Add-Field -Label "本机分机号(Extensions)" -Value "" -Hint "该话机分机，多个用英文逗号分隔，如 91,93；需已配路由表" -Y 120
$txtUser    = Add-Field -Label "工号(User)" -Value "" -Hint "当前使用者工号，如 028" -Y 170
$txtMachine = Add-Field -Label "机器名(Machine)" -Value $env:COMPUTERNAME -Hint "留空自动取本机计算机名" -Y 220
$txtEams    = Add-Field -Label "EAMS 地址(EamsBaseUrl)" -Value "http://192.168.101.32/" -Hint "来电弹窗点击直达的 EAMS Web 地址" -Y 270
$txtDir     = Add-Field -Label "安装目录" -Value "C:\Program Files\EAMS\NotifyAgent" -Hint "默认 C:\Program Files\EAMS\NotifyAgent" -Y 320

# ---- 运行时检测（dotnet 8 Desktop Runtime） ----
$lblRuntimeTitle = [System.Windows.Forms.Label]::new()
$lblRuntimeTitle.Text = "运行时检测"
$lblRuntimeTitle.Location = [System.Drawing.Point]::new(16, 368)
$lblRuntimeTitle.Size = [System.Drawing.Size]::new(180, 18)
$form.Controls.Add($lblRuntimeTitle)

$lblRuntime = [System.Windows.Forms.Label]::new()
$lblRuntime.Location = [System.Drawing.Point]::new(200, 366)
$lblRuntime.Size = [System.Drawing.Size]::new(430, 18)
$form.Controls.Add($lblRuntime)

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
    # 通用检测：PATH dotnet（含 Scoop/Chocolatey shim 转发）+ 注册表 InstallDir + 常见位置逐一
    # 物理验证；都不命中时执行 dotnet --list-runtimes，从输出行尾方括号提取运行时真实物理路径
    # （如 [C:\Program Files\dotnet\shared\Microsoft.WindowsDesktop.App]）上溯两级再验证。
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

function Get-DotnetDesktopRuntime {
    return [bool](Find-DotnetDir)
}

function Update-RuntimeCheck {
    $ok = Get-DotnetDesktopRuntime
    if ($ok) {
        $lblRuntime.Text = "已检测到 .NET 8 x64 运行时（NETCore + WindowsDesktop），可直接安装"
        $lblRuntime.ForeColor = [System.Drawing.Color]::Green
    } else {
        $lblRuntime.Text = "未检测到 .NET 8 x64 运行时，请先下载安装 .NET Desktop Runtime (x64)"
        $lblRuntime.ForeColor = [System.Drawing.Color]::Red
    }
    return $ok
}

function Open-RuntimeDownload {
    Start-Process "https://dotnet.microsoft.com/en-us/download/dotnet/8.0"
}

# ---- 按钮 ----
$btnInstall = [System.Windows.Forms.Button]::new()
$btnInstall.Text = "安装 / 升级"
$btnInstall.Location = [System.Drawing.Point]::new(200, 375)
$btnInstall.Size = [System.Drawing.Size]::new(120, 30)
$form.Controls.Add($btnInstall)

$btnUninstall = [System.Windows.Forms.Button]::new()
$btnUninstall.Text = "卸载"
$btnUninstall.Location = [System.Drawing.Point]::new(336, 375)
$btnUninstall.Size = [System.Drawing.Size]::new(120, 30)
$form.Controls.Add($btnUninstall)

# ---- 日志区 ----
$log = [System.Windows.Forms.TextBox]::new()
$log.Multiline = $true
$log.ReadOnly = $true
$log.ScrollBars = "Vertical"
$log.Font = [System.Drawing.Font]::new("Consolas", 9)
$log.Location = [System.Drawing.Point]::new(16, 418)
$log.Size = [System.Drawing.Size]::new(612, 160)
$form.Controls.Add($log)

function Append-Log {
    param([string]$Text)
    foreach ($line in ($Text -split "`r?`n")) {
        if ($line) { $log.AppendText($line + "`r`n") }
    }
    $form.Refresh()
}

function Invoke-Installer {
    param([hashtable]$Params)
    $log.Text = ""
    Append-Log "开始执行 ..."
    # 空值防御：输入框被清空时回落默认值（显式传空串会覆盖共享脚本 param 默认值，
    # 导致 Join-Path 的 Path 参数绑定为空）
    if (-not $Params.InstallDir)  { $Params.InstallDir  = "C:\Program Files\EAMS\NotifyAgent" }
    if (-not $Params.EamsBaseUrl) { $Params.EamsBaseUrl = "http://192.168.101.32/" }
    if (-not $Params.ServerUrl)   { $Params.ServerUrl   = "ws://192.168.101.31:5116/notify/" }
    $Params.SourceRoot = $PSScriptRoot   # 显式传共享脚本源目录，避免 $PSScriptRoot 默认值歧义
    try {
        & $installer @Params 2>&1 | ForEach-Object {
            if ($null -ne $_) { Append-Log ("$_".TrimEnd()) }
        }
    } catch {
        Append-Log ("异常类型: " + $_.Exception.GetType().FullName)
        Append-Log ("异常消息: " + $_.Exception.Message)
        if ($_.Exception.ScriptStackTrace) { Append-Log ("堆栈: " + $_.Exception.ScriptStackTrace) }
        elseif ($_.Exception.StackTrace) { Append-Log ("堆栈: " + $_.Exception.StackTrace) }
    }
    Append-Log "执行完毕（详细验证清单见 docs/notify/03-deployment.md 2.3）"
    # 无 ERROR 时视为成功，自动关闭窗体
    if ($log.Text -notmatch "\[ERROR\]") {
        Append-Log "安装完成，3 秒后自动关闭本窗口 ..."
        $form.Refresh()
        Start-Sleep -Seconds 3
        $form.Close()
    }
}

$btnInstall.Add_Click({
    if (-not (Get-DotnetDesktopRuntime)) {
        $r = [System.Windows.Forms.MessageBox]::Show("未检测到 .NET 8 Desktop Runtime，安装后将无法启动服务与托盘。是否打开官方下载页？", "缺少运行时", "YesNo", "Warning")
        if ($r -eq "Yes") { Open-RuntimeDownload }
        return
    }
    if (-not $txtToken.Text.Trim()) { [System.Windows.Forms.MessageBox]::Show("共享令牌不能为空（与中间件 Notifier__SharedToken 一致）", "参数缺失", "OK", "Warning") | Out-Null; return }
    if (-not $txtExt.Text.Trim())   { [System.Windows.Forms.MessageBox]::Show("本机分机号不能为空（如 91,93）", "参数缺失", "OK", "Warning") | Out-Null; return }
    if (-not $txtUser.Text.Trim())  { [System.Windows.Forms.MessageBox]::Show("工号不能为空", "参数缺失", "OK", "Warning") | Out-Null; return }
    Invoke-Installer @{
        ServerUrl    = $txtServer.Text.Trim()
        SharedToken  = $txtToken.Text.Trim()
        Extensions   = $txtExt.Text.Trim()
        User         = $txtUser.Text.Trim()
        Machine      = $txtMachine.Text.Trim()
        EamsBaseUrl  = $txtEams.Text.Trim()
        InstallDir   = $txtDir.Text.Trim()
    }
})

$btnUninstall.Add_Click({
    $confirm = [System.Windows.Forms.MessageBox]::Show("确定卸载客户端？（停止并删除服务、清除自启；安装目录保留）", "卸载确认", "OKCancel", "Warning")
    if ($confirm -ne "OK") { return }
    Invoke-Installer @{ Uninstall = $true; InstallDir = $txtDir.Text.Trim() }
})

# 启动时回读已安装配置，升级场景回填表单默认值（找不到/解析失败保持空白默认）
try {
    $cfgPath = Join-Path "C:\Program Files\EAMS\NotifyAgent" "service\appsettings.json"
    if (Test-Path $cfgPath) {
        $cfgAgent = (Get-Content $cfgPath -Raw | ConvertFrom-Json).Agent
        if ($cfgAgent) {
            if ($cfgAgent.ServerUrl)   { $txtServer.Text = $cfgAgent.ServerUrl }
            if ($cfgAgent.SharedToken) { $txtToken.Text = $cfgAgent.SharedToken }
            if ($cfgAgent.Extensions)  { $txtExt.Text = $cfgAgent.Extensions }
            if ($cfgAgent.User)        { $txtUser.Text = $cfgAgent.User }
            if ($cfgAgent.Machine)     { $txtMachine.Text = $cfgAgent.Machine }
        }
    }
    $trayCfgPath = Join-Path "C:\Program Files\EAMS\NotifyAgent" "tray\agent-tray.json"
    if (Test-Path $trayCfgPath) {
        $trayCfg = Get-Content $trayCfgPath -Raw | ConvertFrom-Json
        if ($trayCfg.eamsBaseUrl) { $txtEams.Text = $trayCfg.eamsBaseUrl }
    }
} catch { }

Update-RuntimeCheck | Out-Null
[void]$form.ShowDialog()
