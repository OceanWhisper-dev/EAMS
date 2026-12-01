using System.Diagnostics;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EAMS.NotifyAgent.Service;

/// <summary>
/// 托盘（通知助手）进程监视：助手退出后自动在活跃用户会话拉起。
/// 服务以 LocalSystem（Session 0）运行，直接 Start 的 GUI 进程落在 Session 0 桌面用户不可见，
/// 因此经 WTSQueryUserToken + CreateProcessAsUser 在用户会话（控制台或 RDP）启动。
/// 部署布局：..&amp;#92;tray\EAMS.NotifyAgent.Tray.exe（与 service 目录平级）；路径不存在则不启用（开发环境）。
/// </summary>
public sealed class TrayGuardService : BackgroundService
{
    private const string TrayProcessName = "EAMS.NotifyAgent.Tray";
    private static readonly TimeSpan GuardInterval = TimeSpan.FromSeconds(10);
    private static readonly TimeSpan LaunchCooldown = TimeSpan.FromSeconds(20); // 防托盘反复崩溃导致启动风暴

    private DateTime _lastLaunchUtc = DateTime.MinValue;
    private readonly ILogger<TrayGuardService> _logger;

    public TrayGuardService(ILogger<TrayGuardService> logger)
    {
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        var trayPath = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "tray", TrayProcessName + ".exe"));
        if (!File.Exists(trayPath))
        {
            _logger.LogDebug("[TrayGuard] 未找到托盘程序 {Path}，监视不启用（开发环境？）", trayPath);
            return;
        }

        _logger.LogInformation("[TrayGuard] 托盘监视已启动（每 {Sec}s 检查，退出自动拉起）：{Path}", (int)GuardInterval.TotalSeconds, trayPath);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(GuardInterval, stoppingToken);
            }
            catch (OperationCanceledException) { break; }

            try
            {
                var procs = Process.GetProcessesByName(TrayProcessName);
                try
                {
                    if (procs.Length > 0) continue;

                    if (DateTime.UtcNow - _lastLaunchUtc < LaunchCooldown) continue;
                    _lastLaunchUtc = DateTime.UtcNow;

                    if (UserSessionLauncher.LaunchInActiveUserSession(trayPath, out var err))
                        _logger.LogWarning("[TrayGuard] 托盘进程未检测到，已在用户会话自动拉起");
                    else
                        _logger.LogWarning("[TrayGuard] 托盘自动拉起失败：{Err}", err);
                }
                finally
                {
                    foreach (var p in procs) p.Dispose();
                }
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[TrayGuard] 监视循环异常");
            }
        }
    }
}
