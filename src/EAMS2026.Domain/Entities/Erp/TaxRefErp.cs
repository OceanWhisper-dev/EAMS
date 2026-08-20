namespace EAMS2026.Domain.Entities.Erp;

/// <summary>
/// 税票-ERP关联表（PostgreSQL erp_tax_ref_erp）
/// 一张税票可关联多个ERP单据（一对多）
/// </summary>
public class TaxRefErp
{
    public long Id { get; set; }
    /// <summary>税票主表ID</summary>
    public long TaxId { get; set; }
    /// <summary>ERP单据编码</summary>
    public string ErpCode { get; set; } = string.Empty;
    /// <summary>ERP单据金额</summary>
    public decimal? ErpJe { get; set; }
    /// <summary>ERP客户名称</summary>
    public string ErpCusName { get; set; } = string.Empty;
    /// <summary>ERP单据日期</summary>
    public DateTime? ErpDate { get; set; }
    /// <summary>ERP客户简称</summary>
    public string ErpCusAbbName { get; set; } = string.Empty;
    /// <summary>ERP联系人</summary>
    public string ErpCusContact { get; set; } = string.Empty;
    /// <summary>ERP单据类型: F发货单/T红冲票</summary>
    public string ErpVouchType { get; set; } = string.Empty;
    /// <summary>税票备注中的ERP代码（Fxxx/T+20位票号）</summary>
    public string TaxErpCode { get; set; } = string.Empty;
    /// <summary>ERP主表ID/冲红发票ID</summary>
    public long ErpMainId { get; set; }
    /// <summary>是否已核销</summary>
    public bool Verified { get; set; }
    /// <summary>发票日期</summary>
    public DateTime? TaxDate { get; set; }
    /// <summary>发票编码</summary>
    public string Fphm { get; set; } = string.Empty;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public long CreatedBy { get; set; }
    public DateTime UpdatedAt { get; set; }
    public long UpdatedBy { get; set; }
}
