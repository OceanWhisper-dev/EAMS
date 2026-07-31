namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// ERP商品参照DTO
/// </summary>
public class ErpProductDto
{
    public string InvCode { get; set; } = string.Empty;
    public string InvName { get; set; } = string.Empty;
    public string InvStd { get; set; } = string.Empty;
    public string ComUnitName { get; set; } = string.Empty;
}

/// <summary>
/// ERP客户参照DTO
/// </summary>
public class ErpCustomerDto
{
    public string CusCode { get; set; } = string.Empty;
    public string CusName { get; set; } = string.Empty;
    public string? CusAbbreviation { get; set; }
    public string? CusRegion { get; set; }
}

/// <summary>
/// ERP订单参照DTO
/// </summary>
public class ErpOrderDto
{
    public string Code { get; set; } = string.Empty;
    public string? CusCode { get; set; }
    public string? CusName { get; set; }
    public DateTime? Date { get; set; }
    public decimal? TotalAmount { get; set; }
    public string? Status { get; set; }
}

/// <summary>
/// ERP订单配额DTO
/// </summary>
public class ErpOrderQuotaDto
{
    public string OrderCode { get; set; } = string.Empty;
    public decimal TotalQuota { get; set; }
    public decimal UsedQuota { get; set; }
    public decimal RemainingQuota { get; set; }
}

/// <summary>
/// ERP价格策略DTO
/// </summary>
public class ErpPricePolicyDto
{
    public string InvCode { get; set; } = string.Empty;
    public string InvName { get; set; } = string.Empty;
    public decimal? PolicyPrice { get; set; }
    public decimal? LatestPrice { get; set; }
    public string? CusCode { get; set; }
    public DateTime? PriceDate { get; set; }
}
