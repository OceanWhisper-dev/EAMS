namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>签回主列表查询条件（派工/签回/查询三页签共用）</summary>
public class DispatchSignbackMainQuery
{
    /// <summary>true=已签回(signback&lt;0)；false=未签回(signback&gt;0)</summary>
    public bool IsSignback { get; set; }
    /// <summary>发货单号模糊（可选）</summary>
    public string? Cdlcode { get; set; }
    /// <summary>客户信息模糊：客户名称/简称/编码（可选）</summary>
    public string? CusName { get; set; }
    /// <summary>发货地址模糊（可选）</summary>
    public string? CShipAddress { get; set; }
    /// <summary>发货单日期起（dDate，含；null 不限）</summary>
    public DateTime? DateFrom { get; set; }
    /// <summary>发货单日期止（dDate，含；null 不限）</summary>
    public DateTime? DateTo { get; set; }
    /// <summary>null=不过滤；true=已送货(sender 非空非 Init)；false=未送货(sender 为空或 Init)</summary>
    public bool? Delivered { get; set; }
}

/// <summary>批量整单签回请求（签回页签多选后整单签回）</summary>
public class DispatchSignbackBatchRequest
{
    public List<int> Dlids { get; set; } = new();
}

/// <summary>发货签回主表行（U8 视图 dflview_signback_signbackMain）</summary>
public class DispatchSignbackMainDto
{
    public int Dlid { get; set; }
    public string Cdlcode { get; set; } = "";
    public bool BReturnFlag { get; set; }
    public string CCusCode { get; set; } = "";
    public string Ccusname { get; set; } = "";
    public string CCusAbbName { get; set; } = "";
    public string CShipAddress { get; set; } = "";
    public string CMemo { get; set; } = "";
    public string Ccusperson { get; set; } = "";
    public string ContactPhone { get; set; } = "";
    public string CMaker { get; set; } = "";
    public DateTime? DDate { get; set; }
    /// <summary>送货人（cdefine8）</summary>
    public string Sender { get; set; } = "";
    /// <summary>送货日期（cdefine4）</summary>
    public DateTime? Senddate { get; set; }
    /// <summary>打印次数（cdefine5）</summary>
    public int? PrintCount { get; set; }
    public string CPersonName { get; set; } = "";
    /// <summary>签回状态：>0 未签回(=dlid)；&lt;0 已签回/已结束(=-dlid)（cDefine15）</summary>
    public string Signback { get; set; } = "";
    public string Dmodifysystime { get; set; } = "";
}

/// <summary>发货签回明细行（U8 视图 dflview_signback_signbackDetails）</summary>
public class DispatchSignbackDetailDto
{
    public int Dlid { get; set; }
    public string Cdlcode { get; set; } = "";
    public string Sender { get; set; } = "";
    public DateTime? Senddate { get; set; }
    public int? Idlsid { get; set; }
    public string Cinvcode { get; set; } = "";
    public string Cinvname { get; set; } = "";
    public string Cinvstd { get; set; } = "";
    public decimal? Iquantity { get; set; }
    public decimal? INum { get; set; }
    /// <summary>签回数量</summary>
    public decimal? Fsumsignquantity { get; set; }
    /// <summary>签回件数</summary>
    public decimal? Fsumsignnum { get; set; }
    public string Dlsmemo { get; set; } = "";
    public string Signback { get; set; } = "";
    public string CCusAbbName { get; set; } = "";
    public string CShipAddress { get; set; } = "";
    public string DlMemo { get; set; } = "";
    public string Ccusperson { get; set; } = "";
    public string CPersonName { get; set; } = "";
    public DateTime? DDate { get; set; }
}

/// <summary>发货跟踪行（U8 视图 UFDispatchTracking1，中文列名）</summary>
public class DispatchTrackingDto
{
    public string Tracking { get; set; } = "";
    public bool? 退货标志 { get; set; }
    public string 发货单号 { get; set; } = "";
    public DateTime? 发货日期 { get; set; }
    public string 客户编码 { get; set; } = "";
    public string 客户名称 { get; set; } = "";
    public string 客户简称 { get; set; } = "";
    public string 发货地址 { get; set; } = "";
    public string 备注 { get; set; } = "";
    public string 客户经理 { get; set; } = "";
    public string 联系人 { get; set; } = "";
    public string 制单人 { get; set; } = "";
    public string 上级单号 { get; set; } = "";
    public string 原存货编码 { get; set; } = "";
    public string 存货编码 { get; set; } = "";
    public string 存货 { get; set; } = "";
}

/// <summary>派工请求（分配送货人/送货时间）</summary>
public class DispatchAssignRequest
{
    public List<int> Dlids { get; set; } = new();
    /// <summary>送货人（写入 cdefine8）；取消派工传空</summary>
    public string? Sender { get; set; }
    /// <summary>
    /// 送货时间（写入 cdefine4）；取消派工传 null。
    /// 兼容前端 value-format="YYYY-MM-DD HH:mm:ss" 与 ISO 8601 两种字符串，由服务层解析。
    /// </summary>
    public string? Senddate { get; set; }
}

/// <summary>签回请求（登记单条明细签回数量/件数）</summary>
public class DispatchSignbackRequest
{
    public int Dlid { get; set; }
    public int Idlsid { get; set; }
    public decimal? Fsumsignquantity { get; set; }
    public decimal? Fsumsignnum { get; set; }
}

/// <summary>发货结束请求（整单结束/取消结束）</summary>
public class DispatchOverRequest
{
    public string Dlcode { get; set; } = "";
    public string TopCode { get; set; } = "";
    public bool IsOver { get; set; }
    public string Reason { get; set; } = "";
}

/// <summary>送货人字典行（本库 PG erp_dispatch_operator，替代原 appdata.LogisticsOperator）</summary>
public class DispatchOperatorDto
{
    public int Id { get; set; }
    public string OperatorCode { get; set; } = "";
    public string OperatorName { get; set; } = "";
    public string? OperatorPhone { get; set; }
    public bool IsSender { get; set; }
    public bool IsWarehouseManager { get; set; }
    public bool IsPayee { get; set; }
    public short? OrderIndex { get; set; }
    public bool IsDeleted { get; set; }
}
