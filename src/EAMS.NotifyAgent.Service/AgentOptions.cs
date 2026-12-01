namespace EAMS.NotifyAgent.Service;

/// <summary>
/// 客户端配置（appsettings.json，NotifierAgent 节）。
/// 生产环境 SharedToken 与中间件 /etc/eams-notifier.env 的 Notifier__SharedToken 一致。
/// </summary>
public class AgentOptions
{
    public const string SectionName = "Agent";

    /// <summary>中间件 WebSocket 地址，如 ws://192.168.101.31:5116/notify/</summary>
    public string ServerUrl { get; set; } = "ws://192.168.101.31:5116/notify/";

    /// <summary>注册共享令牌</summary>
    public string SharedToken { get; set; } = string.Empty;

    /// <summary>本机机器名（默认取环境变量 COMPUTERNAME）</summary>
    public string Machine { get; set; } = Environment.MachineName;

    /// <summary>本机绑定的分机号列表（逗号分隔配置）</summary>
    public string Extensions { get; set; } = string.Empty;

    /// <summary>绑定工号（可选，离线按人补推）</summary>
    public string? User { get; set; }

    /// <summary>与托盘进程通信的命名管道名</summary>
    public string PipeName { get; set; } = "EAMS.NotifyAgent.Tray";
}
