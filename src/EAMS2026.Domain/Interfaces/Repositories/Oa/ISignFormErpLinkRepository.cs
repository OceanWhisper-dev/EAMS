using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormErpLinkRepository
{
    Task<long> AddAsync(SignFormErpLink link);
    Task<List<SignFormErpLink>> GetBySignFormIdAsync(long signFormId);
    Task<List<SignFormErpLink>> GetPendingSyncAsync();
    Task<bool> UpdateSyncStatusAsync(long id, string syncStatus, string? syncResult = null);
}
