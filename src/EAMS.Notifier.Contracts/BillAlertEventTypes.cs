namespace EAMS.Notifier.Contracts;

/// <summary>
/// 功能二（单据打印后修改告警）事件类型常量。
/// 中间件代码位置：src/EAMS.Notifier/Features/BillAlert/。
/// </summary>
public static class BillAlertEventTypes
{
    /// <summary>发货单打印后被修改，路由键=单据相关岗位</summary>
    public const string ModifiedAfterPrint = "erp.bill.modified-after-print";
}
