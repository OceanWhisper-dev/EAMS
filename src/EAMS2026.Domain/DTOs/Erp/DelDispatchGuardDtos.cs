namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 发货单删除保护状态
/// </summary>
public class DelDispatchStatusDto
{
    /// <summary>触发器是否存在</summary>
    public bool TriggerExists { get; set; }

    /// <summary>保护是否启用（true=禁止删除发货单, false=允许删除）</summary>
    public bool IsProtectionEnabled { get; set; }

    /// <summary>目标数据库名（如 UFDATA_008_2026）</summary>
    public string Database { get; set; } = string.Empty;

    /// <summary>触发器名</summary>
    public string TriggerName { get; set; } = string.Empty;

    /// <summary>错误信息（读取失败时填充，如数据源未配置、ERP 不可达）</summary>
    public string? ErrorMessage { get; set; }
}

/// <summary>
/// 切换预览（变更摘要，不执行）
/// </summary>
public class DelDispatchPreviewDto
{
    /// <summary>目标状态（true=禁止删除, false=允许删除）</summary>
    public bool TargetProtectionEnabled { get; set; }

    /// <summary>当前状态</summary>
    public bool CurrentProtectionEnabled { get; set; }

    /// <summary>将修改的 RAISERROR 行数</summary>
    public int ChangedCount { get; set; }

    /// <summary>变更后的 RAISERROR 行内容摘要</summary>
    public List<string> ChangedLines { get; set; } = new();

    /// <summary>文本摘要（如：第 3 行 RAISERROR 将被取消注释，启用禁止删除）</summary>
    public string Summary { get; set; } = string.Empty;
}

/// <summary>
/// 切换/创建结果
/// </summary>
public class DelDispatchResult
{
    public bool Success { get; set; }
    public string? Message { get; set; }

    public static DelDispatchResult Ok(string? message = null)
        => new() { Success = true, Message = message ?? "操作成功" };

    public static DelDispatchResult Fail(string message)
        => new() { Success = false, Message = message };
}
