using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Xml.Linq;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Dispatch;
using Microsoft.Extensions.Options;

namespace EAMS.Notifier.Features.Phone;

/// <summary>
/// 来电事件源适配器（PbxTcpAdapter，设计文档 4.1/12.1）。
/// 交换机 → TCP 8989 发送类 HTTP 报文，两种已见格式均可解析：
///   ① 实测格式（2026-10-22 抓包，根元素 Event，字段为子元素属性）：
///      GET /ring.htm HTTP/1.1 ... Content-Length: N
///      &lt;?xml ...?&gt;&lt;Event attribute="RING"&gt;&lt;ext id="91"/&gt;&lt;visitor from="93"/&gt;&lt;/Event&gt;
///   ② 兼容格式（移植自旧系统 OMListenServer.xmlProcess，根元素 OMEvent，子元素取值）
/// 命中 RING/TRANSIENT 且能识别呼向（visitor=呼入/outer=呼出）→ phone.ring 事件（RouteKey=分机号）。
/// 读取逻辑：按 HTTP 语义处理（解析请求头 Content-Length，读完包体立即处理），
/// 支持同连接多请求（keep-alive），空闲 IdleTimeoutSeconds 无新请求则关闭——
/// 不依赖对端断开（实测交换机连接保持 ESTABLISHED 不关闭）。
/// </summary>
public sealed class PbxTcpAdapter : BackgroundService
{
    private readonly EventDispatcher _dispatcher;
    private readonly CallResultStore _callResults;
    private readonly PbxOptions _options;
    private readonly ILogger<PbxTcpAdapter> _logger;
    private TcpListener? _listener;

    public PbxTcpAdapter(EventDispatcher dispatcher, CallResultStore callResults,
        IOptions<PbxOptions> options, ILogger<PbxTcpAdapter> logger)
    {
        _dispatcher = dispatcher;
        _callResults = callResults;
        _options = options.Value;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!_options.Enabled)
        {
            _logger.LogInformation("[Pbx] 来电适配器未启用（Pbx:Enabled=false）");
            return;
        }

        _listener = new TcpListener(IPAddress.Any, _options.TcpPort);
        _listener.Start();
        _logger.LogInformation("[Pbx] 来电 TCP 适配器已启动，监听 :{Port}（HTTP 感知读取，空闲 {Idle}s 关闭）",
            _options.TcpPort, IdleTimeoutSeconds);

