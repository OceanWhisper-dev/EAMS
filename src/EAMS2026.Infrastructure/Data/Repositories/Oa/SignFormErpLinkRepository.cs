using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormErpLinkRepository : ISignFormErpLinkRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormErpLinkRepository(DbConnectionFactory db) { _db = db; }

    public async Task<long> AddAsync(SignFormErpLink link)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form_erp_link (sign_form_id, link_type, erp_table, erp_field, erp_key, erp_code,
                    action, sync_status, sync_result, sync_at, created_at)
                    VALUES (@SignFormId, @LinkType, @ErpTable, @ErpField, @ErpKey, @ErpCode,
                    @Action, @SyncStatus, @SyncResult::jsonb, @SyncAt, @CreatedAt) RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, link);
    }

    public async Task<List<SignFormErpLink>> GetBySignFormIdAsync(long signFormId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<SignFormErpLink>(
            "SELECT * FROM oa_sign_form_erp_link WHERE sign_form_id = @SignFormId ORDER BY created_at",
            new { SignFormId = signFormId });
        return rows.ToList();
    }

    public async Task<List<SignFormErpLink>> GetPendingSyncAsync()
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<SignFormErpLink>(
            "SELECT * FROM oa_sign_form_erp_link WHERE sync_status = 'pending' ORDER BY created_at LIMIT 50");
        return rows.ToList();
    }

    public async Task<bool> UpdateSyncStatusAsync(long id, string syncStatus, string? syncResult = null)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "UPDATE oa_sign_form_erp_link SET sync_status=@SyncStatus, sync_result=@SyncResult::jsonb, sync_at=NOW() WHERE id=@Id",
            new { Id = id, SyncStatus = syncStatus, SyncResult = syncResult }) > 0;
    }
}
