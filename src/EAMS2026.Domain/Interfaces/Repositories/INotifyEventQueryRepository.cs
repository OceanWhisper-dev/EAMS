namespace EAMS2026.Domain.Interfaces.Repositories;

/// <summary>
/// 通知事件查询仓储（通知列表页，读写 notify_event / notify_delivery）。
/// 【通知模块独立分割标志】可见范围依赖 sys_employees 的只读查询（工号展开），
/// 模块独立时此查询随仓储一起迁移。
/// </summary>
public interface INotifyEventQueryRepository
{
    /// <summary>
    /// 分页查询事件（type/status/phone/billCode 可选过滤，visibleUserCodes=null 不过滤可见范围，按时间倒序）。
    /// feature 为功能维度过滤：phone=来电系列（phone.ring/answered/outbound）、bill=单据告警（erp.bill.modified-after-print）。
    /// </summary>
    Task<(IReadOnlyList<NotifyEventRow> Items, int Total)> QueryAsync(
        string? type, string? status, string? phone, string? billCode, string? feature, IReadOnlyList<string>? visibleUserCodes, int page, int pageSize);

    /// <summary>
    /// 按数据权限解析可见工号集合（员工ID/部门ID 由调用方从 DataPermissionContext 解出）。
    /// 返回 null = 不过滤（全部可见）；空集 = 无可见范围；非空 = 仅这些工号的事件可见。
    /// </summary>
    Task<IReadOnlyList<string>?> ResolveVisibleUserCodesAsync(
        IReadOnlyList<long>? employeeIds, IReadOnlyList<long>? departmentIds, string selfUserNo);

    /// <summary>读取事件 payload 中的录音相对路径（无则返回 null）</summary>
    Task<string?> GetRecordingPathAsync(long eventId);

    /// <summary>
    /// 某单据的全部修改记录（功能二 notify_bill_modlog，按单据聚合、时间倒序）。
    /// visibleUserCodes 语义同 QueryAsync：null=不过滤，空集=无可见范围，非空=仅这些工号可见事件下的记录。
    /// </summary>
    Task<IReadOnlyList<BillModRow>> QueryBillModsAsync(string code, IReadOnlyList<string>? visibleUserCodes);
}

/// <summary>通知事件查询行（含各投递目标与状态汇总）</summary>
public class NotifyEventRow
{
    public long Id { get; set; }
    public string Type { get; set; } = "";
    public string Priority { get; set; } = "info";
    public string? RouteKey { get; set; }
    public string Title { get; set; } = "";
    public string? Body { get; set; }
    public string? ClickUrl { get; set; }
    public string? Payload { get; set; }
    public DateTime CreatedAt { get; set; }

    /// <summary>送达状态汇总（"TEST-PC:acked, 028:acked"，逗号分隔）</summary>
    public string? DeliverySummary { get; set; }

    /// <summary>是否有任一目标尚未确认（pending/delivered/failed）</summary>
    public bool HasUnconfirmed { get; set; }
}

/// <summary>单据修改记录行（功能二字段级 diff 采集，前端弹窗展示）</summary>
public class BillModRow
{
    public long EventId { get; set; }
    public DateTime? ModTime { get; set; }     // U8 该次修改时间（dModifySystime）
    public string? Modifier { get; set; }      // 修改人
    public string Scope { get; set; } = "";    // detail / header
    public string Key { get; set; } = "";
    public string Label { get; set; } = "";    // 人话（存货 0554018-数量）
    public string OldValue { get; set; } = "";
    public string NewValue { get; set; } = "";
    public DateTime CreatedAt { get; set; }
}
