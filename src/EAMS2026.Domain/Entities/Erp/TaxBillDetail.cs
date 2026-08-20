namespace EAMS2026.Domain.Entities.Erp;

/// <summary>
/// 税票明细表（PostgreSQL erp_tax_bill_detail）
/// </summary>
public class TaxBillDetail
{
    public long Id { get; set; }
    /// <summary>税票主表ID</summary>
    public long BillId { get; set; }
    /// <summary>序号</summary>
    public int? Xh { get; set; }
    /// <summary>商品名称</summary>
    public string Spmc { get; set; } = string.Empty;
    /// <summary>规格型号</summary>
    public string Ggxh { get; set; } = string.Empty;
    /// <summary>计量单位</summary>
    public string Jldw { get; set; } = string.Empty;
    /// <summary>单价</summary>
    public decimal? Dj { get; set; }
    /// <summary>数量</summary>
    public decimal? Sl { get; set; }
    /// <summary>金额</summary>
    public decimal? Je { get; set; }
    /// <summary>税率</summary>
    public decimal? Slv { get; set; }
    /// <summary>税额</summary>
    public decimal? Se { get; set; }
    /// <summary>商品编码</summary>
    public string Spbm { get; set; } = string.Empty;
    /// <summary>企业商品编码</summary>
    public string Qyspbm { get; set; } = string.Empty;
    /// <summary>优惠政策标识</summary>
    public int? Syyhzcbz { get; set; }
    /// <summary>零税率标识</summary>
    public string Lslbz { get; set; } = string.Empty;
    /// <summary>优惠政策说明</summary>
    public string Yhzcsm { get; set; } = string.Empty;
    /// <summary>价税合计</summary>
    public decimal? Jshj { get; set; }
    /// <summary>特定业务类型</summary>
    public string Tdywlx { get; set; } = string.Empty;
    /// <summary>数电票号码（导入时冗余，便于关联）</summary>
    public string Sdphm { get; set; } = string.Empty;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }
}
