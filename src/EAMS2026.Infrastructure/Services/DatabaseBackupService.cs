using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Services;

/// <summary>
/// 数据库定时备份服务（DB-BACKUP 功能）：
/// 每分钟检查配置 db_backup.enabled + db_backup.time（HH:mm）——到点且当日未执行时触发一次备份。
/// 配置读取每次动态获取（支持系统设置页面在线修改即时生效）。
/// </summary>
public sealed class DatabaseBackupService : BackgroundService
{
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<DatabaseBackupService> _logger;

    public DatabaseBackupService(IServiceScopeFactory scopeFactory, ILogger<DatabaseBackupService> logger)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("[DbBackup] 定时备份服务已启动");
        var lastTriggerDate = DateOnly.MinValue;
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(TimeSpan.FromMinutes(1), stoppingToken);

                using var scope = _scopeFactory.CreateScope();
                var configRepo = scope.ServiceProvider.GetRequiredService<ISysConfigRepository>();

                var enabled = (await configRepo.GetByKeyAsync("db_backup.enabled"))?.ConfigValue;
                if (!string.Equals(enabled, "true", StringComparison.OrdinalIgnoreCase))
                    continue;

                var timeCfg = (await configRepo.GetByKeyAsync("db_backup.time"))?.ConfigValue;
                if (string.IsNullOrWhiteSpace(timeCfg)) timeCfg = "03:00";

                var now = DateTime.Now;
                if (now.ToString("HH:mm") != timeCfg.Trim()) continue;
                if (DateOnly.FromDateTime(now) == lastTriggerDate) continue; // 当日已执行

                lastTriggerDate = DateOnly.FromDateTime(now);
                _logger.LogInformation("[DbBackup] 触发定时备份（{Time}）", timeCfg);
                var executor = scope.ServiceProvider.GetRequiredService<IBackupExecutor>();
                var (success, msg) = await executor.RunOnceAsync(0);
                _logger.LogInformation("[DbBackup] 定时备份结果: {Success} - {Msg}", success, msg);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "[DbBackup] 定时检查异常");
            }
        }
        _logger.LogInformation("[DbBackup] 定时备份服务已停止");
    }
}
