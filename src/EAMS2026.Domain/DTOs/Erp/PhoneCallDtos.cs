namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 来电聚合页信息（电话号码 → 客户 + 近期销售订单/发货单（行级） + 来电备注）
/// 设计文档：docs/01-developer/16-notify-framework-design.md P2
/// </summary>
public class PhoneCallResult
{
    /// <summary>来电号码（归一化后）</summary>
    public string Phone { get; set; } = string.Empty;

    /// <summary>匹配到的主客户（可空=未匹配；号码簿命中优先，其次档案电话匹配）</summary>
    public PhoneCustomerDto? Customer { get; set; }

    /// <summary>关联客户：与主客户联系人（cCusPerson）相同的其他客户档案；联系人空=无</summary>
    public List<PhoneCustomerDto> RelatedCustomers { get; set; } = new();

    /// <summary>客户（组：主客户+关联客户）销售订单：本月全量，不足 10 张按日期降序补足至 10 张（行级）</summary>
    public List<PhoneOrderDto> Orders { get; set; } = new();

    /// <summary>客户（组）发货单：本月全量，不足 10 张按日期降序补足至 10 张（行级）</summary>
    public List<PhoneDispatchDto> Dispatches { get; set; } = new();

    /// <summary>该号码最近一次来电信息（最近 phone.ring 事件 + 其关联备注；来电页默认显示）</summary>
    public PhoneLastCallDto? LastCall { get; set; }

    /// <summary>该号码近期来电备注</summary>
    public List<PhoneNoteDto> Notes { get; set; } = new();

    /// <summary>该号码在号码簿中的绑定条目</summary>
    public List<PhoneDirectoryDto> Directory { get; set; } = new();

    /// <summary>匹配方式说明（号码簿 / 客户档案电话尾号）</summary>
    public string? MatchedBy { get; set; }
}

public class PhoneCustomerDto
{
    public string CusCode { get; set; } = string.Empty;
    public string CusName { get; set; } = string.Empty;
    public string? CusAbbName { get; set; }
    public string? CusPhone { get; set; }
    public string? CusHand { get; set; }
    /// <summary>联系人（U8 Customer.cCusPerson；相同联系人视为同一客户）</summary>
    public string? CusPerson { get; set; }
    public string? CusAddress { get; set; }
    public string? SalesPerson { get; set; }
}

public class PhoneOrderDto
{
    public int Soid { get; set; }
    public string? SoCode { get; set; }
    public DateTime? SoDate { get; set; }
    public string? SoCusName { get; set; }
    public string? PersonName { get; set; }
    /// <summary>存货代码（明细行）</summary>
    public string? InvCode { get; set; }
    /// <summary>存货名称（明细行）</summary>
    public string? InvName { get; set; }
    /// <summary>该行存货数量</summary>
    public decimal? Quantity { get; set; }
    public string? Verifier { get; set; }
}

public class PhoneDispatchDto
{
    public long Dlid { get; set; }
    public string? DlCode { get; set; }
    public DateTime? DlDate { get; set; }
    public string? DlCusName { get; set; }
    /// <summary>业务员（表头 cPersonCode，与订单同口径）</summary>
    public string? PersonName { get; set; }
    /// <summary>存货代码（明细行）</summary>
    public string? InvCode { get; set; }
    /// <summary>存货名称（明细行）</summary>
    public string? InvName { get; set; }
    /// <summary>该行存货数量</summary>
    public decimal? Quantity { get; set; }
    /// <summary>金税票号（表头 cDefine12，整单一张，行级重复显示）</summary>
    public string? TaxInvoiceNo { get; set; }
    public string? Verifier { get; set; }
}

/// <summary>最近一次来电信息（该号码最近 phone.ring 事件 + 其关联备注；来电页默认显示）</summary>
public class PhoneLastCallDto
{
    public long EventId { get; set; }
    /// <summary>事件类型（phone.ring / phone.outbound）</summary>
    public string Type { get; set; } = string.Empty;
    /// <summary>来电号码（事件内原始值）</summary>
    public string? Phone { get; set; }
    /// <summary>接听/振铃分机</summary>
    public string? Extid { get; set; }
    /// <summary>分机工号（notify_route_extension.target_user，可空）</summary>
    public string? Assignee { get; set; }
    /// <summary>通话结果（in-call/answered/missed/transferred，可空）</summary>
    public string? Result { get; set; }
    /// <summary>通话时长秒（通话结束回填）</summary>
    public int? Duration { get; set; }
    public DateTime CreatedAt { get; set; }
    /// <summary>关联备注摘要（phone_call_note.event_id 关联，可空）</summary>
    public string? NoteSummary { get; set; }
    /// <summary>关联备注（可空）</summary>
    public string? NoteText { get; set; }
}

/// <summary>以往来电记录（phone.ring 呼入 / phone.outbound 呼出事件）</summary>
public class PhoneCallHistoryDto
{
    public long EventId { get; set; }
    public string Type { get; set; } = string.Empty;
    public string? Phone { get; set; }
    public string? Extid { get; set; }
    public string? Assignee { get; set; }
    public string? Result { get; set; }
    public int? Duration { get; set; }
    /// <summary>是否有录音</summary>
    public bool HasRecording { get; set; }
    public DateTime CreatedAt { get; set; }
}

/// <summary>号码簿条目（来电号码↔客户档案）</summary>
public class PhoneDirectoryDto
{
    public long Id { get; set; }
    public string Phone { get; set; } = string.Empty;
    public string CusCode { get; set; } = string.Empty;
    public string? CusName { get; set; }
    public string? CusAbbName { get; set; }
    public string? CusPerson { get; set; }
    public string? Remark { get; set; }
}

/// <summary>号码簿新增请求</summary>
public class PhoneDirectoryAddRequest
{
    public string Phone { get; set; } = string.Empty;
    public string CusCode { get; set; } = string.Empty;
    public string? Remark { get; set; }
}

/// <summary>来电备注</summary>
public class PhoneNoteDto
{
    public long Id { get; set; }
    public string Phone { get; set; } = string.Empty;
    public string? CusCode { get; set; }
    public string? CusName { get; set; }
    public DateTime? CallTime { get; set; }
    /// <summary>关联的 notify_event.id（30 分钟窗口自动关联，可空）</summary>
    public long? EventId { get; set; }
    public string? Summary { get; set; }
    public string? Note { get; set; }
    public DateTime? CreatedAt { get; set; }
}

/// <summary>来电备注新增请求（客户由号码匹配自动带出）</summary>
public class PhoneNoteAddRequest
{
    public string Phone { get; set; } = string.Empty;
    public string? Summary { get; set; }
    public string? Note { get; set; }
}
