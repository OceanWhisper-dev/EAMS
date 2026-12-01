namespace EAMS.Notifier.Features.Phone;

/// <summary>交换机 TCP 接入配置（功能一：来电弹窗）</summary>
public class PbxOptions
{
    public const string SectionName = "Pbx";

    /// <summary>是否启用来电适配器</summary>
    public bool Enabled { get; set; }

    /// <summary>TCP 监听端口（沿用旧系统 8989，交换机侧零改动）</summary>
    public int TcpPort { get; set; } = 8989;
}
