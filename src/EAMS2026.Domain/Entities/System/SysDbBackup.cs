namespace EAMS2026.Domain.Entities.System;

/// <summary>
/// 数据库备份历史记录（定时/手动 pg_dump 结果）
/// </summary>
public class SysDbBackup
{
    public long Id { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FilePath { get; set; } = string.Empty;
    public long FileSize { get; set; }
    /// <summary>success / failed</summary>
    public string Status { get; set; } = "success";
    public string Message { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public long CreatedBy { get; set; }
}
