using EAMS2026.Domain.Entities.Oa;

namespace EAMS2026.Domain.Interfaces.Repositories.Oa;

public interface ISignFormAttachmentRepository
{
    Task<long> AddAsync(SignFormAttachment attachment);
    Task<List<SignFormAttachment>> GetBySignFormIdAsync(long signFormId);
    Task<SignFormAttachment?> GetByIdAsync(long id);
    Task<bool> DeleteAsync(long id);
}
