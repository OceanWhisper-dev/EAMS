namespace EAMS.Notifier.Configuration;

/// <summary>
/// 中间件公共框架配置（/etc/eams-notifier.env 或 appsettings，设计文档第 9 节）。
/// 键名前缀 Notifier__。
/// 功能一（来电弹窗）配置见 Features/Phone/PbxOptions.cs（Pbx__ 前缀）；
/// 功能二（单据打印后修改告警）配置见 Features/BillAlert/DispatchPollOptions.cs（DispatchPoll__ 前缀）。
/// </summary>
public class NotifierOptions
{
    public const string SectionName = "Notifier";

    /// <summary>WebSocket 监听端口（约定 5116）</summary>
    public int ListenPort { get; set; } = 5116;

    /// <summary>
    /// WebSocket 监听地址（C6-2 生产加固）：默认 "*" 保持内网直连兼容。
    /// 生产环境强制要求 TLS：网关自身（HttpListener）不支持 wss，
    /// 必须前置 nginx/caddy 反代终结 TLS（wss:// → 本端口），此时本项应配 "127.0.0.1"
    /// 使明文端口仅监听回环、杜绝旁路明文接入。
    /// </summary>
    public string ListenHost { get; set; } = "*";

    /// <summary>
    /// 客户端注册共享令牌（生产从 env 注入，不落代码库）。C6-2 改造：支持多凭据，
    /// 便于按客户端分发与轮换；为空时一律拒绝注册（fail-closed）。
    /// </summary>
    public string SharedToken { get; set; } = string.Empty;

    /// <summary>附加注册令牌集合（与 SharedToken 并集校验；建议每个 Agent 实例独立发放）</summary>
    public string[] SharedTokens { get; set; } = [];

    /// <summary>PostgreSQL 连接串（EAMS 库：事件暂存/回执/路由配置）</summary>
    public string PgConnectionString { get; set; } = string.Empty;

    /// <summary>acked 事件保留天数（定时清理）</summary>
    public int RetentionDays { get; set; } = 30;
}
