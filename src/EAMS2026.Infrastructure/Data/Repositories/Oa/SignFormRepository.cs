using Dapper;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Infrastructure.Data;
using System.Text;

namespace EAMS2026.Infrastructure.Data.Repositories.Oa;

public class SignFormRepository : ISignFormRepository
{
    private readonly DbConnectionFactory _db;
    public SignFormRepository(DbConnectionFactory db) { _db = db; }

    public async Task<SignForm?> GetByIdAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<SignForm>(
            "SELECT * FROM oa_sign_form WHERE id = @Id AND is_deleted = FALSE", new { Id = id });
    }

    public async Task<SignForm?> GetByFormNoAsync(string formNo)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<SignForm>(
            "SELECT * FROM oa_sign_form WHERE form_no = @FormNo AND is_deleted = FALSE", new { FormNo = formNo });
    }

    public async Task<PagedResult<SignForm>> QueryAsync(string? status, string? templateTypeCode, long? proposerId,
        string? keyword, DateTime? dateFrom, DateTime? dateTo,
        string? attender, string? receiver, string? customerInfo, string? reasonType, string? formNo, string? region,
        int page, int pageSize, string? attenderExact = null, string[]? attenderNames = null)
    {
        using var conn = _db.CreateConnection();
        var dp = new DynamicParameters();
        var where = new List<string> { "is_deleted = FALSE" };

        if (!string.IsNullOrEmpty(status)) { where.Add("status = @Status"); dp.Add("Status", status); }
        if (!string.IsNullOrEmpty(templateTypeCode)) { where.Add("template_code = @TemplateTypeCode"); dp.Add("TemplateTypeCode", templateTypeCode); }
        if (proposerId.HasValue) { where.Add("proposer_id = @ProposerId"); dp.Add("ProposerId", proposerId.Value); }
        if (!string.IsNullOrEmpty(keyword))
        {
            where.Add("(title ILIKE @Keyword OR form_no ILIKE @Keyword OR proposer_name ILIKE @Keyword)");
            dp.Add("Keyword", $"%{keyword}%");
        }
        if (dateFrom.HasValue) { where.Add("form_date >= @DateFrom"); dp.Add("DateFrom", dateFrom.Value); }
        if (dateTo.HasValue) { where.Add("form_date < @DateTo"); dp.Add("DateTo", dateTo.Value.AddDays(1)); }
        if (!string.IsNullOrEmpty(attender)) { where.Add("attender ILIKE @Attender"); dp.Add("Attender", $"%{attender}%"); }
        // 数据权限：业务员强制精确匹配本人（attenderExact 非空时叠加，非业务员传 null 不影响）
        if (!string.IsNullOrEmpty(attenderExact)) { where.Add("attender = @AttenderExact"); dp.Add("AttenderExact", attenderExact); }
        // 数据权限：按目标姓名集合过滤（DataPermissionContext 解析的部门/员工/销售员 → 姓名集合）
        if (attenderNames is { Length: > 0 })
        {
            where.Add("attender = ANY(@AttenderNames)");
            dp.Add("AttenderNames", attenderNames);
        }
        if (!string.IsNullOrEmpty(receiver)) { where.Add("receiver ILIKE @Receiver"); dp.Add("Receiver", $"%{receiver}%"); }
        if (!string.IsNullOrEmpty(customerInfo)) { where.Add("customer_info ILIKE @CustomerInfo"); dp.Add("CustomerInfo", $"%{customerInfo}%"); }
        if (!string.IsNullOrEmpty(reasonType)) { where.Add("content_data->>'reasonType' ILIKE @ReasonType"); dp.Add("ReasonType", $"%{reasonType}%"); }
        if (!string.IsNullOrEmpty(formNo)) { where.Add("form_no ILIKE @FormNo"); dp.Add("FormNo", $"%{formNo}%"); }
        if (!string.IsNullOrEmpty(region))
        {
            where.Add("company_code LIKE @Region");
            dp.Add("Region", region == "local" ? "J%" : "W%");
        }

        var whereClause = "WHERE " + string.Join(" AND ", where);
        var total = await conn.ExecuteScalarAsync<int>($"SELECT COUNT(1) FROM oa_sign_form {whereClause}", dp);

        dp.Add("Offset", (page - 1) * pageSize);
        dp.Add("PageSize", pageSize);
        var items = await conn.QueryAsync<SignForm>(
            $"SELECT * FROM oa_sign_form {whereClause} ORDER BY form_date DESC NULLS LAST, created_at DESC OFFSET @Offset LIMIT @PageSize", dp);

        return new PagedResult<SignForm>(items, total, page, pageSize);
    }

    public async Task<long> AddAsync(SignForm form)
    {
        using var conn = _db.CreateConnection();
        var sql = @"INSERT INTO oa_sign_form (form_no, template_code, title, content_data,
                    proposer_id, proposer_name, company_code, receiver, attender, cc_list,
                    brand_continuation, price_continuation, limit_order_no, shipping_address, freight_payer,
                    customer_info, form_date,
                    status, created_by, created_at, updated_by, updated_at)
                    VALUES (@FormNo, @TemplateCode, @Title, @ContentData::jsonb, @ProposerId, @ProposerName,
                    @CompanyCode, @Receiver, @Attender, @CcList,
                    @BrandContinuation::jsonb, @PriceContinuation::jsonb, @LimitOrderNo, @ShippingAddress, @FreightPayer,
                    @CustomerInfo, @FormDate,
                    @Status, @CreatedBy, @CreatedAt, @UpdatedBy, @UpdatedAt) RETURNING id";
        return await conn.ExecuteScalarAsync<long>(sql, form);
    }

    public async Task<bool> UpdateAsync(SignForm form)
    {
        using var conn = _db.CreateConnection();
        var sql = @"UPDATE oa_sign_form SET title=@Title, content_data=@ContentData::jsonb,
                    company_code=@CompanyCode, receiver=@Receiver, attender=@Attender, cc_list=@CcList,
                    brand_continuation=@BrandContinuation::jsonb, price_continuation=@PriceContinuation::jsonb,
                    limit_order_no=@LimitOrderNo, shipping_address=@ShippingAddress, freight_payer=@FreightPayer,
                    form_date=@FormDate,
                    status=@Status, approved_by=@ApprovedBy, approved_at=@ApprovedAt,
                    updated_by=@UpdatedBy, updated_at=@UpdatedAt
                    WHERE id=@Id AND is_deleted=FALSE";
        return await conn.ExecuteAsync(sql, form) > 0;
    }

    public async Task<bool> UpdateStatusAsync(long id, string status, string approvedBy, DateTime? approvedAt)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "UPDATE oa_sign_form SET status=@Status, approved_by=@ApprovedBy, approved_at=@ApprovedAt, updated_at=NOW() WHERE id=@Id AND is_deleted=FALSE",
            new { Id = id, Status = status, ApprovedBy = approvedBy, ApprovedAt = approvedAt }) > 0;
    }

    public async Task<bool> SoftDeleteAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "UPDATE oa_sign_form SET is_deleted=TRUE, updated_at=NOW() WHERE id=@Id", new { Id = id }) > 0;
    }

    public async Task<string> GenerateFormNoAsync()
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<string>("SELECT generate_oa_sign_form_no()") ?? "";
    }

    public async Task<string> GenerateCompanyCodeAsync(string attender, string customerInfo, string region = "", string dateStr = "")
    {
        using var conn = _db.CreateConnection();
        var dateParam = string.IsNullOrEmpty(dateStr) ? null : dateStr;
        return await conn.ExecuteScalarAsync<string>(
            "SELECT generate_oa_company_code(@Attender, @CustomerInfo, @Region, @DateStr::DATE)",
            new { Attender = string.IsNullOrEmpty(attender) ? null : attender, CustomerInfo = customerInfo ?? "", Region = region ?? "", DateStr = dateParam }) ?? "";
    }
}
