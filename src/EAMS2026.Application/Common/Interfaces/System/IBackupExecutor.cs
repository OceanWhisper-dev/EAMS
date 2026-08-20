using EAMS2026.Domain.DTOs.System;

namespace EAMS2026.Application.Common.Interfaces.System;

/// <summary>
/// 数据库备份执行器（DB-BACKUP 功能）：执行 pg_dump 备份并记录历史/清理。
/// 由 Application 服务与 Infrastructure 定时服务共用。
/// </summary>
public interface IBackupExecutor
{
    /// <summary>执行一次数据库备份（pg_dump 自定义格式）。返回 (是否成功, 提示信息)。</summary>
    Task<(bool Success, string Message)> RunOnceAsync(long operatorId);

    /// <summary>从备份历史恢复数据库（pg_restore -F c，覆盖当前库；恢复前自动备份当前库）。</summary>
    Task<(bool Success, string Message)> RestoreAsync(long backupId, long operatorId);

    /// <summary>跨环境恢复：检查上传的备份文件（pg_restore --list，不连接数据库）</summary>
    Task<DbBackupCheckResultDto> CheckUploadAsync(string fileName);

    /// <summary>跨环境恢复：按上传文件执行恢复（pg_restore -F c，覆盖当前库；恢复前自动备份当前库）</summary>
    Task<(bool Success, string Message)> RestoreUploadAsync(string fileName, long operatorId);

    /// <summary>下载备份：取备份记录并准备本地可读文件（远程模式先 scp 拉回临时文件；本地模式校验存在）</summary>
    Task<(bool Success, string LocalPath, string FileName)> PrepareDownloadAsync(long backupId, long operatorId);
}
