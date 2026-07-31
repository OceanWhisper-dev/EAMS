using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormContactMappingRepository : ISignFormContactMappingRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormContactMappingRepository(DbConnectionFactory db) { _db = db; }

    public async Task<List<SignFormContactMapping>> GetByTypeAsync(string contactType)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<SignFormContactMapping>(
            "SELECT * FROM oa_sign_form_contact_mapping WHERE contact_type=@Type ORDER BY sort_order",
            new { Type = contactType });
        return rows.ToList();
    }

    public async Task<List<SignFormContactMapping>> GetAllAsync()
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<SignFormContactMapping>(
            "SELECT * FROM oa_sign_form_contact_mapping ORDER BY contact_type, sort_order");
        return rows.ToList();
    }

    public async Task<long> AddAsync(SignFormContactMapping mapping)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form_contact_mapping (employee_id, contact_type, sort_order, display_name, department, created_at)
                    VALUES (@EmployeeId, @ContactType, @SortOrder, @DisplayName, @Department, @CreatedAt)
                    ON CONFLICT (COALESCE(NULLIF(employee_id, 0), -1), contact_type) DO UPDATE SET sort_order = @SortOrder, display_name = @DisplayName, department = @Department
                    RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, mapping);
    }

    public async Task<bool> DeleteAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "DELETE FROM oa_sign_form_contact_mapping WHERE id=@Id", new { Id = id }) > 0;
    }

    public async Task<bool> DeleteByEmployeeAndTypeAsync(long employeeId, string contactType)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "DELETE FROM oa_sign_form_contact_mapping WHERE employee_id=@EmployeeId AND contact_type=@ContactType",
            new { EmployeeId = employeeId, ContactType = contactType }) > 0;
    }
}
