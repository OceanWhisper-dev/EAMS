namespace EAMS2026.Domain.Entities.System;

/// <summary>
/// 系统配置 — 键值对存储
/// </summary>
public class SysConfig
{
    public long Id { get; set; }
    public string ConfigKey { get; set; } = string.Empty;
    public string ConfigValue { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
    public long? UpdatedBy { get; set; }
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
