namespace EAMS2026.Domain.Entities.Erp;

/// <summary>
/// 税票核销主表（PostgreSQL erp_tax_verification_main）
/// 核销审计轨迹
/// </summary>
public class TaxVerificationMain : BaseEntity
{
    /// <summary>源税票ID</summary>
    public long VmTaxVeriSrcMid { get; set; }
    /// <summary>源发票号码</summary>
    public string VmTaxVeriSrcFphm { get; set; } = string.Empty;
    /// <summary>源备注编码</summary>
    public string VmTaxVeriSrcBzcode { get; set; } = string.Empty;
    /// <summary>目标ID</summary>
    public long? VmTaxVeriDestId { get; set; }
    /// <summary>目标编码</summary>
    public string VmTaxVeriDestCode { get; set; } = string.Empty;
    /// <summary>目标金额</summary>
    public decimal? VmTaxVeriDestJe { get; set; }
    /// <summary>目标单据类型: F发货单/T红冲票</summary>
    public string VmTaxVeriDestVouchType { get; set; } = string.Empty;
    /// <summary>已核销金额</summary>
    public decimal? VmVerificationJe { get; set; }
    /// <summary>源金额</summary>
    public decimal? VmTaxVeriSrcJe { get; set; }
}
