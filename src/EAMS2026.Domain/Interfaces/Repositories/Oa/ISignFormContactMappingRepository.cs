using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormContactMappingRepository
{
    Task<List<SignFormContactMapping>> GetByTypeAsync(string contactType);
    Task<List<SignFormContactMapping>> GetAllAsync();
    Task<long> AddAsync(SignFormContactMapping mapping);
    Task<bool> DeleteAsync(long id);
    Task<bool> DeleteByEmployeeAndTypeAsync(long employeeId, string contactType);
}
