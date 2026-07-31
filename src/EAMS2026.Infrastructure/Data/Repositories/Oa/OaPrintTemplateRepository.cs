using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class OaPrintTemplateRepository : IOaPrintTemplateRepository
{
    private readonly DbConnectionFactory _db;
    public OaPrintTemplateRepository(DbConnectionFactory db) { _db = db; }

    public async Task<List<OaPrintTemplate>> GetByFormTypeAsync(string formTypeCode)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<OaPrintTemplate>(
            "SELECT * FROM oa_print_template WHERE sign_form_type_code=@Code AND is_enabled=TRUE ORDER BY is_default DESC, template_code",
            new { Code = formTypeCode });
        return rows.ToList();
    }

    public async Task<OaPrintTemplate?> GetByIdAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<OaPrintTemplate>(
            "SELECT * FROM oa_print_template WHERE id=@Id", new { Id = id });
    }

    public async Task<OaPrintTemplate?> GetDefaultByFormTypeAsync(string formTypeCode)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<OaPrintTemplate>(
            "SELECT * FROM oa_print_template WHERE sign_form_type_code=@Code AND is_default=TRUE AND is_enabled=TRUE LIMIT 1",
            new { Code = formTypeCode });
    }

    public async Task<long> AddAsync(OaPrintTemplate tpl)
    {
        using var conn = _db.CreateConnection();
        if (tpl.IsDefault)
            await conn.ExecuteAsync("UPDATE oa_print_template SET is_default=FALSE WHERE sign_form_type_code=@Code", new { Code = tpl.SignFormTypeCode });
        var sql = @"INSERT INTO oa_print_template (template_code, template_name, sign_form_type_code, is_default, content_html, is_enabled, created_at, updated_at)
                    VALUES (@TemplateCode, @TemplateName, @SignFormTypeCode, @IsDefault, @ContentHtml, @IsEnabled, @CreatedAt, @UpdatedAt) RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, tpl);
    }

    public async Task<bool> UpdateAsync(OaPrintTemplate tpl)
    {
        using var conn = _db.CreateConnection();
        if (tpl.IsDefault)
            await conn.ExecuteAsync("UPDATE oa_print_template SET is_default=FALSE WHERE sign_form_type_code=@Code AND id != @Id",
                new { Code = tpl.SignFormTypeCode, Id = tpl.Id });
        var sql = @"UPDATE oa_print_template SET template_name=@TemplateName, is_default=@IsDefault,
                    content_html=@ContentHtml, is_enabled=@IsEnabled, updated_at=@UpdatedAt WHERE id=@Id";
        return await conn.ExecuteAsync(sql, tpl) > 0;
    }

    public async Task<bool> DeleteAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync("DELETE FROM oa_print_template WHERE id=@Id", new { Id = id }) > 0;
    }
}
