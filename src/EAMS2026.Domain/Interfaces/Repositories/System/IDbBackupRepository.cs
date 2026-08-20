using EAMS2026.Domain.Entities.System;

namespace EAMS2026.Domain.Interfaces.Repositories.System;

/// <summary>数据库备份历史仓储</summary>
public interface IDbBackupRepository
{
    /// <summary>插入一条备份记录（返回自增 id）</summary>
    Task<long> InsertAsync(SysDbBackup record);

    /// <summary>按 id 查询备份记录（恢复时取文件路径）</summary>
    Task<SysDbBackup?> GetByIdAsync(long id);

    /// <summary>分页查询备份历史（按时间倒序）</summary>
    Task<(List<SysDbBackup> Rows, int Total)> ListAsync(int page, int pageSize);

    /// <summary>按保留份数清理最旧备份（保留最近 keep 份，返回删除数量）</summary>
    Task<int> DeleteOldAsync(int keep);
}
