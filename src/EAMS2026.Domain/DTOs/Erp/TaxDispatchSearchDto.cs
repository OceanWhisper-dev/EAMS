namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 发货单搜索参数（核销弹窗"发货单搜索"tab：按发货单号/客户信息查询，勾选后与当前税票核销）
/// </summary>
public class TaxDispatchSearchParam
{
    /// <summary>发货单号（模糊匹配）</summary>
    public string? CdlCode { get; set; }
    /// <summary>客户信息（客户名称/编码模糊匹配）</summary>
    public string? CusName { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

/// <summary>
/// 发货单搜索结果行（U8 DispatchList 主表 + 明细金额合计）
/// </summary>
public class TaxDispatchSearchRowDto
{
    public long Dlid { get; set; }
    public string CDLCode { get; set; } = string.Empty;
    public string CCusCode { get; set; } = string.Empty;
    public string CCusName { get; set; } = string.Empty;
    public DateTime? DDate { get; set; }
    /// <summary>发货单金额（DispatchLists.iSum 之和）</summary>
    public decimal? ErpJe { get; set; }
    /// <summary>自定义字段12（税票号，非空=已开票）</summary>
    public string? CDefine12 { get; set; }
    /// <summary>分页总行数（COUNT(*) OVER() 窗口函数返回，仅第一行有效；非 DB 列）</summary>
    public long? TotalCount { get; set; }
    /// <summary>是否已核销（本地 erp_tax_ref_erp 中存在 b_verification=true 关联，勾选核销时禁用）</summary>
    public bool Verified { get; set; }
}
