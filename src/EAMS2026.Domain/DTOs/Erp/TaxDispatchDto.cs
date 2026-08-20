namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 未开票发货单查询参数（ERP 视图 dflview_DispatchForTax）
/// </summary>
public class TaxDispatchQueryParam
{
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public string? CusName { get; set; }
    public string? CusContact { get; set; }
    /// <summary>true=已开票(cdefine12 非空), false=未开票(cdefine12 为空)</summary>
    public bool Taxed { get; set; } = false;
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

/// <summary>
/// 未开票发货单视图行（ERP dflview_DispatchForTax）
/// </summary>
public class DispatchForTaxDto
{
    public string Cdlcode { get; set; } = string.Empty;
    public string Ccuscode { get; set; } = string.Empty;
    public string Ccusname { get; set; } = string.Empty;
    public string? CCusRegCode { get; set; }
    public string? CShipAddress { get; set; }
    public string? MainMemo { get; set; }
    public string? Ccusperson { get; set; }
    public DateTime? Ddate { get; set; }
    public bool? BReturnFlag { get; set; }
    public string? CPersonName { get; set; }
    public string? CMaker { get; set; }
    /// <summary>自定义字段12（税票号，可多个逗号分隔；非空=已开票）</summary>
    public string? CDefine12 { get; set; }
    public string? CDefine1 { get; set; }
    public string? DetailMemo { get; set; }
    public string? TaxCode { get; set; }
    public string Cinvcode { get; set; } = string.Empty;
    public string Cinvname { get; set; } = string.Empty;
    public string? Cinvstd { get; set; }
    public decimal? ITaxRate { get; set; }
    public string? CComUnitName { get; set; }
    public decimal? Iquantity { get; set; }
    public decimal? Inum { get; set; }
    public decimal? ITaxUnitPrice { get; set; }
    public decimal? ISum { get; set; }
}

/// <summary>
/// ERP发货单（U8 DispatchList 主表）
/// </summary>
public class ErpDispatchDto
{
    public long Dlid { get; set; }
    public string CDLCode { get; set; } = string.Empty;
    public string CCusCode { get; set; } = string.Empty;
    public string CCusName { get; set; } = string.Empty;
    public string? CCusPerson { get; set; }
    public DateTime? DDate { get; set; }
    /// <summary>明细金额合计（iSum 之和）</summary>
    public decimal? ErpJe { get; set; }
    /// <summary>自定义字段12（税票号，可多个逗号分隔）</summary>
    public string? CDefine12 { get; set; }
    public List<ErpDispatchDetailDto> Details { get; set; } = new();
}

/// <summary>
/// ERP发货单明细（U8 DispatchLists）
/// </summary>
public class ErpDispatchDetailDto
{
    public long IDLsID { get; set; }
    public long Dlid { get; set; }
    public string CInvCode { get; set; } = string.Empty;
    public string CInvName { get; set; } = string.Empty;
    public string? CInvStd { get; set; }
    public decimal? IQuantity { get; set; }
    public decimal? ISum { get; set; }
    /// <summary>自定义字段26（验证金额）</summary>
    public string? CDefine26 { get; set; }
    /// <summary>自定义字段27（验证数量）</summary>
    public string? CDefine27 { get; set; }
}
