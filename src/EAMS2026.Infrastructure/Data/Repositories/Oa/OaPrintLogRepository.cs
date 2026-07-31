using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class OaPrintLogRepository : IOaPrintLogRepository
{
    private readonly DbConnectionFactory _db;
    public OaPrintLogRepository(DbConnectionFactory db) { _db = db; }

    public async Task<long> AddAsync(OaPrintLog log)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_print_log (sign_form_id, print_template_id, printed_by, printed_by_name, printed_at)
                    VALUES (@SignFormId, @PrintTemplateId, @PrintedBy, @PrintedByName, @PrintedAt) RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, log);
    }

    public async Task<List<OaPrintLog>> GetBySignFormIdAsync(long signFormId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<OaPrintLog>(
            "SELECT * FROM oa_print_log WHERE sign_form_id=@Id ORDER BY printed_at DESC", new { Id = signFormId });
        return rows.ToList();
    }
}
