namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 单据查询参数
/// </summary>
public class VouchQueryParam
{
    public string? CusCode { get; set; }
    public string? CusName { get; set; }
    public string? CusAbbName { get; set; }
    public string? CusContact { get; set; }
    public string? CusPPerson { get; set; }
    public string? CusPhone { get; set; }
    public string? CusMobile { get; set; }
    public string? CusAddr { get; set; }
    public string? VouchCode { get; set; }
    public DateTime? VouchDateFrom { get; set; }
    public DateTime? VouchDateTo { get; set; }
    /// <summary>
    /// 审核状态过滤：null/空=全部，unverified=未审核，verified=已审核
    /// </summary>
    public string? VerifierStatus { get; set; }

    /// <summary>
    /// 数据权限：限定的销售员编码集合（内部填充，非前端参数；单据修改按 U8 cPersonCode 过滤）
    /// </summary>
    public string[]? SalespersonCodes { get; set; }

    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}