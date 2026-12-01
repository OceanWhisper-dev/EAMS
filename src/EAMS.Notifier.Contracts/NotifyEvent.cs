namespace EAMS.Notifier.Contracts;

/// <summary>
/// 统一通知事件模型（Envelope）——所有事件源规范化为该结构后进入路由/暂存/推送。
/// 设计文档：docs/01-developer/16-notify-framework-design.md 第 3 节。
/// </summary>
public class NotifyEvent
{
    /// <summary>暂存后由 PostgreSQL 分配的 id</summary>
    public long Id { get; set; }

    /// <summary>事件类型，如 "phone.ring" / "erp.bill.modified-after-print"</summary>
    public string Type { get; set; } = string.Empty;

    /// <summary>优先级：info / warn / alert（决定弹窗样式与声音）</summary>
    public string Priority { get; set; } = "info";

    /// <summary>路由键：分机号 | 工号 | 机器名 | 岗位编码</summary>
    public string? RouteKey { get; set; }

    /// <summary>弹窗标题</summary>
    public string Title { get; set; } = string.Empty;

    /// <summary>弹窗正文</summary>
    public string? Body { get; set; }

    /// <summary>点击打开的 EAMS 页面（相对路由，客户端拼 base 地址）</summary>
    public string? ClickUrl { get; set; }

    /// <summary>JSON 扩展（来电号码、单据号、修改人等，供页面取数）</summary>
    public string? Payload { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    /// <summary>源端引用（如 dlid+modifysystime），与 Type 联合唯一，用于幂等去重</summary>
    public string? SourceRef { get; set; }
}

/// <summary>事件优先级常量</summary>
public static class NotifyPriorities
{
    public const string Info = "info";
    public const string Warn = "warn";
    public const string Alert = "alert";
}
