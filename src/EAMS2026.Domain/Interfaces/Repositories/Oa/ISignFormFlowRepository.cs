using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormFlowRepository
{
    Task<long> AddAsync(SignFormFlow flow);
    Task<List<SignFormFlow>> GetBySignFormIdAsync(long signFormId);
}
