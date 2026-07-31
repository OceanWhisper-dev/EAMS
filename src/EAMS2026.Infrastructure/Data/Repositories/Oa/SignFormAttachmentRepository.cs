using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormAttachmentRepository : ISignFormAttachmentRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormAttachmentRepository(DbConnectionFactory db) { _db = db; }

    public async Task<long> AddAsync(SignFormAttachment attachment)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form_attachment (sign_form_id, file_name, file_type, file_size, file_data, uploaded_by, uploaded_at)
                    VALUES (@SignFormId, @FileName, @FileType, @FileSize, @FileData, @UploadedBy, @UploadedAt)
                    RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, attachment);
    }

    public async Task<List<SignFormAttachment>> GetBySignFormIdAsync(long signFormId)
    {
        using var conn = _db.CreateConnection();
        var sql = "SELECT id, sign_form_id AS SignFormId, file_name AS FileName, file_type AS FileType, file_size AS FileSize, uploaded_by AS UploadedBy, uploaded_at AS UploadedAt FROM oa_sign_form_attachment WHERE sign_form_id = @SignFormId ORDER BY uploaded_at";
        var rows = await conn.QueryAsync<SignFormAttachment>(sql, new { SignFormId = signFormId });
        return rows.ToList();
    }

    public async Task<SignFormAttachment?> GetByIdAsync(long id)
    {
        using var conn = _db.CreateConnection();
        var sql = "SELECT * FROM oa_sign_form_attachment WHERE id = @Id";
        return await conn.QueryFirstOrDefaultAsync<SignFormAttachment>(sql, new { Id = id });
    }

    public async Task<bool> DeleteAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync("DELETE FROM oa_sign_form_attachment WHERE id = @Id", new { Id = id }) > 0;
    }
}
