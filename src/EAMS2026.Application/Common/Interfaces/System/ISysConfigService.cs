using EAMS2026.Domain.DTOs.System;

namespace EAMS2026.Application.Common.Interfaces.System;

public interface ISysConfigService
{
    Task<List<SysConfigDto>> GetAllAsync();
    Task<(bool Success, string Message)> UpdateAsync(string key, string value, long userId);
}
