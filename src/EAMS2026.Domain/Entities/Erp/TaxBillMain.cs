namespace EAMS2026.Domain.Entities.Erp;

/// <summary>
/// 税票主表（数电票，PostgreSQL erp_tax_bill_main）
/// 税票开具后不可修改删除
/// </summary>
public class TaxBillMain
{
    public long Id { get; set; }
    /// <summary>数电票号码（20位）</summary>
    public string Sdphm { get; set; } = string.Empty;
    /// <summary>发票号码</summary>
    public string Fphm { get; set; } = string.Empty;
    /// <summary>单据号</summary>
    public string Djh { get; set; } = string.Empty;
    /// <summary>发票票种</summary>
    public string Fpzl { get; set; } = string.Empty;
    /// <summary>发票代码/类别代码</summary>
    public string Lbdm { get; set; } = string.Empty;
    /// <summary>开票日期</summary>
    public DateTime? Kprq { get; set; }
    /// <summary>购方名称</summary>
    public string Gfmc { get; set; } = string.Empty;
    /// <summary>购方税号</summary>
    public string Gfsh { get; set; } = string.Empty;
    /// <summary>购方银行帐号</summary>
    public string Gfyhzh { get; set; } = string.Empty;
    /// <summary>购方地址电话</summary>
    public string Gfdzdh { get; set; } = string.Empty;
    /// <summary>销方名称</summary>
    public string Xfmc { get; set; } = string.Empty;
    /// <summary>销方税号</summary>
    public string Xfsh { get; set; } = string.Empty;
    /// <summary>销方银行帐号</summary>
    public string Xfyhzh { get; set; } = string.Empty;
    /// <summary>销方地址电话</summary>
    public string Xfdzdh { get; set; } = string.Empty;
    /// <summary>合计金额</summary>
    public decimal? Hjje { get; set; }
    /// <summary>合计税额</summary>
    public decimal? Hjse { get; set; }
    /// <summary>价税合计（优先使用）</summary>
    public decimal? Jshj { get; set; }
    /// <summary>备注（含 ERP 单据关联信息）</summary>
    public string Bz { get; set; } = string.Empty;
    /// <summary>开票人</summary>
    public string Kpr { get; set; } = string.Empty;
    /// <summary>复核人</summary>
    public string Fhr { get; set; } = string.Empty;
    /// <summary>收款人</summary>
    public string Skr { get; set; } = string.Empty;
    /// <summary>商品编码版本号</summary>
    public string Spbmbbh { get; set; } = string.Empty;
    /// <summary>含税标志</summary>
    public int? Hsbz { get; set; }
    /// <summary>作废标志</summary>
    public bool Zfbz { get; set; }
    /// <summary>发票来源</summary>
    public string Fply { get; set; } = string.Empty;
    /// <summary>是否正数发票</summary>
    public bool Zsfp { get; set; } = true;
    /// <summary>发票风险等级</summary>
    public string Fpfxdj { get; set; } = string.Empty;
    /// <summary>发票状态</summary>
    public string Fpzt { get; set; } = string.Empty;
    public bool IsDeleted { get; set; }
    public DateTime CreatedAt { get; set; }
    public long CreatedBy { get; set; }
    public DateTime UpdatedAt { get; set; }
    public long UpdatedBy { get; set; }
}
