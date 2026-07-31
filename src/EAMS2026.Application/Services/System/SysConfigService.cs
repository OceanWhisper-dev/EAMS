using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Interfaces.Repositories.System;

namespace EAMS2026.Application.Services.System;

public class SysConfigService : ISysConfigService
{
    private readonly ISysConfigRepository _repo;
    public SysConfigService(ISysConfigRepository repo) { _repo = repo; }

    public async Task<List<SysConfigDto>> GetAllAsync()
    {
        var list = await _repo.GetAllAsync();
        return list.Select(c => new SysConfigDto
        {
            Id = c.Id,
            ConfigKey = c.ConfigKey,
            ConfigValue = c.ConfigValue,
            Description = c.Description
        }).ToList();
    }

    public async Task<(bool Success, string Message)> UpdateAsync(string key, string value, long userId)
    {
        var exists = await _repo.GetByKeyAsync(key);
        if (exists == null) return (false, $"配置项 '{key}' 不存在");
        await _repo.UpsertAsync(key, value, userId);
        return (true, "配置已更新");
    }
}
