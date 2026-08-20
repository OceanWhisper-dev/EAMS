using Dapper;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormTemplateRepository : ISignFormTemplateRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormTemplateRepository(DbConnectionFactory db) { _db = db; }

    public async Task<SignFormTemplate?> GetByTemplateCodeAsync(string typeCode)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<SignFormTemplate>(
            "SELECT * FROM oa_sign_form_template WHERE template_code = @TypeCode", new { TypeCode = typeCode });
    }

    public async Task<IEnumerable<SignFormTemplate>> GetAllEnabledAsync()
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryAsync<SignFormTemplate>(
            "SELECT * FROM oa_sign_form_template WHERE is_enabled = TRUE ORDER BY template_code");
    }

    public async Task<IEnumerable<SignFormTemplate>> GetAllAsync()
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryAsync<SignFormTemplate>(
            "SELECT * FROM oa_sign_form_template ORDER BY template_code");
    }

    public async Task<long> AddAsync(SignFormTemplate template)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form_template (template_code, template_name, fields_config, layout_config,
                    layout_html, layout_css,
                    erp_read_config, erp_write_config, is_system, version, is_enabled, created_at, updated_at)
                    VALUES (@TemplateCode, @TemplateName, @FieldsConfig::jsonb, @LayoutConfig::jsonb,
                    @LayoutHtml, @LayoutCss,
                    COALESCE(@ErpReadConfig, '{}')::jsonb, COALESCE(@ErpWriteConfig, '{}')::jsonb,
                    @IsSystem, @Version, @IsEnabled, @CreatedAt, @UpdatedAt)
                    RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, template);
    }

    public async Task<bool> UpdateAsync(SignFormTemplate template)
    {
        using var conn = _db.CreateConnection();
        var sql = @"UPDATE oa_sign_form_template SET template_name=@TemplateName,
                    fields_config=@FieldsConfig::jsonb, layout_config=@LayoutConfig::jsonb,
                    layout_html=@LayoutHtml, layout_css=@LayoutCss,
                    erp_read_config=COALESCE(@ErpReadConfig, '{}')::jsonb,
                    erp_write_config=COALESCE(@ErpWriteConfig, '{}')::jsonb,
                    is_enabled=@IsEnabled, version=@Version, updated_at=@UpdatedAt
                    WHERE template_code=@TemplateCode";
        return await conn.ExecuteAsync(sql, template) > 0;
    }

    public async Task<bool> DeleteAsync(string typeCode)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "DELETE FROM oa_sign_form_template WHERE template_code = @TypeCode", new { TypeCode = typeCode }) > 0;
    }
}
