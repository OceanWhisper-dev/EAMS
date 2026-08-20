namespace EAMS2026.Domain.Entities.Erp;

/// <summary>
/// 税票核销子表（PostgreSQL erp_tax_verification_detail）
/// </summary>
public class TaxVerificationDetail : BaseEntity
{
    /// <summary>核销主ID</summary>
    public long VerificationMainId { get; set; }
    /// <summary>源子ID</summary>
    public long? VdTaxVeriSrcDid { get; set; }
    /// <summary>目标子ID</summary>
    public long? VdTaxVeriDestDlsid { get; set; }
    /// <summary>核销数量</summary>
    public decimal? VdVerificationQuantity { get; set; }
    /// <summary>核销日期</summary>
    public DateTime VdVerificationDate { get; set; } = DateTime.UtcNow;
    /// <summary>目标主ID</summary>
    public long? VdTaxVeriDestId { get; set; }
    /// <summary>源主ID</summary>
    public long? VdTaxVeriSrcMid { get; set; }
}
