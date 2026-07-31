namespace EAMS2026.Domain.DTOs.System;

public class SysConfigDto
{
    public long Id { get; set; }
    public string ConfigKey { get; set; } = string.Empty;
    public string ConfigValue { get; set; } = string.Empty;
    public string Description { get; set; } = string.Empty;
}

public class SysConfigUpdateRequest
{
    public string ConfigValue { get; set; } = string.Empty;
}
