using System.Text.Json.Serialization;

namespace EAMS.Notifier.Contracts;

/// <summary>
/// 客户端 ↔ 中间件 WebSocket 帧协议（设计文档第 7 节）。
/// op: register / registered / event / ack / ping / pong
/// </summary>
public class WsMessage
{
    [JsonPropertyName("op")]
    public string Op { get; set; } = string.Empty;

    /// <summary>register: 共享令牌</summary>
    [JsonPropertyName("token")]
    public string? Token { get; set; }

    /// <summary>register: 机器名（注册键）</summary>
    [JsonPropertyName("machine")]
    public string? Machine { get; set; }

    /// <summary>register: 绑定的分机号列表（一机可绑多分机）</summary>
    [JsonPropertyName("extensions")]
    public List<string>? Extensions { get; set; }

    /// <summary>register: 绑定工号（可选，按人补推时用）</summary>
    [JsonPropertyName("user")]
    public string? User { get; set; }

    /// <summary>registered: 待补推条数</summary>
    [JsonPropertyName("pending")]
    public int Pending { get; set; }

    /// <summary>event/ack: 事件 id</summary>
    [JsonPropertyName("id")]
    public long? Id { get; set; }

    /// <summary>event: 事件内容</summary>
    [JsonPropertyName("event")]
    public NotifyEvent? Event { get; set; }
}

/// <summary>WebSocket 帧操作常量</summary>
public static class WsOps
{
    public const string Register = "register";
    public const string Registered = "registered";
    public const string Event = "event";
    public const string Ack = "ack";
    public const string Ping = "ping";
    public const string Pong = "pong";
}
