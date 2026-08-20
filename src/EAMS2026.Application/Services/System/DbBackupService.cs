using System.IO;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Interfaces.Repositories.System;

namespace EAMS2026.Application.Services.System;

/// <summary>数据库备份服务（DB-BACKUP 功能）：配置读写 + 手动备份 + 历史查询</summary>
public class DbBackupService : IDbBackupService
{
    private readonly ISysConfigRepository _configRepo;
    private readonly IDbBackupRepository _backupRepo;
    private readonly IBackupExecutor _executor;

    public DbBackupService(ISysConfigRepository configRepo, IDbBackupRepository backupRepo, IBackupExecutor executor)
    {
        _configRepo = configRepo;
        _backupRepo = backupRepo;
        _executor = executor;
    }

    private static async Task<string> GetConfigAsync(ISysConfigRepository repo, string key, string defaultValue)
    {
        var cfg = await repo.GetByKeyAsync(key);
        return string.IsNullOrWhiteSpace(cfg?.ConfigValue) ? defaultValue : cfg.ConfigValue;
    }

    public async Task<DbBackupConfigDto> GetConfigAsync()
    {
        return new DbBackupConfigDto
        {
            Enabled = await GetConfigAsync(_configRepo, "db_backup.enabled", "false"),
            Time = await GetConfigAsync(_configRepo, "db_backup.time", "03:00"),
            Retention = await GetConfigAsync(_configRepo, "db_backup.retention", "7"),
            Path = await GetConfigAsync(_configRepo, "db_backup.path", ""),
            RemoteDir = await GetConfigAsync(_configRepo, "db_backup.remote_dir", ""),
            PgDumpPath = await GetConfigAsync(_configRepo, "db_backup.pg_dump_path", ""),
            LastRunAt = await GetConfigAsync(_configRepo, "db_backup.last_run", ""),
            LastResult = await GetConfigAsync(_configRepo, "db_backup.last_result", "")
        };
    }

    public async Task<(bool Success, string Message)> UpdateConfigAsync(DbBackupConfigDto dto, long userId)
    {
        if (string.IsNullOrWhiteSpace(dto.Time) || !TimeSpan.TryParse(dto.Time, out _))
            return (false, "定时时刻格式应为 HH:mm");
        if (!int.TryParse(dto.Retention, out var r) || r < 1 || r > 90)
            return (false, "保留份数应为 1~90 的整数");

        await _configRepo.UpsertAsync("db_backup.enabled", dto.Enabled == "true" ? "true" : "false", userId);
        await _configRepo.UpsertAsync("db_backup.time", dto.Time.Trim(), userId);
        await _configRepo.UpsertAsync("db_backup.retention", r.ToString(), userId);
        await _configRepo.UpsertAsync("db_backup.path", dto.Path?.Trim() ?? "", userId);
        await _configRepo.UpsertAsync("db_backup.remote_dir", dto.RemoteDir?.Trim() ?? "", userId);
        await _configRepo.UpsertAsync("db_backup.pg_dump_path", dto.PgDumpPath?.Trim() ?? "", userId);
        return (true, "备份配置已保存");
    }

    public async Task<(bool Success, string Message)> RunNowAsync(long userId)
        => await _executor.RunOnceAsync(userId);

    public async Task<(bool Success, string Message)> RestoreAsync(long backupId, long userId)
        => await _executor.RestoreAsync(backupId, userId);

    public async Task<(bool Success, string Message, string FileName)> UploadAsync(Stream stream, string originalFileName, long userId)
    {
        // 校验扩展名与大小（跨环境恢复：仅 .dump/.backup 自定义格式）
        var ext = Path.GetExtension(originalFileName).ToLowerInvariant();
        if (ext is not (".dump" or ".backup" or ".gz" or ""))
            return (false, "仅支持 pg_dump 自定义格式文件（.dump / .backup）", "");
        if (stream.Length > 2L * 1024 * 1024 * 1024)
            return (false, "备份文件超过 2GB 上限", "");

        // Q4 修复：文件名 sanitize——去除路径成分并替换 Windows 非法字符（\/:*?"<>| 与控制字符），
        // 防中文/特殊字符原样保留导致 File.Create 失败（文件名非法时降级为通用名）
        var safeName = SanitizeFileName(Path.GetFileName(originalFileName));
        var fileName = $"upload_{DateTime.Now:yyyyMMdd_HHmmssfff}_{safeName}";
        var dir = Path.Combine(AppContext.BaseDirectory, "backups");
        Directory.CreateDirectory(dir);
        var fullPath = Path.Combine(dir, fileName);
        await using (var fs = File.Create(fullPath))
        {
            await stream.CopyToAsync(fs);
        }

        // DB-CLEAN 修复：上传文件记录进 sys_db_backups（status=uploaded），
        // 随保留策略 DeleteOldAsync 一并清理（含物理文件），避免 upload_ 文件无限累积。
        var size = new FileInfo(fullPath).Length;
        await _backupRepo.InsertAsync(new EAMS2026.Domain.Entities.System.SysDbBackup
        {
            FileName = fileName, FilePath = fullPath, FileSize = size,
            Status = "uploaded", Message = "跨环境恢复上传（待检查/恢复）", CreatedBy = userId
        });
        return (true, "上传成功", fileName);
    }

    public async Task<DbBackupCheckResultDto> CheckUploadAsync(string fileName)
        => await _executor.CheckUploadAsync(fileName);

    public async Task<(bool Success, string Message)> RestoreUploadAsync(string fileName, long userId)
        => await _executor.RestoreUploadAsync(fileName, userId);

    /// <summary>文件名 sanitize：替换 Windows 非法字符（\/:*?"&lt;&gt;|）与控制字符、压缩空白；空结果降级为 backup</summary>
    private static string SanitizeFileName(string name)
    {
        if (string.IsNullOrWhiteSpace(name)) return "backup";
        var cleaned = new string(name
            .Where(c => !char.IsControl(c) && c is not ('/' or '\\' or ':' or '*' or '?' or '"' or '<' or '>' or '|'))
            .ToArray())
            .Trim();
        return string.IsNullOrWhiteSpace(cleaned) ? "backup" : cleaned;
    }

    public async Task<(bool Success, string FilePath, string FileName)> DownloadAsync(long backupId, long userId)
        => await _executor.PrepareDownloadAsync(backupId, userId);

    public async Task<(List<DbBackupHistoryDto> Rows, int Total)> GetHistoryAsync(int page, int pageSize)
    {
        var (rows, total) = await _backupRepo.ListAsync(page, pageSize);
        var dto = rows.Select(r => new DbBackupHistoryDto
        {
            Id = r.Id, FileName = r.FileName, FileSize = r.FileSize,
            Status = r.Status, Message = r.Message, CreatedAt = r.CreatedAt
        }).ToList();
        return (dto, total);
    }
}
