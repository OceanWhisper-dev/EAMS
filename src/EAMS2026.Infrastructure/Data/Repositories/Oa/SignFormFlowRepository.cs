using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormFlowRepository : ISignFormFlowRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormFlowRepository(DbConnectionFactory db) { _db = db; }

    public async Task<long> AddAsync(SignFormFlow flow)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form_flow (sign_form_id, user_id, user_name, role_type, action, comment, operated_at)
                    VALUES (@SignFormId, @UserId, @UserName, @RoleType, @Action, @Comment, @OperatedAt) RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, flow);
    }

    public async Task<List<SignFormFlow>> GetBySignFormIdAsync(long signFormId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<SignFormFlow>(
            "SELECT * FROM oa_sign_form_flow WHERE sign_form_id = @SignFormId ORDER BY operated_at",
            new { SignFormId = signFormId });
        return rows.ToList();
    }
}
