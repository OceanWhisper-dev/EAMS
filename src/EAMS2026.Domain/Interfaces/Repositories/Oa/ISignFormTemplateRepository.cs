using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormTemplateRepository
{
    Task<SignFormTemplate?> GetByTemplateCodeAsync(string templateCode);
    Task<IEnumerable<SignFormTemplate>> GetAllEnabledAsync();
    Task<IEnumerable<SignFormTemplate>> GetAllAsync();
    Task<long> AddAsync(SignFormTemplate template);
    Task<bool> UpdateAsync(SignFormTemplate template);
    Task<bool> DeleteAsync(string templateCode);
}