        while (!stoppingToken.IsCancellationRequested)
        {
            TcpClient client;
            try
            {
                client = await _listener.AcceptTcpClientAsync(stoppingToken);
            }
            catch (OperationCanceledException) { break; }
            catch (SocketException ex)
            {
                _logger.LogWarning(ex, "[Pbx] Accept 异常，1s 后重试");
                await Task.Delay(1000, stoppingToken);
                continue;
            }
            _logger.LogDebug("[Pbx] 收到连接 {Remote}", client.Client.RemoteEndPoint);
            _ = Task.Run(() => HandleClientAsync(client, stoppingToken), stoppingToken);
        }
    }

    private const int IdleTimeoutSeconds = 5;
    private const int MaxBodyBytes = 256 * 1024;

    /// <summary>HTTP 感知读取：按 Content-Length 读取包体立即处理，keep-alive 多请求，空闲超时关闭</summary>
    private async Task HandleClientAsync(TcpClient client, CancellationToken ct)
    {
        using var _ = client;
        try
        {
            var stream = client.GetStream();
            while (!ct.IsCancellationRequested)
            {
                // 读请求头（\r\n\r\r 结束），空闲超时即关闭连接
                var headerBytes = await ReadUntilAsync(stream, "\r\n\r\n", idleTimeoutSeconds: IdleTimeoutSeconds, ct);
                if (headerBytes == null) break; // 空闲超时/对端关闭/异常 → 本连接结束

                int contentLength = ParseContentLength(headerBytes);

                // 已随头部读到的包体部分
                var headerText = Encoding.UTF8.GetString(headerBytes);
                var sep = headerText.IndexOf("\r\n\r\n", StringComparison.Ordinal);
                var body = Encoding.UTF8.GetBytes(headerText[(sep + 4)..]);

                // 按 Content-Length 继续读包体（异步读，超时控制）
                if (contentLength > body.Length && contentLength <= MaxBodyBytes)
                {
                    var rest = await ReadExactAsync(stream, contentLength - body.Length, ct);
                    if (rest == null) break;
                    var merged = new byte[body.Length + rest.Length];
                    Buffer.BlockCopy(body, 0, merged, 0, body.Length);
                    Buffer.BlockCopy(rest, 0, merged, body.Length, rest.Length);
                    body = merged;
                }

                var raw = Encoding.UTF8.GetString(body);
                var remote = client.Client.RemoteEndPoint;
                _logger.LogDebug("[Pbx] 收到报文 {Remote} len={Len} raw={Raw}", remote, raw.Length, Truncate(raw, 300));

                await ProcessBodyAsync(raw, remote, ct);
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[Pbx] 处理交换机连接异常（事件源隔离，不影响其他适配器）");
        }
    }

    /// <summary>解析并分发单条报文（提取 XML → 按 Cdr/BYE/振铃 三类分发）</summary>
    private async Task ProcessBodyAsync(string raw, object? remote, CancellationToken ct)
    {
        try
        {
            var xml = ExtractXml(raw);
            if (xml == null)
            {
                _logger.LogDebug("[Pbx] 报文未含 XML，丢弃（来自 {Remote}）raw={Raw}", remote, Truncate(raw, 300));
                return;
            }

            XDocument doc;
            try { doc = XDocument.Parse(xml); }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[Pbx] XML 解析失败 raw={Raw}", Truncate(raw, 300));
                return;
            }
            var root = doc.Root;
            if (root == null) return;

            switch (root.Name.LocalName)
            {
                case "Cdr": // 话单（通话结束记录：时长/主被叫/起止时间/录音兜底）
                    await _callResults.RecordCdrAsync(
                        El(root, "callid"), El(root, "TimeStart"), El(root, "TimeEnd"),
                        El(root, "Type"), El(root, "CPN"), El(root, "CDPN"),
                        El(root, "Recording"), El(root, "RecCodec"));
                    return;

                case "Event" when IsAttribute(root, "TRANSIENT"): // 外呼：本机分机呼出（列表记录全部通话，托盘静默不弹）
                    {
                        var ext = Attr(root.Element("ext"), "id");
                        var outer = root.Element("outer");
                        var to = Attr(outer, "to");
                        var callid = Attr(outer, "callid");
                        if (!string.IsNullOrEmpty(ext) && !string.IsNullOrEmpty(to))
                        {
                            await _dispatcher.DispatchAsync(new NotifyEvent
                            {
                                Type = PhoneEventTypes.Outbound,
                                Priority = NotifyPriorities.Info,
                                RouteKey = ext,
                                Title = $"呼出:{to}",
                                Body = "外呼",
                                ClickUrl = "/phone/call?phone=" + Uri.EscapeDataString(to),
                                Payload = System.Text.Json.JsonSerializer.Serialize(new
                                {
                                    extid = ext,
                                    phone = to,
                                    trunk = Attr(outer, "trunk"),
                                    direction = "out",
                                    silent = true
                                }),
                                SourceRef = callid ?? $"out|{ext}|{DateTime.Now:yyyyMMddHHmmssfff}"
                            });
                        }
                        return;
                    }

                case "Event" when IsAttribute(root, "BUSY"): // 摘机：仅标记通话中（防未接扫描误标长通话）；
                                                             // 弹页交给 ANSWER/CDR（需号码，见方案 C）
                    await _callResults.MarkBusyAsync(Attr(root.Element("ext"), "id"));
                    return;

                case "Event" when IsAttribute(root, "BYE"): // 挂断事件（含录音相对路径）
                    await _callResults.RecordByeAsync(
                        Attr(root.Element("ext"), "id"),
                        Attr(root.Element("visitor"), "from"),
                        root.Element("recording")?.Value?.Trim());
                    return;

                case "Event" when IsAttribute(root, "ANSWER") || IsAttribute(root, "ANSWERED"): // 接通：自动打开客户页
                    foreach (var ext in ExtIds(root))
                        await _callResults.RecordAnsweredAsync(ext, ct);
                    return;

                case "Event" when IsAttribute(root, "DIVERT"): // 转接（未接转接/通话中人工转接，实测 2026-11-19）：
                                                              // <divert from="60" to="93" reason="no-answer"/>
                                                              // from=原叫分机，to=转接目标（实际接听分机）——以 to 身份生成振铃事件，
                                                              // 后续 ANSWER(to)/BYE/CDR 自动在转接方工位弹屏并回填通话记录
                    {
                        var divert = root.Element("divert");
                        var from = Attr(divert, "from");
                        var to = Attr(divert, "to");
                        if (!string.IsNullOrEmpty(from) && !string.IsNullOrEmpty(to)
                            && !from.Equals(to, StringComparison.OrdinalIgnoreCase))
                        {
                            await _callResults.RecordDivertAsync(from, to, Attr(divert, "reason"), ct);
                        }
                        else
                        {
                            _logger.LogWarning("[Pbx] DIVERT 报文缺少 from/to，忽略 raw={Raw}", Truncate(raw, 200));
                        }
                        return;
                    }
            }

            // 其余 Event（RING）/OMEvent → 来电弹屏事件（同振多分机：每个分机各产出一条，路由到各自目标）
            // 转接重振拦截：交换机在 DIVERT 后会重发 RING（ext=[转接目标, 转接源]），
            // 若本 RING 的分机组刚参与过转接则整体跳过（转接触达由 DIVERT 生成的事件负责）
            var ringExts = ExtIds(root);
            if (ringExts.Count > 0 && await _callResults.HasRecentDivertAsync(ringExts, ct))
            {
                _logger.LogInformation("[Pbx] RING 为转接重振（近期 DIVERT 涉及），跳过同振生成 exts={Exts}",
                    string.Join(",", ringExts));
                return;
            }
            var events = ParseRingEvents(root, raw);
            if (events.Count > 0)
            {
                foreach (var rawEvt in events)
                {
                    var evt = rawEvt;
                    // 转接重振处理（实测转接时交换机上报不一致：RING 有时直接携带原始主叫，
                    // 有时仅双分机且不发 DIVERT），按 DB 通话中状态兜底：
                    // ① 本分机通话中（正在转接）→ 此 RING 是重振噪声（转接方"呼入:转接目标"），跳过；
                    // ② 同振对端通话中 → 此 RING 是转接到本分机（转接目标方），继承对端的原始主叫号码
                    var (ringExt, ringPhone, ringInternal) = ParseRingPayload(evt.Payload ?? "");
                    var (inCall, _, _) = await _callResults.GetInCallInfoAsync(ringExt, ct);
                    if (inCall)
                    {
                        _logger.LogInformation("[Pbx] RING ext={Extid} 通话中（转接中），跳过转接重振", ringExt);
                        continue;
                    }
                    if (ringInternal && ringPhone.Length > 0)
                    {
                        var (peerInCall, peerPhone, peerInternal) = await _callResults.GetInCallInfoAsync(ringPhone, ct);
                        if (peerInCall && !string.IsNullOrEmpty(peerPhone))
                        {
                            evt = WithTransferInheritance(evt, ringPhone, peerPhone, peerInternal);
                            _logger.LogInformation("[Pbx] 转接继承 ext={Extid} 原始主叫={PeerPhone}（分机 {FromExt} 转入）",
                                ringExt, peerPhone, ringPhone);
                        }
                    }
                    _logger.LogInformation("[Pbx] 来电事件 Extid={Extid} {Title}", evt.RouteKey, evt.Title);
                    await _dispatcher.DispatchAsync(evt);
                }
            }
            else
            {
                // 不再静默丢弃：格式未识别或不构成来电事件都留痕
                _logger.LogDebug("[Pbx] 报文格式未识别或不构成来电事件，忽略（来自 {Remote}）raw={Raw}",
                    remote, Truncate(raw, 300));
            }
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[Pbx] 报文处理异常 raw={Raw}", Truncate(raw, 300));
        }
    }

    private static string? El(XElement root, string name) => root.Element(name)?.Value?.Trim();

    private static string? Attr(XElement? el, string name) => el?.Attribute(name)?.Value?.Trim();

    /// <summary>收集报文中的全部分机号（同振多分机）</summary>
    private static List<string> ExtIds(XElement root) =>
        root.Elements("ext")
            .Select(e => (e.Attribute("id"))?.Value?.Trim())
            .Where(id => !string.IsNullOrEmpty(id))
            .Cast<string>()
            .ToList();

    private static bool IsAttribute(XElement root, string value) =>
        (root.Attribute("attribute")?.Value ?? "").Equals(value, StringComparison.OrdinalIgnoreCase);

    /// <summary>读取直到出现指定分隔符；空闲超时/对端关闭/异常返回 null</summary>
    private static async Task<byte[]?> ReadUntilAsync(NetworkStream stream, string terminator,
        int idleTimeoutSeconds, CancellationToken ct)
    {
        var ms = new MemoryStream();
        var buf = new byte[8 * 1024];
        while (true)
        {
            int n;
            try
            {
                n = await ReadWithTimeoutAsync(stream, buf, idleTimeoutSeconds, ct);
            }
            catch (TimeoutException) { return ms.Length == 0 ? null : ms.ToArray(); }
            if (n == 0) return ms.Length == 0 ? null : ms.ToArray();

            ms.Write(buf, 0, n);
            if (Encoding.UTF8.GetString(ms.ToArray()).Contains(terminator, StringComparison.Ordinal))
                return ms.ToArray();
            if (ms.Length > MaxBodyBytes) return ms.ToArray();
        }
    }

    /// <summary>精确读取 count 字节；对端关闭/超时不足额返回 null</summary>
    private static async Task<byte[]?> ReadExactAsync(NetworkStream stream, int count, CancellationToken ct)
    {
        var result = new byte[count];
        var read = 0;
        while (read < count)
        {
            int n = await ReadWithTimeoutAsync(stream, result.AsMemory(read), IdleTimeoutSeconds, ct);
            if (n <= 0) return null;
            read += n;
        }
        return result;
    }

    /// <summary>带空闲超时的异步读（ReceiveTimeout 对异步读无效，需自行实现）</summary>
    private static Task<int> ReadWithTimeoutAsync(NetworkStream stream, byte[] buffer,
        int idleTimeoutSeconds, CancellationToken ct)
        => ReadWithTimeoutAsync(stream, buffer.AsMemory(), idleTimeoutSeconds, ct);

    private static async Task<int> ReadWithTimeoutAsync(NetworkStream stream, Memory<byte> buffer,
        int idleTimeoutSeconds, CancellationToken ct)
    {
        using var timeoutCts = CancellationTokenSource.CreateLinkedTokenSource(ct);
        timeoutCts.CancelAfter(TimeSpan.FromSeconds(idleTimeoutSeconds));
        try
        {
            return await stream.ReadAsync(buffer, timeoutCts.Token);
        }
        catch (OperationCanceledException) when (!ct.IsCancellationRequested)
        {
            throw new TimeoutException("读空闲超时");
        }
    }

    private static int ParseContentLength(byte[] headerBytes)
    {
        var header = Encoding.UTF8.GetString(headerBytes);
        foreach (var line in header.Split("\r\n"))
        {
            var idx = line.IndexOf(':');
            if (idx > 0 && line[..idx].Trim().Equals("Content-Length", StringComparison.OrdinalIgnoreCase) &&
                int.TryParse(line[(idx + 1)..].Trim(), out var len))
                return len;
        }
        return 0;
    }

    /// <summary>提取报文中的 XML（&lt;?xml ... 至最后一个 &gt;），与旧系统 xmlProcess 的正则语义一致</summary>
    private static string? ExtractXml(string raw)
    {
        var start = raw.IndexOf("<?xml", StringComparison.OrdinalIgnoreCase);
        if (start < 0) return null;
        var end = raw.LastIndexOf('>');
        if (end <= start) return null;
        return raw[start..(end + 1)];
    }

    /// <summary>
    /// 解析来电 XML → phone.ring 事件列表。仅 RING 且呼向可识别（或同振分组无号码）时产出。
    /// ① Event 格式（实测）：根元素 Event，attribute 为根元素属性，ext（可多个=同振）为子元素属性；
    /// ② OMEvent 格式（兼容旧系统）：attribute/Callid/Caller/From/To/Extid 均为子元素取值。
    /// 同振多分机：每个分机各产出一条事件（路由到各自目标）；同振对端 extid=内线主叫（phone=对端，isInternal=true）。
    /// TRANSIENT 为外呼报文（outer from=本机分机 to=被叫 trunk=外线 callid=…）——外呼无需弹屏，维持忽略。
    /// </summary>
    private List<NotifyEvent> ParseRingEvents(XElement root, string raw)
    {
        var events = new List<NotifyEvent>();
        var rootName = root.Name.LocalName;
        if (rootName.Equals("Event", StringComparison.OrdinalIgnoreCase))
            return ParseNewEventFormat(root);
        if (rootName.Equals("OMEvent", StringComparison.OrdinalIgnoreCase))
            events.AddRange(ParseOmEventFormat(root, raw));
        return events;
    }

    /// <summary>实测格式：&lt;Event attribute="RING"&gt;...；ext 可多个（同振），visitor/outer 提供号码（同振报文可能缺失）</summary>
    private static List<NotifyEvent> ParseNewEventFormat(XElement root)
    {
        var events = new List<NotifyEvent>();
        if (!(root.Attribute("attribute")?.Value ?? "").Equals("RING", StringComparison.OrdinalIgnoreCase))
            return events;

        var exts = new List<string>();
        string? from = null, to = null, callid = null;
        foreach (var el in root.Elements())
        {
            var name = el.Name.LocalName.ToLowerInvariant();
            switch (name)
            {
                case "ext":
                    var id = (string?)el.Attribute("id");
                    if (!string.IsNullOrWhiteSpace(id)) exts.Add(id.Trim());
                    break;
                case "visitor":
                    from ??= (string?)el.Attribute("from");
                    callid ??= (string?)el.Attribute("callid"); // 外线来电 visitor 携带 callid，供 CDR 精确关联
                    break;
                case "outer": to ??= (string?)el.Attribute("to"); break;
                case "callid": callid ??= el.Value.Trim(); break;
            }
        }
        if (exts.Count == 0) return events;

        // 无 callid 时按 分机+毫秒时间戳 生成唯一 SourceRef：同振多条互不冲突，跨来电不互相覆盖
        var stamp = DateTime.Now.ToString("yyyyMMddHHmmssfff");
        foreach (var ext in exts.Distinct(StringComparer.OrdinalIgnoreCase))
        {
            // 同振：对端分机即内线主叫（用户确认语义——非本机的 extid 是呼入号码）
            var peer = exts.FirstOrDefault(x => !x.Equals(ext, StringComparison.OrdinalIgnoreCase)) ?? "";
            var evt = BuildEvent(callid ?? $"{ext}|{stamp}", from, to, ext, peer);
            if (evt != null) events.Add(evt);
        }
        return events;
    }

    /// <summary>兼容格式（旧系统）：&lt;OMEvent&gt;&lt;Attribute&gt;RING&lt;/Attribute&gt;...子元素取值</summary>
    private static List<NotifyEvent> ParseOmEventFormat(XElement root, string raw)
    {
        string? Attr(string name) => root.Element(name)?.Value?.Trim();

        var callid = Attr("Callid");
        if (string.IsNullOrEmpty(callid)) return new List<NotifyEvent>();

        var attribute = Attr("Attribute") ?? "";
        if (!attribute.Equals("RING", StringComparison.OrdinalIgnoreCase))
            return new List<NotifyEvent>(); // 摘机、挂断等中间态不产出来电事件（BYE 挂断已由 CallResultStore 处理）

        var evt = BuildEvent(callid, Attr("From"), Attr("To"), Attr("Extid"));
        return evt != null ? new List<NotifyEvent> { evt } : new List<NotifyEvent>();
    }

    /// <summary>解析振铃事件 payload 的 extid/phone/isInternal（转接重振去重与号码继承用）</summary>
    private static (string Extid, string Phone, bool IsInternal) ParseRingPayload(string payload)
    {
        try
        {
            using var doc = System.Text.Json.JsonDocument.Parse(payload);
            var r = doc.RootElement;
            return (
                r.TryGetProperty("extid", out var e) ? e.GetString() ?? "" : "",
                r.TryGetProperty("phone", out var p) ? p.GetString() ?? "" : "",
                r.TryGetProperty("isInternal", out var i) && i.GetBoolean());
        }
        catch
        {
            return ("", "", false);
        }
    }

    /// <summary>转接继承：重建转接目标方的事件——号码换为对端的原始主叫、标记转接（接通可弹客户页），
    /// 保留原 payload 的 callid 等字段供 CDR/录音匹配</summary>
    private static NotifyEvent WithTransferInheritance(NotifyEvent origin, string fromExt, string phone, bool phoneInternal)
    {
        var fields = new List<KeyValuePair<string, System.Text.Json.JsonElement>>();
        using (var doc = System.Text.Json.JsonDocument.Parse(origin.Payload ?? ""))
        {
            foreach (var p in doc.RootElement.EnumerateObject())
                fields.Add(new KeyValuePair<string, System.Text.Json.JsonElement>(p.Name, p.Value.Clone()));
        }
        void Set(string name, string value)
        {
            fields.RemoveAll(f => f.Key == name);
            fields.Add(new KeyValuePair<string, System.Text.Json.JsonElement>(name,
                System.Text.Json.JsonSerializer.SerializeToElement(value)));
        }
        Set("phone", phone);
        Set("from", phone);
        Set("isInternal", phoneInternal ? "true" : "false");
        Set("transferred", "true");
        Set("transferredFrom", fromExt);
        var title = $"呼入:{phone}（分机 {fromExt} 转接）";
        return new NotifyEvent
        {
            Type = origin.Type,
            Priority = origin.Priority,
            RouteKey = origin.RouteKey,
            Title = title,
            Body = "转接来电",
            ClickUrl = "/phone/call?phone=" + Uri.EscapeDataString(phone),
            Payload = System.Text.Json.JsonSerializer.Serialize(fields),
            SourceRef = origin.SourceRef
        };
    }

    /// <summary>组装 phone.ring 事件：visitor=呼入（取 from）、outer=呼出（取 to），RouteKey=分机号。
    /// 同振无 visitor 时对端分机（internalPeer）即内线主叫——phone=对端、internal=true（接通/挂断不弹客户页，列表可见号码）。</summary>
    private static NotifyEvent? BuildEvent(string sourceRef, string? from, string? to, string? extid, string? internalPeer = null)
    {
        from = from?.Trim() ?? "";
        to = to?.Trim() ?? "";
        extid = extid?.Trim() ?? "";
        if (extid.Length == 0) return null;

        // visitor（呼入）优先；同振无 visitor 时对端分机=内线主叫；仅 outer 时按呼出处理
        bool isInternal;
        string direction, phone, title;
        if (from.Length > 0)
        {
            direction = "in";
            phone = from;
            title = $"呼入:{from}";
            isInternal = false;
        }
        else if (!string.IsNullOrEmpty(internalPeer))
        {
            direction = "in";
            phone = internalPeer;
            title = $"呼入:{internalPeer}（分机 {extid}）";
            isInternal = true;
        }
        else if (to.Length > 0)
        {
            direction = "out";
            phone = to;
            title = $"呼出:{to}";
            isInternal = false;
        }
        else
        {
            direction = "in";
            phone = "";
            title = $"来电（分机 {extid}）";
            isInternal = false;
        }

        var payload = System.Text.Json.JsonSerializer.Serialize(new
        {
            caller = direction == "in" ? "visitor" : "outer",
            from,
            to,
            extid,
            direction,
            phone,
            isInternal
        });

        return new NotifyEvent
        {
            Type = PhoneEventTypes.Ring,
            Priority = NotifyPriorities.Info,
            RouteKey = extid,
            Title = title,
            Body = title,
            ClickUrl = phone.Length > 0 ? "/phone/call?phone=" + Uri.EscapeDataString(phone) : "/phone/call",
            Payload = payload,
            SourceRef = sourceRef
        };
    }

    private static string Truncate(string s, int len) => s.Length <= len ? s : s[..len] + "…";

    public override async Task StopAsync(CancellationToken cancellationToken)
    {
        _listener?.Stop();
        await base.StopAsync(cancellationToken);
    }
}
