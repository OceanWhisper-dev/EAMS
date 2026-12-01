using System.Diagnostics;
using System.Text;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Npgsql;

namespace EAMS2026.Infrastructure.Services;

/// <summary>
/// 数据库备份执行器（DB-BACKUP 功能）：
/// 解析连接串 → 启动 pg_dump（-F c 自定义格式）→ 记录历史 sys_db_backups → 按保留份数清理。
/// pg_dump 路径解析：配置 db_backup.pg_dump_path > 平台常见路径 > PATH 中的 pg_dump。
/// </summary>
public class DatabaseBackupExecutor : IBackupExecutor
{
    // DB-CONC 修复：备份/恢复全局互斥（static——executor 为 Scoped，多请求/定时 scope 需跨实例共享）。
    // 定时备份、手动备份、历史恢复、跨环境恢复全部串行化，防并发 pg_dump/pg_restore 冲突。
    private static readonly SemaphoreSlim BackupLock = new(1, 1);

    private readonly ISysConfigRepository _configRepo;
    private readonly IDbBackupRepository _backupRepo;
    private readonly IConfiguration _configuration;
    private readonly ILogger<DatabaseBackupExecutor> _logger;

    public DatabaseBackupExecutor(
        ISysConfigRepository configRepo,
        IDbBackupRepository backupRepo,
        IConfiguration configuration,
        ILogger<DatabaseBackupExecutor> logger)
    {
        _configRepo = configRepo;
        _backupRepo = backupRepo;
        _configuration = configuration;
        _logger = logger;
    }

    /// <summary>读取配置项（不存在返回默认值）</summary>
    private async Task<string> GetConfigAsync(string key, string defaultValue)
    {
        var cfg = await _configRepo.GetByKeyAsync(key);
        return string.IsNullOrWhiteSpace(cfg?.ConfigValue) ? defaultValue : cfg.ConfigValue;
    }

    public async Task<(bool Success, string Message)> RunOnceAsync(long operatorId)
    {
        await BackupLock.WaitAsync();
        try { return await RunOnceCoreAsync(operatorId); }
        finally { BackupLock.Release(); }
    }

