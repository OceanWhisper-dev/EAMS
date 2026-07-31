using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface IOaPrintTemplateRepository
{
    Task<List<OaPrintTemplate>> GetByFormTypeAsync(string formTypeCode);
    Task<OaPrintTemplate?> GetByIdAsync(long id);
    Task<OaPrintTemplate?> GetDefaultByFormTypeAsync(string formTypeCode);
    Task<long> AddAsync(OaPrintTemplate tpl);
    Task<bool> UpdateAsync(OaPrintTemplate tpl);
    Task<bool> DeleteAsync(long id);
}
