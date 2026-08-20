using System.Text.Json.Serialization;

namespace EAMS2026.Domain.DTOs.Erp.Report;

/// <summary>
/// 报表执行结果
/// </summary>
public class ReportExecuteResult
{
    public List<ReportColumnDto> Columns { get; set; } = new();
    public List<Dictionary<string, object?>> Rows { get; set; } = new();
    /// <summary>本页汇总（分页时基于当前页 result.Rows 计算；S-TOTAL 语义）</summary>
    public Dictionary<string, object?>? Summary { get; set; }
    /// <summary>
    /// S-TOTAL 修复：本次查询总体汇总（分页时基于全量数据计算，与 Summary 本页汇总并存）。
    /// 无分页时与 Summary 相同；分页且报表字段配置了 SummaryType 时由后端额外全量查询计算。
    /// </summary>
    public Dictionary<string, object?>? TotalSummary { get; set; }
    /// <summary>
    /// 内部字段：分页时额外查询的全量数据行（M-TOTAL 修复：供 ExecuteQueryInternal 按字段
    /// SummaryType 重算 TotalSummary，如 month_count 跨年月数）。仅服务内部使用，不序列化给前端。
    /// </summary>
    [JsonIgnore]
    public List<Dictionary<string, object?>>? TotalRows { get; set; }
    public ReportPaginationResult? Pagination { get; set; }
    public ReportExecutionInfo? ExecutionInfo { get; set; }
}

public class ReportColumnDto
{
    public string Field { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Type { get; set; } = "string";
    public int Width { get; set; }
    public string Align { get; set; } = "left";
    public bool IsSortable { get; set; } = true;
    public string? SummaryType { get; set; }
    public string? FormatPattern { get; set; }
}

public class ReportPaginationResult
{
    public int Page { get; set; }
    public int PageSize { get; set; }
    public int Total { get; set; }
}

public class ReportExecutionInfo
{
    public int DurationMs { get; set; }
    public int RowCount { get; set; }
}