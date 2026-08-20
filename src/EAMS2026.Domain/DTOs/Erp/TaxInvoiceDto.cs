using EAMS2026.Domain.Entities.Erp;

namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 税票聚合对象（主表 + 明细），用于导入/保存
/// </summary>
public class TaxInvoiceDto
{
    public TaxBillMain Main { get; set; } = new();
    public List<TaxBillDetail> Details { get; set; } = new();
}

/// <summary>
/// 税票导入结果
/// </summary>
public class TaxImportResult
{
    public int Total { get; set; }
    public int SavedCount { get; set; }
    public int VerifiedCount { get; set; }
    /// <summary>未通过自动核销的税票数电票号码</summary>
    public List<string> UnverifiedSdphm { get; set; } = new();
    /// <summary>备注单据尾号匹配到多条候选、无法唯一确认的税票数电票号码（需人工核销）</summary>
    public List<string> AmbiguousSdphm { get; set; } = new();
    /// <summary>备注中ERP单据不存在的提示信息</summary>
    public string NotExistErp { get; set; } = string.Empty;
    /// <summary>导入失败的税票（数电票号码 → 失败原因）；单张失败不中断整体导入</summary>
    public Dictionary<string, string> FailReasons { get; set; } = new();
}

/// <summary>
/// 税票查询参数
/// </summary>
public class TaxQueryParam
{
    public string? Sdphm { get; set; }
    public string? Fphm { get; set; }
    public string? Gfmc { get; set; }
    public DateTime? KprqFrom { get; set; }
    public DateTime? KprqTo { get; set; }
    /// <summary>核销状态: null=全部, true=已核销, false=未核销</summary>
    public bool? Verified { get; set; }
    /// <summary>数据权限：限定业务员姓名（内部填充，非前端参数；业务员仅看自己发货单的核销税票，PG 冗余列直连过滤）</summary>
    public string? SalespersonName { get; set; }
    /// <summary>数据权限：限定多个业务员姓名（内部填充；DataPermissionContext 解析的部门/员工/销售员目标 → 姓名集合）</summary>
    public string[]? SalespersonNames { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

/// <summary>
/// 税票查询视图行（v_erp_tax_invoice：主表+明细+核销状态）
/// </summary>
public class TaxInvoiceViewRow
{
    public long TaxId { get; set; }
    public string Sdphm { get; set; } = string.Empty;
    public DateTime? Kprq { get; set; }
    public string Gfmc { get; set; } = string.Empty;
    public string Gfsh { get; set; } = string.Empty;
    public decimal? Total { get; set; }
    public string Fpzl { get; set; } = string.Empty;
    public string Lbdm { get; set; } = string.Empty;
    public decimal? Hjje { get; set; }
    public decimal? Hjse { get; set; }
    public string Bz { get; set; } = string.Empty;
    public string Kpr { get; set; } = string.Empty;
    public string Fhr { get; set; } = string.Empty;
    public string Skr { get; set; } = string.Empty;
    public bool Zfbz { get; set; }
    public bool Verified { get; set; }
    // 明细字段
    public int? Xh { get; set; }
    public string Spmc { get; set; } = string.Empty;
    public string Ggxh { get; set; } = string.Empty;
    public string Jldw { get; set; } = string.Empty;
    public decimal? Dj { get; set; }
    public decimal? Sl { get; set; }
    public decimal? Je { get; set; }
    public decimal? Slv { get; set; }
    public decimal? Se { get; set; }
}

/// <summary>
/// 税票核销视图行（v_erp_tax_main_verification：主表+核销金额）
/// </summary>
public class TaxVerificationViewRow
{
    public long Id { get; set; }
    public string Sdphm { get; set; } = string.Empty;
    public DateTime? Kprq { get; set; }
    public string Gfmc { get; set; } = string.Empty;
    public decimal? Jshj { get; set; }
    public string Bz { get; set; } = string.Empty;
    public long? VMid { get; set; }
    public string? VmTaxVeriDestVouchType { get; set; }
    public string? VmTaxVeriDestCode { get; set; }
    public long? VmTaxVeriDestId { get; set; }
    public decimal? VmVerificationJe { get; set; }
    public decimal? VmTaxVeriSrcJe { get; set; }
}
