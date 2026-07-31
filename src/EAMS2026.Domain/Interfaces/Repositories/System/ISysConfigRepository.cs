using EAMS2026.Domain.Entities.System;

namespace EAMS2026.Domain.Interfaces.Repositories.System;

public interface ISysConfigRepository
{
    Task<List<SysConfig>> GetAllAsync();
    Task<SysConfig?> GetByKeyAsync(string key);
    Task<bool> UpsertAsync(string key, string value, long? userId);
}
