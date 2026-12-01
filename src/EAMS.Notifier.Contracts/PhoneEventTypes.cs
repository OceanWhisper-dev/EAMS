namespace EAMS.Notifier.Contracts;

/// <summary>
/// 功能一（来电弹窗）事件类型常量。
/// 中间件代码位置：src/EAMS.Notifier/Features/Phone/。
/// </summary>
public static class PhoneEventTypes
{
    /// <summary>来电（振铃/转接），路由键=分机号</summary>
    public const string Ring = "phone.ring";

    /// <summary>通话接通（交换机 ANSWER/ANSWERED 报文）——托盘收到后自动打开来电客户页，路由键=应答分机号</summary>
    public const string Answered = "phone.answered";

    /// <summary>外呼（交换机 TRANSIENT 报文，outer from=本机分机 to=被叫）——列表记录，托盘不弹（payload.silent）</summary>
    public const string Outbound = "phone.outbound";
}
