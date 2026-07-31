using Dapper;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.System;

public class SysConfigRepository : ISysConfigRepository
{
    private readonly DbConnectionFactory _db;
    public SysConfigRepository(DbConnectionFactory db) { _db = db; }

    public async Task<List<SysConfig>> GetAllAsync()
    {
        using var conn = _db.CreateConnection();
        var sql = "SELECT id, config_key AS ConfigKey, config_value AS ConfigValue, description AS Description, updated_by AS UpdatedBy, updated_at AS UpdatedAt FROM sys_config ORDER BY config_key";
        var rows = await conn.QueryAsync<SysConfig>(sql);
        return rows.ToList();
    }

    public async Task<SysConfig?> GetByKeyAsync(string key)
    {
        using var conn = _db.CreateConnection();
        var sql = "SELECT id, config_key AS ConfigKey, config_value AS ConfigValue, description AS Description, updated_by AS UpdatedBy, updated_at AS UpdatedAt FROM sys_config WHERE config_key = @Key";
        return await conn.QueryFirstOrDefaultAsync<SysConfig>(sql, new { Key = key });
    }

    public async Task<bool> UpsertAsync(string key, string value, long? userId)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO sys_config (config_key, config_value, updated_by, updated_at)
                    VALUES (@Key, @Value, @UserId, NOW())
                    ON CONFLICT (config_key)
                    DO UPDATE SET config_value = @Value, updated_by = @UserId, updated_at = NOW()";
        return await conn.ExecuteAsync(sql, new { Key = key, Value = value, UserId = userId }) > 0;
    }
}
