namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 税票核销聚合组（全连通：相互关联的全部税票 + 发货单，用于批量核对/核销）
/// </summary>
public class TaxVerifyGroupDto
{
    /// <summary>聚合内的全部税票（含当前税票）</summary>
    public List<TaxVerifyGroupTaxDto> Taxes { get; set; } = new();
    /// <summary>聚合内的全部发货单/红冲目标</summary>
    public List<TaxVerifyGroupDispatchDto> Dispatches { get; set; } = new();
}

/// <summary>聚合组中的税票摘要</summary>
public class TaxVerifyGroupTaxDto
{
    public long TaxId { get; set; }
    public string Sdphm { get; set; } = string.Empty;
    public string Fphm { get; set; } = string.Empty;
    public DateTime? Kprq { get; set; }
    public string Gfmc { get; set; } = string.Empty;
    public decimal? Jshj { get; set; }
    public string Bz { get; set; } = string.Empty;
}

/// <summary>聚合组中的发货单摘要（含其关联的全部税票核销状态）</summary>
public class TaxVerifyGroupDispatchDto
{
    public long ErpMainId { get; set; }
    public string ErpCode { get; set; } = string.Empty;
    /// <summary>F发货单 / T红冲票</summary>
    public string ErpVouchType { get; set; } = string.Empty;
    public string ErpCusName { get; set; } = string.Empty;
    public decimal? ErpJe { get; set; }
    public DateTime? ErpDate { get; set; }
    /// <summary>已核销金额合计（关联中 bVerification=true 的 erp_je 之和）</summary>
    public decimal? VerifiedJe { get; set; }
    /// <summary>该发货单关联的税票核销关系（taxId + 是否已核销）</summary>
    public List<TaxVerifyGroupRelationDto> Relations { get; set; } = new();
    /// <summary>发货单明细（含存货型号 cinvstd）</summary>
    public List<ErpDispatchDetailDto> Details { get; set; } = new();
}

/// <summary>发货单与税票的核销关系</summary>
public class TaxVerifyGroupRelationDto
{
    public long TaxId { get; set; }
    public string TaxSdphm { get; set; } = string.Empty;
    public decimal? TaxJshj { get; set; }
    public bool Verified { get; set; }
}

/// <summary>批量核销请求</summary>
public class TaxVerifyBatchRequest
{
    public List<TaxVerifyBatchItem> Items { get; set; } = new();
}

/// <summary>批量核销单项</summary>
public class TaxVerifyBatchItem
{
    public long TaxId { get; set; }
    public long ErpMainId { get; set; }
    public string VouchType { get; set; } = string.Empty;
    public bool Verification { get; set; }
}

/// <summary>批量核销结果</summary>
public class TaxVerifyBatchResult
{
    public int Total { get; set; }
    public int Success { get; set; }
    public int Fail { get; set; }
    public List<string> Errors { get; set; } = new();
}