    /// <summary>备份核心逻辑（由 RunOnceAsync 加锁调用；Restore 系列内部亦调用本方法避免重入死锁）</summary>
    private async Task<(bool Success, string Message)> RunOnceCoreAsync(long operatorId)
    {
        // 方案 A：远程模式（配置 Backup:SshHost）→ lxc137 执行备份，lxc131 仅控制流转
        if (IsRemoteMode)
            return await RemoteBackupCoreAsync(operatorId);

        var retention = int.TryParse(await GetConfigAsync("db_backup.retention", "7"), out var r) && r > 0 ? r : 7;
        var path = await GetConfigAsync("db_backup.path", "");
        var pgDumpPath = await GetConfigAsync("db_backup.pg_dump_path", "");

        var backupDir = ResolveBackupDir(path);
        var pgDump = ResolvePgDumpPath(pgDumpPath);
        // DB-PGDUMP 修复：pg_dump 未找到（API 与 PG 不同 LXC 时 API 容器无客户端）→ 友好中文指引
        // DB-PGDUMP v2：补充本地模式诊断——未配置 Backup:SshHost 时远程模式未启用，误导用户去装客户端
        if (pgDump == null)
            return (false, "未找到 pg_dump：当前为本地模式（未配置 Backup:SshHost）。若数据库在其他服务器（如 lxc137），请配置环境变量 Backup__SshHost=数据库IP（双下划线）并重启 API 启用远程模式；若确为本机备份，请安装 postgresql-client 或在系统设置配置 pg_dump 路径");
        // DB-CONC 修复：文件名加毫秒（yyyyMMdd_HHmmssfff），彻底防同秒并发同名覆盖
        var fileName = $"eams2026_backup_{DateTime.Now:yyyyMMdd_HHmmssfff}.dump";
        var fullPath = Path.Combine(backupDir, fileName);

        try
        {
            Directory.CreateDirectory(backupDir);

            var connStr = _configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("未配置 ConnectionStrings:DefaultConnection");
            var builder = new NpgsqlConnectionStringBuilder(connStr);

            var psi = new ProcessStartInfo
            {
                FileName = pgDump,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            psi.ArgumentList.Add("-F"); psi.ArgumentList.Add("c");
            psi.ArgumentList.Add("-h"); psi.ArgumentList.Add(builder.Host ?? "localhost");
            psi.ArgumentList.Add("-p"); psi.ArgumentList.Add(builder.Port.ToString());
            psi.ArgumentList.Add("-U"); psi.ArgumentList.Add(builder.Username ?? "");
            psi.ArgumentList.Add("-d"); psi.ArgumentList.Add(builder.Database ?? "");
            psi.ArgumentList.Add("-f"); psi.ArgumentList.Add(fullPath);
            // 密码经环境变量传递，避免出现在命令行参数中
            if (!string.IsNullOrEmpty(builder.Password))
                psi.Environment["PGPASSWORD"] = builder.Password;

            _logger.LogInformation("[DbBackup] 开始备份: {FullPath}", fullPath);
            using var proc = Process.Start(psi);
            if (proc == null) throw new InvalidOperationException("无法启动 pg_dump 进程");

            var stdoutTask = proc.StandardOutput.ReadToEndAsync();
            var stderrTask = proc.StandardError.ReadToEndAsync();
            await WaitForLocalExitAsync(proc);
            var stderr = await stderrTask;
            _ = await stdoutTask;

            long size = 0;
            if (File.Exists(fullPath)) size = new FileInfo(fullPath).Length;

            if (proc.ExitCode == 0)
            {
                await _backupRepo.InsertAsync(new SysDbBackup
                {
                    FileName = fileName, FilePath = fullPath, FileSize = size,
                    Status = "success", Message = $"退出码 0，大小 {size} 字节", CreatedBy = operatorId
                });
                var deleted = await _backupRepo.DeleteOldAsync(retention);
                await UpdateLastRunAsync(true, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 成功（保留 {retention} 份，清理 {deleted} 份）");
                _logger.LogInformation("[DbBackup] 备份成功: {FullPath} ({Size} B)", fullPath, size);
                return (true, $"备份成功：{fileName}（{size} 字节）");
            }

            var errMsg = string.IsNullOrWhiteSpace(stderr) ? $"pg_dump 退出码 {proc.ExitCode}" : stderr.Trim();
            await _backupRepo.InsertAsync(new SysDbBackup
            {
                FileName = fileName, FilePath = fullPath, FileSize = size,
                Status = "failed", Message = errMsg, CreatedBy = operatorId
            });
            await UpdateLastRunAsync(false, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 失败：{errMsg}");
            _logger.LogWarning("[DbBackup] 备份失败: {Err}", errMsg);
            return (false, $"备份失败：{errMsg}");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbBackup] 备份异常");
            await _backupRepo.InsertAsync(new SysDbBackup
            {
                FileName = fileName, FilePath = fullPath, Status = "failed",
                Message = ex.Message, CreatedBy = operatorId
            });
            await UpdateLastRunAsync(false, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 异常：{ex.Message}");
            return (false, $"备份异常：{ex.Message}");
        }
    }

    private async Task UpdateLastRunAsync(bool success, string result)
    {
        try
        {
            await _configRepo.UpsertAsync("db_backup.last_run", DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), 0);
            await _configRepo.UpsertAsync("db_backup.last_result", result, 0);
        }
        catch (Exception ex) { _logger.LogWarning(ex, "[DbBackup] 写回 last_run 失败"); }
    }

    /// <summary>解析备份目录：配置 > 平台默认</summary>
    private static string ResolveBackupDir(string configured)
    {
        if (!string.IsNullOrWhiteSpace(configured)) return configured.Trim();
        // 默认：运行目录下 backups/（生产 Linux 即 /var/www/eams/api/backups）
        return Path.Combine(AppContext.BaseDirectory, "backups");
    }

    /// <summary>解析 pg_dump 路径：配置 > 常见平台路径；全部不存在返回 null（由调用方友好报错）</summary>
    private static string? ResolvePgDumpPath(string configured)
    {
        if (!string.IsNullOrWhiteSpace(configured)) return configured.Trim();
        var candidates = new List<string>
        {
            // Windows Scoop / 标准安装
            @"D:\Scoop\apps\postgresql\current\bin\pg_dump.exe",
            @"C:\Program Files\PostgreSQL\*\bin\pg_dump.exe",
            // Linux 常见
            "/usr/bin/pg_dump",
            "/usr/local/bin/pg_dump"
        };
        foreach (var c in candidates)
        {
            if (c.Contains('*')) continue; // 通配路径不直接探测，交给 PATH 兜底
            if (File.Exists(c)) return c;
        }
        // DB-PGDUMP 修复：不再返回 "pg_dump" PATH 兜底——API 与 PG 在不同 LXC 时 API 容器无该二进制，
        // Process.Start 会抛英文 Win32Exception；返回 null 由调用方给出明确中文指引。
        return null;
    }

    /// <summary>解析 pg_restore 路径：配置 > 常见平台路径；全部不存在返回 null（由调用方友好报错）</summary>
    private static string? ResolvePgRestorePath(string configured)
    {
        if (!string.IsNullOrWhiteSpace(configured)) return configured.Trim();
        var candidates = new List<string>
        {
            @"D:\Scoop\apps\postgresql\current\bin\pg_restore.exe",
            "/usr/bin/pg_restore",
            "/usr/local/bin/pg_restore"
        };
        foreach (var c in candidates)
        {
            if (File.Exists(c)) return c;
        }
        return null;
    }

    /// <summary>从备份历史恢复数据库（DB-CONC：加全局互斥，内部自动备份用 Core 防重入）</summary>
    public async Task<(bool Success, string Message)> RestoreAsync(long backupId, long operatorId)
    {
        await BackupLock.WaitAsync();
        try { return await RestoreCoreAsync(backupId, operatorId); }
        finally { BackupLock.Release(); }
    }

    private async Task<(bool Success, string Message)> RestoreCoreAsync(long backupId, long operatorId)
    {
        var record = await _backupRepo.GetByIdAsync(backupId);
        if (record == null)
            return (false, $"备份记录不存在（id={backupId}）");
        if (record.Status != "success" || !File.Exists(record.FilePath) && !IsRemoteMode)
            return (false, $"备份文件不可用：{record.FileName}（{record.FilePath}）");

        // 方案 A：远程模式 → lxc137 上恢复（FilePath 为远程路径）
        if (IsRemoteMode)
            return await RemoteRestoreAsync(record.FilePath, operatorId, record.FileName);

        // 恢复前自动备份当前库（防误操作无法回退）
        _logger.LogInformation("[DbRestore] 恢复前自动备份当前库...");
        var (preOk, preMsg) = await RunOnceCoreAsync(operatorId); // Core：外层已持锁，防重入死锁
        if (!preOk)
            return (false, $"恢复中止：当前库备份失败（{preMsg}），未执行恢复");

        var pgRestore = ResolvePgRestorePath(await GetConfigAsync("db_backup.pg_dump_path", ""));
        // DB-PGDUMP 修复：pg_restore 未找到（API 与 PG 不同 LXC 时 API 容器无客户端）→ 友好中文指引
        if (pgRestore == null)
            return (false, "未找到 pg_restore：请在 API 服务器安装 PostgreSQL 客户端（如 apt-get install -y postgresql-client），或在系统设置 → 数据库备份配置 pg_dump 路径");
        try
        {
            var connStr = _configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("未配置 ConnectionStrings:DefaultConnection");
            var builder = new NpgsqlConnectionStringBuilder(connStr);

            var psi = new ProcessStartInfo
            {
                FileName = pgRestore,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            psi.ArgumentList.Add("-F"); psi.ArgumentList.Add("c");
            psi.ArgumentList.Add("-h"); psi.ArgumentList.Add(builder.Host ?? "localhost");
            psi.ArgumentList.Add("-p"); psi.ArgumentList.Add(builder.Port.ToString());
            psi.ArgumentList.Add("-U"); psi.ArgumentList.Add(builder.Username ?? "");
            psi.ArgumentList.Add("-d"); psi.ArgumentList.Add(builder.Database ?? "");
            psi.ArgumentList.Add("--clean"); psi.ArgumentList.Add("--if-exists"); // 覆盖现有对象
            psi.ArgumentList.Add(record.FilePath);
            if (!string.IsNullOrEmpty(builder.Password))
                psi.Environment["PGPASSWORD"] = builder.Password;

            _logger.LogInformation("[DbRestore] 开始恢复: {File} → {Db}", record.FilePath, builder.Database);
            using var proc = Process.Start(psi);
            if (proc == null) throw new InvalidOperationException("无法启动 pg_restore 进程");

            var stderrTask = proc.StandardError.ReadToEndAsync();
            await WaitForLocalExitAsync(proc);
            var stderr = await stderrTask;

            if (proc.ExitCode == 0)
            {
                await _configRepo.UpsertAsync("db_backup.last_result",
                    $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 恢复成功（来源 {record.FileName}）", operatorId);
                _logger.LogInformation("[DbRestore] 恢复成功: {File}", record.FileName);
                return (true, $"恢复成功：{record.FileName}（当前库已覆盖，恢复前备份已留存）");
            }

            var errMsg = string.IsNullOrWhiteSpace(stderr) ? $"pg_restore 退出码 {proc.ExitCode}" : stderr.Trim();
            await _configRepo.UpsertAsync("db_backup.last_result",
                $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 恢复失败：{errMsg}", operatorId);
            _logger.LogWarning("[DbRestore] 恢复失败: {Err}", errMsg);
            return (false, $"恢复失败：{errMsg}");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbRestore] 恢复异常");
            return (false, $"恢复异常：{ex.Message}");
        }
    }

    /// <summary>跨环境恢复：检查上传的备份文件（pg_restore --list 只列内容，不连接数据库）</summary>
    public async Task<DbBackupCheckResultDto> CheckUploadAsync(string fileName)
    {
        // 防回归：仅允许检查本系统上传的 upload_ 文件（防任意历史备份文件名探测）
        if (string.IsNullOrWhiteSpace(fileName) || !fileName.StartsWith("upload_", StringComparison.Ordinal))
            return new DbBackupCheckResultDto { FileName = fileName ?? "", Valid = false };
        // 方案 A：远程模式 → lxc137 上检查（上传文件先 scp 推送）
        if (IsRemoteMode)
            return await RemoteCheckUploadAsync(fileName);

        var result = new DbBackupCheckResultDto { FileName = fileName };
        var fullPath = ResolveUploadPath(fileName);
        if (!File.Exists(fullPath))
        {
            result.Valid = false;
            result.Objects.Add($"文件不存在：{fileName}");
            return result;
        }
        result.FileSize = new FileInfo(fullPath).Length;

        var pgRestore = ResolvePgRestorePath(await GetConfigAsync("db_backup.pg_dump_path", ""));
        // DB-PGDUMP 修复：pg_restore 未找到 → 友好中文指引
        if (pgRestore == null)
        {
            result.Valid = false;
            result.Objects.Add("未找到 pg_restore：请在 API 服务器安装 PostgreSQL 客户端，或配置 pg_dump 路径");
            return result;
        }
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = pgRestore,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            psi.ArgumentList.Add("--list");
            psi.ArgumentList.Add("-F"); psi.ArgumentList.Add("c");
            psi.ArgumentList.Add(fullPath);

            using var proc = Process.Start(psi);
            if (proc == null) { result.Valid = false; result.Objects.Add("无法启动 pg_restore"); return result; }
            var stdoutTask = proc.StandardOutput.ReadToEndAsync();
            var stderrTask = proc.StandardError.ReadToEndAsync();
            await WaitForLocalExitAsync(proc);
            var stdout = await stdoutTask;
            var stderr = await stderrTask;

            if (proc.ExitCode != 0)
            {
                result.Valid = false;
                result.Objects.Add(string.IsNullOrWhiteSpace(stderr) ? $"pg_restore 退出码 {proc.ExitCode}" : stderr.Trim());
                return result;
            }

            // 解析 --list 输出（每行：目录号;对象类型;对象名）
            result.Valid = true;
            foreach (var line in stdout.Split('\n', StringSplitOptions.RemoveEmptyEntries))
            {
                var trimmed = line.Trim();
                if (trimmed.StartsWith(';') || trimmed.Length == 0) continue; // 注释/空行
                var parts = trimmed.Split(';');
                if (parts.Length < 2) continue;
                var objType = parts[1].Trim().ToUpperInvariant();
                var objDesc = parts.Length > 2 ? parts[2].Trim() : parts[1].Trim();
                result.TotalObjects++;
                switch (objType)
                {
                    case "TABLE": result.Tables++; break;
                    case "TABLE DATA": result.DataTables++; break;
                    case "SEQUENCE": result.Sequences++; break;
                    case "INDEX": result.Indexes++; break;
                    default: result.Others++; break;
                }
                if (result.Objects.Count < 50)
                    result.Objects.Add($"{objType}  {objDesc}");
            }
            if (result.Objects.Count == 0) result.Objects.Add("（归档内无对象）");
            return result;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbRestore] 检查备份文件异常: {File}", fileName);
            result.Valid = false;
            result.Objects.Add($"检查异常：{ex.Message}");
            return result;
        }
    }

    /// <summary>跨环境恢复：按上传文件执行恢复（DB-CONC：加全局互斥，内部自动备份用 Core 防重入）</summary>
    public async Task<(bool Success, string Message)> RestoreUploadAsync(string fileName, long operatorId)
    {
        await BackupLock.WaitAsync();
        try { return await RestoreUploadCoreAsync(fileName, operatorId); }
        finally { BackupLock.Release(); }
    }

    private async Task<(bool Success, string Message)> RestoreUploadCoreAsync(string fileName, long operatorId)
    {
        // 跨环境恢复仅允许「本系统上传产生」的文件（防回归：勿移除）——
        // 未加固前任意登录可传备份目录内任意历史备份文件名触发恢复；仅 upload_ 前缀是 UploadAsync 上传的。
        if (string.IsNullOrWhiteSpace(fileName) || !fileName.StartsWith("upload_", StringComparison.Ordinal))
            return (false, "仅允许恢复本系统上传的备份文件（upload_ 前缀）");

        var fullPath = ResolveUploadPath(fileName);
        if (!File.Exists(fullPath))
            return (false, $"上传的备份文件不存在：{fileName}");

        // 方案 A：远程模式 → 先 scp 推送到 lxc137，再远程恢复
        if (IsRemoteMode)
        {
            // DB-INJ：远程文件名纯 ASCII（原上传名可能含中文/空格，会断 shell 词或过白名单失败）
            var remoteUpload = $"{await GetRemoteBackupDirAsync()}/{SafeRemoteFileName(Path.GetFileName(fullPath))}";
            var (pushExit, pushErr) = await RunScpPushAsync(fullPath, remoteUpload);
            if (pushExit != 0)
                return (false, $"上传文件推送 lxc137 失败：{pushErr}");
            var result = await RemoteRestoreAsync(remoteUpload, operatorId, fileName);
            // Q2 修复：恢复完成后删除远程上传文件（防 lxc137 upload_ 文件累积）
            try { await RunRemoteCommandAsync(new[] { $"rm -f {remoteUpload}" }); } catch { /* 尽力清理 */ }
            return result;
        }

        // 恢复前自动备份当前库（防误操作无法回退）
        _logger.LogInformation("[DbRestore] 跨环境恢复前自动备份当前库...");
        var (preOk, preMsg) = await RunOnceCoreAsync(operatorId); // Core：外层已持锁，防重入死锁
        if (!preOk)
            return (false, $"恢复中止：当前库备份失败（{preMsg}），未执行恢复");

        var pgRestore = ResolvePgRestorePath(await GetConfigAsync("db_backup.pg_dump_path", ""));
        // DB-PGDUMP 修复：pg_restore 未找到（API 与 PG 不同 LXC 时 API 容器无客户端）→ 友好中文指引
        if (pgRestore == null)
            return (false, "未找到 pg_restore：请在 API 服务器安装 PostgreSQL 客户端（如 apt-get install -y postgresql-client），或在系统设置 → 数据库备份配置 pg_dump 路径");
        try
        {
            var connStr = _configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("未配置 ConnectionStrings:DefaultConnection");
            var builder = new NpgsqlConnectionStringBuilder(connStr);

            var psi = new ProcessStartInfo
            {
                FileName = pgRestore,
                UseShellExecute = false,
                RedirectStandardOutput = true,
                RedirectStandardError = true
            };
            psi.ArgumentList.Add("-F"); psi.ArgumentList.Add("c");
            psi.ArgumentList.Add("-h"); psi.ArgumentList.Add(builder.Host ?? "localhost");
            psi.ArgumentList.Add("-p"); psi.ArgumentList.Add(builder.Port.ToString());
            psi.ArgumentList.Add("-U"); psi.ArgumentList.Add(builder.Username ?? "");
            psi.ArgumentList.Add("-d"); psi.ArgumentList.Add(builder.Database ?? "");
            psi.ArgumentList.Add("--clean"); psi.ArgumentList.Add("--if-exists");
            psi.ArgumentList.Add(fullPath);
            if (!string.IsNullOrEmpty(builder.Password))
                psi.Environment["PGPASSWORD"] = builder.Password;

            _logger.LogInformation("[DbRestore] 跨环境恢复开始: {File} → {Db}", fullPath, builder.Database);
            using var proc = Process.Start(psi);
            if (proc == null) throw new InvalidOperationException("无法启动 pg_restore 进程");

            var stderrTask = proc.StandardError.ReadToEndAsync();
            await WaitForLocalExitAsync(proc);
            var stderr = await stderrTask;

            if (proc.ExitCode == 0)
            {
                await _configRepo.UpsertAsync("db_backup.last_result",
                    $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 跨环境恢复成功（来源 {fileName}）", operatorId);
                _logger.LogInformation("[DbRestore] 跨环境恢复成功: {File}", fileName);
                return (true, $"恢复成功：{fileName}（当前库已覆盖，恢复前备份已留存）");
            }

            var errMsg = string.IsNullOrWhiteSpace(stderr) ? $"pg_restore 退出码 {proc.ExitCode}" : stderr.Trim();
            await _configRepo.UpsertAsync("db_backup.last_result",
                $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 跨环境恢复失败：{errMsg}", operatorId);
            _logger.LogWarning("[DbRestore] 跨环境恢复失败: {Err}", errMsg);
            return (false, $"恢复失败：{errMsg}");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbRestore] 跨环境恢复异常");
            return (false, $"恢复异常：{ex.Message}");
        }
    }

    /// <summary>解析上传备份文件路径（防路径穿越：仅取文件名，落在备份目录下）</summary>
    private static string ResolveUploadPath(string fileName)
    {
        var safe = Path.GetFileName(fileName); // 去除路径成分，防穿越
        var dir = ResolveBackupDir(string.Empty);
        return Path.Combine(dir, safe);
    }

    // ========== 方案 A：SSH 远程执行（lxc137 执行备份/恢复，lxc131 仅控制流转） ==========

    /// <summary>远程备份核心（方案 A）：lxc137 本地执行 pg_dump，文件留 lxc137，写历史 + 远程保留清理</summary>
    private async Task<(bool Success, string Message)> RemoteBackupCoreAsync(long operatorId)
    {
        var retention = int.TryParse(await GetConfigAsync("db_backup.retention", "7"), out var r) && r > 0 ? r : 7;
        var fileName = $"eams2026_backup_{DateTime.Now:yyyyMMdd_HHmmssfff}.dump";
        var remoteDir = await GetRemoteBackupDirAsync();
        var remotePath = $"{remoteDir}/{fileName}";
        try
        {
            var connStr = _configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("未配置 ConnectionStrings:DefaultConnection");
            var builder = new NpgsqlConnectionStringBuilder(connStr);
            // lxc137 本地连 PG：用 unix socket + postgres 角色（SSH 用户 postgres 走 peer 认证免密）。
            // DB-RAUTH 修复：之前 -h localhost 走 TCP(::1) 触发 fe_sendauth: no password supplied。
            var remoteCmd = $"mkdir -p {remoteDir} && pg_dump -F c -U postgres -d {ShellSingleQuote(builder.Database)} -f {remotePath} && echo PGDUMP_OK";
            var (exit, stdout, stderr) = await RunRemoteCommandAsync(new[] { remoteCmd });

            if (exit == 0 && stdout.Contains("PGDUMP_OK"))
            {
                var size = 0L;
                var sizeRes = await RunRemoteCommandAsync(new[] { $"stat -c %s {remotePath}" });
                long.TryParse(sizeRes.Stdout.Trim(), out size);
                await _backupRepo.InsertAsync(new SysDbBackup
                {
                    FileName = fileName, FilePath = remotePath, FileSize = size,
                    Status = "success", Message = $"远程备份（lxc137），大小 {size} 字节", CreatedBy = operatorId
                });
                // 远程保留清理（保留最近 retention 份）+ 本地历史记录清理
                // Q3 修复：远程保留清理覆盖全部文件（含 upload_ 上传文件），保留最近 retention 份
                await RunRemoteCommandAsync(new[] { $"ls -t {remoteDir}/* 2>/dev/null | tail -n +{retention + 1} | xargs -r rm -f" });
                await _backupRepo.DeleteOldAsync(retention);
                await UpdateLastRunAsync(true, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 远程备份成功（保留 {retention} 份）");
                _logger.LogInformation("[DbBackup] 远程备份成功: {RemotePath}", remotePath);
                return (true, $"备份成功（lxc137 远程）：{fileName}");
            }

            var errMsg = string.IsNullOrWhiteSpace(stderr) ? $"pg_dump 退出码 {exit}" : stderr.Trim();
            await _backupRepo.InsertAsync(new SysDbBackup
            {
                FileName = fileName, FilePath = remotePath, FileSize = 0,
                Status = "failed", Message = errMsg, CreatedBy = operatorId
            });
            await UpdateLastRunAsync(false, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 远程备份失败：{errMsg}");
            _logger.LogWarning("[DbBackup] 远程备份失败: {Err}", errMsg);
            return (false, $"备份失败：{errMsg}");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbBackup] 远程备份异常");
            await _backupRepo.InsertAsync(new SysDbBackup
            {
                FileName = fileName, FilePath = remotePath, FileSize = 0,
                Status = "failed", Message = ex.Message, CreatedBy = operatorId
            });
            await UpdateLastRunAsync(false, $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 远程备份异常：{ex.Message}");
            return (false, $"备份异常：{ex.Message}");
        }
    }

    /// <summary>远程恢复核心（方案 A）：先远程自动备份当前库 → lxc137 上 pg_restore 恢复远程文件</summary>
    private async Task<(bool Success, string Message)> RemoteRestoreAsync(string remoteFilePath, long operatorId, string sourceLabel)
    {
        // DB-INJ 修复：远程恢复文件路径同样白名单校验（拒绝不可信路径）
        var safeRemote = SanitizeRemotePath(remoteFilePath);
        if (safeRemote != remoteFilePath)
            return (false, $"恢复中止：备份文件路径不合法（{remoteFilePath}）");
        remoteFilePath = safeRemote;

        // 恢复前自动备份当前库（远程模式自动走 RemoteBackupCoreAsync）
        _logger.LogInformation("[DbRestore] 恢复前自动备份当前库（lxc137 远程）...");
        var (preOk, preMsg) = await RunOnceCoreAsync(operatorId);
        if (!preOk)
            return (false, $"恢复中止：当前库备份失败（{preMsg}），未执行恢复");

        try
        {
            var connStr = _configuration.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException("未配置 ConnectionStrings:DefaultConnection");
            var builder = new NpgsqlConnectionStringBuilder(connStr);
            // lxc137 本地连 PG：unix socket + postgres 角色（peer 免密，DB-RAUTH 同备份）
            var remoteCmd = $"pg_restore -F c --clean --if-exists -U postgres -d {ShellSingleQuote(builder.Database)} {remoteFilePath} && echo PG_RESTORE_OK";
            var (exit, stdout, stderr) = await RunRemoteCommandAsync(new[] { remoteCmd });

            if (exit == 0 && stdout.Contains("PG_RESTORE_OK"))
            {
                await _configRepo.UpsertAsync("db_backup.last_result",
                    $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 远程恢复成功（来源 {sourceLabel}）", operatorId);
                _logger.LogInformation("[DbRestore] 远程恢复成功: {RemotePath}", remoteFilePath);
                return (true, $"恢复成功（lxc137 远程）：{sourceLabel}（当前库已覆盖，恢复前备份已留存）");
            }

            var errMsg = string.IsNullOrWhiteSpace(stderr) ? $"pg_restore 退出码 {exit}" : stderr.Trim();
            await _configRepo.UpsertAsync("db_backup.last_result",
                $"{DateTime.Now:yyyy-MM-dd HH:mm:ss} 远程恢复失败：{errMsg}", operatorId);
            _logger.LogWarning("[DbRestore] 远程恢复失败: {Err}", errMsg);
            return (false, $"恢复失败：{errMsg}");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DbRestore] 远程恢复异常");
            return (false, $"恢复异常：{ex.Message}");
        }
    }

    /// <summary>远程检查（方案 A）：上传文件 scp 推送 lxc137 → 远程 pg_restore --list 解析</summary>
    private async Task<DbBackupCheckResultDto> RemoteCheckUploadAsync(string fileName)
    {
        var result = new DbBackupCheckResultDto { FileName = fileName };
        var localPath = ResolveUploadPath(fileName);
        if (!File.Exists(localPath))
        {
            result.Valid = false;
            result.Objects.Add($"文件不存在：{fileName}");
            return result;
        }
        result.FileSize = new FileInfo(localPath).Length;

        var remotePath = $"{await GetRemoteBackupDirAsync()}/{SafeRemoteFileName(Path.GetFileName(localPath))}";
        var (pushExit, pushErr) = await RunScpPushAsync(localPath, remotePath);
        if (pushExit != 0)
        {
            result.Valid = false;
            result.Objects.Add($"上传文件推送 lxc137 失败：{pushErr}");
            return result;
        }

        var (exit, stdout, stderr) = await RunRemoteCommandAsync(new[] { $"pg_restore --list -F c {remotePath}" });
        // Q2 修复：检查完成后删除远程上传文件（防 lxc137 upload_ 文件累积；恢复时会重新推送）
        try { await RunRemoteCommandAsync(new[] { $"rm -f {remotePath}" }); } catch { /* 尽力清理 */ }
        if (exit != 0)
        {
            result.Valid = false;
            result.Objects.Add(string.IsNullOrWhiteSpace(stderr) ? $"pg_restore 退出码 {exit}" : stderr.Trim());
            return result;
        }

        // 解析 --list 输出（每行：目录号;对象类型;对象名）
        result.Valid = true;
        foreach (var line in stdout.Split('\n', StringSplitOptions.RemoveEmptyEntries))
        {
            var trimmed = line.Trim();
            if (trimmed.StartsWith(';') || trimmed.Length == 0) continue;
            var parts = trimmed.Split(';');
            if (parts.Length < 2) continue;
            var objType = parts[1].Trim().ToUpperInvariant();
            var objDesc = parts.Length > 2 ? parts[2].Trim() : parts[1].Trim();
            result.TotalObjects++;
            switch (objType)
            {
                case "TABLE": result.Tables++; break;
                case "TABLE DATA": result.DataTables++; break;
                case "SEQUENCE": result.Sequences++; break;
                case "INDEX": result.Indexes++; break;
                default: result.Others++; break;
            }
            if (result.Objects.Count < 50)
                result.Objects.Add($"{objType}  {objDesc}");
        }
        if (result.Objects.Count == 0) result.Objects.Add("（归档内无对象）");
        return result;
    }

    /// <summary>下载备份（方案 A）：远程模式先 scp 拉回本地临时文件；本地模式校验存在</summary>
    public async Task<(bool Success, string LocalPath, string FileName)> PrepareDownloadAsync(long backupId, long operatorId)
    {
        var record = await _backupRepo.GetByIdAsync(backupId);
        if (record == null || string.IsNullOrEmpty(record.FilePath))
            return (false, string.Empty, string.Empty);

        if (IsRemoteMode)
        {
            // 从 lxc137 拉回临时文件（本地 backups/ 下 temp_ 前缀）
            var localTemp = Path.Combine(ResolveBackupDir(string.Empty), $"temp_{DateTime.Now:yyyyMMdd_HHmmssfff}_{Path.GetFileName(record.FilePath)}");
            var (pullExit, pullErr) = await RunScpPullAsync(record.FilePath, localTemp);
            if (pullExit != 0)
            {
                _logger.LogWarning("[DbBackup] 下载拉取失败: {Err}", pullErr);
                return (false, string.Empty, string.Empty);
            }
            return (true, localTemp, record.FileName);
        }

        if (!File.Exists(record.FilePath))
            return (false, string.Empty, string.Empty);
        return (true, record.FilePath, record.FileName);
    }

    /// <summary>远程模式：配置了 Backup:SshHost（lxc137）时启用，pg_dump/pg_restore 在数据库所在 LXC 执行</summary>
    private bool IsRemoteMode => !string.IsNullOrWhiteSpace(_configuration["Backup:SshHost"]);
    private string RemoteSshHost => _configuration["Backup:SshHost"] ?? "";
    private string RemoteSshUser => _configuration["Backup:SshUser"] ?? "postgres";
    private string RemoteSshKey => _configuration["Backup:SshKey"] ?? "";
    private int RemoteSshPort => int.TryParse(_configuration["Backup:SshPort"], out var p) && p > 0 ? p : 22;
    /// <summary>远程备份目录（DB-RDIR）：sys_config(db_backup.remote_dir，前端可修改) > appsettings Backup:RemoteBackupDir > 默认 /db/backups/eams（lxc137 既有路径）</summary>
    private async Task<string> GetRemoteBackupDirAsync()
    {
        var configured = await GetConfigAsync("db_backup.remote_dir", "");
        if (!string.IsNullOrWhiteSpace(configured)) return SanitizeRemotePath(configured.Trim());
        var appsetting = _configuration["Backup:RemoteBackupDir"];
        return !string.IsNullOrWhiteSpace(appsetting) ? SanitizeRemotePath(appsetting.Trim()) : "/db/backups/eams";
    }

    /// <summary>DB-INJ：远程文件名安全化——仅保留字母数字与 - _ . （原上传名可能含中文/空格等 shell 敏感字符）</summary>
    private static string SafeRemoteFileName(string name)
    {
        var cleaned = new string((name ?? "").Where(c => char.IsLetterOrDigit(c) || c is '-' or '_' or '.').ToArray());
        return string.IsNullOrWhiteSpace(cleaned) ? "upload.dump" : cleaned;
    }

    /// <summary>
    /// shell 单引号转义（防回归：勿移除）——用于把数据库名等配置值安全拼入远程 shell 命令：
    /// 单引号包裹 + 内部 ' 转义为 '\''。数据库名来自连接串配置（内网可信），但仍有 ' 或空格等
    /// 会破坏命令结构的理论风险，统一闭合注入面。
    /// </summary>
    private static string ShellSingleQuote(string? value)
    {
        var v = value ?? string.Empty;
        return "'" + v.Replace("'", "'\\''") + "'";
    }

    /// <summary>
    /// DB-INJ 修复：远程路径白名单校验——仅允许字母数字与 / _ - . 字符，拒绝 shell 元字符
    /// （空格 ; | &amp; 反引号 $() 引号 等）与 .. 路径段（防命令注入/路径穿越）。
    /// 非法路径回退默认 /db/backups/eams（宁可备份到默认目录，也不拼接不可信路径进远程 shell 命令）。
    /// </summary>
    private static string SanitizeRemotePath(string path)
    {
        if (string.IsNullOrWhiteSpace(path)) return "/db/backups/eams";
        var trimmed = path.Trim();
        if (trimmed.Split('/').Any(s => s == "..")) return "/db/backups/eams";
        return trimmed.All(c => char.IsLetterOrDigit(c) || c is '/' or '_' or '-' or '.')
            ? trimmed
            : "/db/backups/eams";
    }

    /// <summary>执行远程命令（ssh + ArgumentList 防注入），返回 (退出码, stdout, stderr)</summary>
    private async Task<(int ExitCode, string Stdout, string Stderr)> RunRemoteCommandAsync(IReadOnlyList<string> remoteArgs)
    {
        var psi = new ProcessStartInfo
        {
            FileName = "ssh",
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        };
        if (!string.IsNullOrWhiteSpace(RemoteSshKey))
        {
            psi.ArgumentList.Add("-i"); psi.ArgumentList.Add(RemoteSshKey);
        }
        psi.ArgumentList.Add("-p"); psi.ArgumentList.Add(RemoteSshPort.ToString());
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("StrictHostKeyChecking=no");
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("BatchMode=yes");
        psi.ArgumentList.Add($"{RemoteSshUser}@{RemoteSshHost}");
        foreach (var a in remoteArgs) psi.ArgumentList.Add(a);

        using var proc = Process.Start(psi);
        if (proc == null) return (-1, "", "无法启动 ssh 进程");
        var stdoutTask = proc.StandardOutput.ReadToEndAsync();
        var stderrTask = proc.StandardError.ReadToEndAsync();
        // DB-TIME：远程命令超时（60 分钟）——防 ssh 卡死挂起 API 请求并阻塞全局互斥
        try
        {
            using var cts = new CancellationTokenSource(TimeSpan.FromMinutes(60));
            await proc.WaitForExitAsync(cts.Token);
        }
        catch (OperationCanceledException)
        {
            try { proc.Kill(true); } catch { /* 已退出 */ }
            await proc.WaitForExitAsync();
            return (-1, "", "远程命令执行超时（60 分钟）");
        }
        return (proc.ExitCode, await stdoutTask, await stderrTask);
    }

    /// <summary>
    /// 等待本地 pg 进程退出（P1-1 修复）：60 分钟超时后 Kill 整个进程树，防止进程挂起
    /// 导致静态 <c>BackupLock</c> 被永久持有（与远程执行路径的超时策略一致）。
    /// 超时以 OperationCanceledException 上抛，由调用方记录失败。
    /// </summary>
    private static async Task WaitForLocalExitAsync(Process proc)
    {
        using var cts = new CancellationTokenSource(TimeSpan.FromMinutes(60));
        try
        {
            await proc.WaitForExitAsync(cts.Token);
        }
        catch (OperationCanceledException)
        {
            try { proc.Kill(true); } catch { /* 已退出 */ }
            await proc.WaitForExitAsync();
            throw;
        }
    }

    /// <summary>scp 推送本地文件到远程（上传备份用）；本地路径可能含空格，用 ArgumentList 安全传递</summary>
    private async Task<(int ExitCode, string Stderr)> RunScpPushAsync(string localPath, string remotePath)
    {
        var psi = new ProcessStartInfo
        {
            FileName = "scp",
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        };
        if (!string.IsNullOrWhiteSpace(RemoteSshKey)) { psi.ArgumentList.Add("-i"); psi.ArgumentList.Add(RemoteSshKey); }
        psi.ArgumentList.Add("-P"); psi.ArgumentList.Add(RemoteSshPort.ToString());
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("StrictHostKeyChecking=no");
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("BatchMode=yes");
        psi.ArgumentList.Add(localPath);
        psi.ArgumentList.Add($"{RemoteSshUser}@{RemoteSshHost}:{remotePath}");
        using var proc = Process.Start(psi);
        if (proc == null) return (-1, "无法启动 scp 进程");
        var stderrTask = proc.StandardError.ReadToEndAsync();
        // DB-TIME：scp 超时（60 分钟）——防大文件传输卡死
        try
        {
            using var cts = new CancellationTokenSource(TimeSpan.FromMinutes(60));
            await proc.WaitForExitAsync(cts.Token);
        }
        catch (OperationCanceledException)
        {
            try { proc.Kill(true); } catch { /* 已退出 */ }
            await proc.WaitForExitAsync();
            return (-1, "文件传输超时（60 分钟）");
        }
        return (proc.ExitCode, await stderrTask);
    }

    /// <summary>scp 从远程拉取文件到本地（下载备份用）</summary>
    private async Task<(int ExitCode, string Stderr)> RunScpPullAsync(string remotePath, string localPath)
    {
        var psi = new ProcessStartInfo
        {
            FileName = "scp",
            UseShellExecute = false,
            RedirectStandardOutput = true,
            RedirectStandardError = true
        };
        if (!string.IsNullOrWhiteSpace(RemoteSshKey)) { psi.ArgumentList.Add("-i"); psi.ArgumentList.Add(RemoteSshKey); }
        psi.ArgumentList.Add("-P"); psi.ArgumentList.Add(RemoteSshPort.ToString());
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("StrictHostKeyChecking=no");
        psi.ArgumentList.Add("-o"); psi.ArgumentList.Add("BatchMode=yes");
        psi.ArgumentList.Add($"{RemoteSshUser}@{RemoteSshHost}:{remotePath}");
        psi.ArgumentList.Add(localPath);
        using var proc = Process.Start(psi);
        if (proc == null) return (-1, "无法启动 scp 进程");
        var stderrTask = proc.StandardError.ReadToEndAsync();
        // DB-TIME：scp 超时（60 分钟）——防大文件传输卡死
        try
        {
            using var cts = new CancellationTokenSource(TimeSpan.FromMinutes(60));
            await proc.WaitForExitAsync(cts.Token);
        }
        catch (OperationCanceledException)
        {
            try { proc.Kill(true); } catch { /* 已退出 */ }
            await proc.WaitForExitAsync();
            return (-1, "文件传输超时（60 分钟）");
        }
        return (proc.ExitCode, await stderrTask);
    }
}
