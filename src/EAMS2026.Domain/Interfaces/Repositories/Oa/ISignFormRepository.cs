using EAMS2026.Domain.Common;
using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormRepository
{
    Task<SignForm?> GetByIdAsync(long id);
    Task<SignForm?> GetByFormNoAsync(string formNo);
    Task<PagedResult<SignForm>> QueryAsync(string? status, string? templateTypeCode, long? proposerId,
        string? keyword, DateTime? dateFrom, DateTime? dateTo,
        string? attender, string? receiver, string? customerInfo, string? reasonType, string? formNo, string? region,
        int page, int pageSize, string? attenderExact = null, string[]? attenderNames = null);
    Task<long> AddAsync(SignForm form);
    Task<bool> UpdateAsync(SignForm form);
    Task<bool> UpdateStatusAsync(long id, string status, string approvedBy, DateTime? approvedAt);
    Task<bool> SoftDeleteAsync(long id);
    Task<string> GenerateFormNoAsync();
    Task<string> GenerateCompanyCodeAsync(string attender, string customerInfo, string region = "", string dateStr = "");
}
