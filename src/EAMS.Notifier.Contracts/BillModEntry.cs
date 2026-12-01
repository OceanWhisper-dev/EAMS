namespace EAMS.Notifier.Contracts;

/// <summary>
/// 单据修改记录条目（功能二字段级 diff 结果；中间件写 PG notify_bill_modlog、前端弹窗展示共用）。
/// Scope: detail（明细）/ header（表头）；Key: cus_code/memo/ship_addr/inv_qty/inv_price/line_count/inv_add/inv_del。
/// </summary>
public class BillModEntry
{
    public string Scope { get; set; } = "";
    public string Key { get; set; } = "";
    public string Label { get; set; } = "";   // 人话（存货 0554018-数量）
    public string? Old { get; set; }
    public string? New { get; set; }
}
