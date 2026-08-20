using System.IO;
using Dapper;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.System;

/// <summary>数据库备份历史仓储（DB-BACKUP 功能）</summary>
public class DbBackupRepository : IDbBackupRepository
{
    private readonly DbConnectionFactory _db;
    public DbBackupRepository(DbConnectionFactory db) { _db = db; }

    public async Task<long> InsertAsync(SysDbBackup record)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO sys_db_backups (file_name, file_path, file_size, status, message, created_at, created_by)
                    VALUES (@FileName, @FilePath, @FileSize, @Status, @Message, NOW(), @CreatedBy)
                    RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, record);
    }

    public async Task<SysDbBackup?> GetByIdAsync(long id)
    {
        using var conn = _db.CreateConnection();
        var sql = @"SELECT id, file_name AS FileName, file_path AS FilePath, file_size AS FileSize,
                           status AS Status, message AS Message, created_at AS CreatedAt, created_by AS CreatedBy
                    FROM sys_db_backups WHERE id = @Id";
        return await conn.QueryFirstOrDefaultAsync<SysDbBackup>(sql, new { Id = id });
    }

    public async Task<(List<SysDbBackup> Rows, int Total)> ListAsync(int page, int pageSize)
    {
        using var conn = _db.CreateConnection();
        var total = await conn.ExecuteScalarAsync<int>("SELECT COUNT(1) FROM sys_db_backups");
        var rows = await conn.QueryAsync<SysDbBackup>(
            @"SELECT id, file_name AS FileName, file_path AS FilePath, file_size AS FileSize,
                     status AS Status, message AS Message, created_at AS CreatedAt, created_by AS CreatedBy
              FROM sys_db_backups
              ORDER BY created_at DESC, id DESC
              LIMIT @Limit OFFSET @Offset",
            new { Limit = pageSize, Offset = (page - 1) * pageSize });
        return (rows.ToList(), total);
    }

    public async Task<int> DeleteOldAsync(int keep)
    {
        using var conn = _db.CreateConnection();
        // DB-CLEAN 修复：清理超出保留份数的记录时，同时删除对应物理备份文件
        // （含 upload_*.dump 上传文件——它们也记录在 sys_db_backups 随保留策略清理，避免磁盘无限累积）
        var doomed = (await conn.QueryAsync<SysDbBackup>(
            @"SELECT id, file_name AS FileName, file_path AS FilePath, file_size AS FileSize,
                     status AS Status, message AS Message, created_at AS CreatedAt, created_by AS CreatedBy
              FROM sys_db_backups
              WHERE id NOT IN (
                  SELECT id FROM sys_db_backups
                  ORDER BY created_at DESC, id DESC
                  LIMIT @Keep
              )",
            new { Keep = keep })).ToList();

        var deleted = 0;
        foreach (var d in doomed)
        {
            try
            {
                if (File.Exists(d.FilePath))
                    File.Delete(d.FilePath);
            }
            catch (IOException)
            {
                // 文件被占用（如正在下载）时跳过删除，仅删记录；下次清理重试
            }
            deleted += await conn.ExecuteAsync("DELETE FROM sys_db_backups WHERE id = @Id", new { d.Id });
        }
        return deleted;
    }
}
