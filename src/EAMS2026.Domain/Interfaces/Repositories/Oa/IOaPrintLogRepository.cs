using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface IOaPrintLogRepository
{
    Task<long> AddAsync(OaPrintLog log);
    Task<List<OaPrintLog>> GetBySignFormIdAsync(long signFormId);
}
