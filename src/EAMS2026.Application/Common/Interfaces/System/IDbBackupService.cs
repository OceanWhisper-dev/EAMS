using EAMS2026.Domain.DTOs.System;

namespace EAMS2026.Application.Common.Interfaces.System;

/// <summary>数据库备份服务（DB-BACKUP 功能）</summary>
public interface IDbBackupService
{
    /// <summary>读取备份配置（含上次执行时间/结果，供设置页回显）</summary>
    Task<DbBackupConfigDto> GetConfigAsync();

    /// <summary>保存备份配置（写入 sys_config）</summary>
    Task<(bool Success, string Message)> UpdateConfigAsync(DbBackupConfigDto dto, long userId);

    /// <summary>手动立即执行一次备份</summary>
    Task<(bool Success, string Message)> RunNowAsync(long userId);

    /// <summary>从备份历史恢复数据库（pg_restore 覆盖，恢复前自动备份当前库）</summary>
    Task<(bool Success, string Message)> RestoreAsync(long backupId, long userId);

    /// <summary>跨环境恢复：保存上传的 .dump 备份文件（返回文件名，供检查/恢复；记录历史随保留策略清理）</summary>
    Task<(bool Success, string Message, string FileName)> UploadAsync(Stream stream, string originalFileName, long userId);

    /// <summary>跨环境恢复：检查上传的备份文件</summary>
    Task<DbBackupCheckResultDto> CheckUploadAsync(string fileName);

    /// <summary>跨环境恢复：按上传文件执行恢复</summary>
    Task<(bool Success, string Message)> RestoreUploadAsync(string fileName, long userId);

    /// <summary>下载备份文件（返回 (文件路径, 文件名)；远程模式由 executor 拉回本地临时文件）</summary>
    Task<(bool Success, string FilePath, string FileName)> DownloadAsync(long backupId, long userId);

    /// <summary>分页查询备份历史</summary>
    Task<(List<DbBackupHistoryDto> Rows, int Total)> GetHistoryAsync(int page, int pageSize);
}
