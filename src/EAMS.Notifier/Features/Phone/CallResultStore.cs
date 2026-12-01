using System.Globalization;
using System.Text.Json;
using Dapper;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Dispatch;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EAMS.Notifier.Features.Phone;

/// <summary>
/// 来电通话结果关联器（16-notify 设计 §4.1 扩展）：
/// - CDR 话单：时长按 TimeEnd−TimeStart 计算（报文 Duration 字段不可靠，实测通话 38s 而 Duration=0）；
///   elapsed≥1s → result=answered，否则 missed；
/// - BYE 挂断：回填录音相对路径 + result=answered（BYE 意味通话已建立）；
/// - 关联规则（已确认）：同分机 + 30 分钟窗口内最近的 phone.ring，号码不参与强匹配；
///   CDR 与 BYE 写入 payload 的键不相交（CDR: result/duration/…，BYE: recording），可无序合并；
/// - 未接判定（已确认）：RING 后 15 分钟仍无 result → swept 标记 missed。
/// 产出写回 phone.ring 事件的 payload（JSONB 扩展，不动表结构），前端列表直接读。
/// </summary>
public sealed class CallResultStore : BackgroundService
{
    private static readonly JsonSerializerOptions JsonOpts = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        DefaultIgnoreCondition = System.Text.Json.Serialization.JsonIgnoreCondition.WhenWritingNull
    };

    private readonly string _connStr;
    private readonly EventDispatcher _dispatcher;
    private readonly ILogger<CallResultStore> _logger;

    public CallResultStore(IOptions<NotifierOptions> options, EventDispatcher dispatcher, ILogger<CallResultStore> logger)
    {
        _connStr = options.Value.PgConnectionString;
        _dispatcher = dispatcher;
        _logger = logger;
    }

    /// <summary>
    /// CDR 话单回填（挂断后到达）：callid 精确关联（外线 RING / 外呼 TRANSIENT 均携带），回退分机或主叫分机最近一条（内线同振无 callid）；
    /// 回填结果/时长/主叫；号码缺失（同振报文无号码）时以 CPN 补写 phone（列表号码列可见）。
    /// 录音兜底：CDR 自带 &lt;Recording&gt;（手册 2.6）——事件尚无录音时以此回填（覆盖 BYE 丢失/外呼 BYE 未匹配场景）。
    /// 若该通话已建立且此前无号码，产出 autoOpen 事件——挂断后补开一次带号码的客户页（方案 C）。
    /// </summary>
    public async Task RecordCdrAsync(string? callid, string? timeStart, string? timeEnd, string? type, string? cpn, string? cdpn,
        string? recording = null, string? recCodec = null)
    {
        if (string.IsNullOrEmpty(cdpn)) return;
        try
        {
            var elapsed = ParseElapsedSec(timeStart, timeEnd);
            var result = elapsed >= 1 ? "answered" : "missed";

            await using var conn = new NpgsqlConnection(_connStr);
            await conn.OpenAsync();
            // 关联：callid 匹配优先（外线 RING / 外呼 TRANSIENT 均携带），回退分机或主叫分机最近一条（内线同振无 callid）
            var ring = await conn.QuerySingleOrDefaultAsync<(long Id, string? Phone, string? Result, string? Internal, string? Recording)>(
                """
                SELECT id AS Id,
                       payload->>'phone' AS Phone,
                       payload->>'result' AS Result,
                       payload->>'isInternal' AS Internal,
                       payload->>'recording' AS Recording
                FROM notify_event
                WHERE type IN ('phone.ring', 'phone.outbound')
                  AND ( (@Callid <> '' AND source_ref = @Callid)
                     OR payload->>'extid' = @Ext
                     OR (@Cpn <> '' AND payload->>'extid' = @Cpn) )
                  AND created_at > now() - interval '30 minutes'
                ORDER BY (source_ref = @Callid) DESC, id DESC
                LIMIT 1
                """, new { Callid = callid ?? "", Ext = cdpn, Cpn = cpn ?? "" });
            if (ring.Id == 0)
            {
                _logger.LogDebug("[CallResult] CDR 未匹配到 30 分钟内的来电事件 ext={Ext} caller={Caller} callid={Callid}", cdpn, cpn, callid);
                return;
            }

            var patch = new Dictionary<string, object?>
            {
                ["result"] = result,
                ["duration"] = elapsed >= 0 ? elapsed : null,
                ["timeStart"] = timeStart,
                ["timeEnd"] = timeEnd,
                ["callType"] = type,
                ["callerNo"] = cpn,
                ["callid"] = callid
            };
            var phoneWasEmpty = string.IsNullOrEmpty(ring.Phone);
            if (phoneWasEmpty && !string.IsNullOrEmpty(cpn))
                patch["phone"] = cpn; // 同振无号码：挂断后以话单主叫补齐

            // 录音兜底：CDR 自带 Recording 而事件尚无录音（BYE 丢失/外呼 BYE 未匹配）→ 回填
            if (string.IsNullOrEmpty(ring.Recording) && !string.IsNullOrEmpty(recording))
            {
                patch["recording"] = recording;
                if (!string.IsNullOrEmpty(recCodec))
                    patch["recCodec"] = recCodec;
            }

            await conn.ExecuteAsync(
                "UPDATE notify_event SET payload = payload || @Patch::jsonb WHERE id = @Id",
                new { Id = ring.Id, Patch = JsonSerializer.Serialize(patch, JsonOpts) });
            _logger.LogInformation("[CallResult] CDR 回填 id={Id} ext={Ext} caller={Caller} result={Result} elapsed={Sec}s",
                ring.Id, cdpn, cpn, result, elapsed);

            // 方案 C：同振无号码来电接通时不弹页；挂断后话单给出主叫，此刻补开一次带号码的客户页。
            // 内线同振（isInternal）号码已在对端分机，客户页无意义——不弹
            var established = ring.Result is "in-call" or "answered";
            if (phoneWasEmpty && established && !string.IsNullOrEmpty(cpn) && ring.Internal != "true")
            {
                await _dispatcher.DispatchAsync(new NotifyEvent
                {
                    Type = PhoneEventTypes.Answered,
                    Priority = NotifyPriorities.Info,
                    RouteKey = cdpn,
                    Title = $"来电 {cpn}",
                    Body = "已接听",
                    ClickUrl = "/phone/call?phone=" + Uri.EscapeDataString(cpn),
                    Payload = JsonSerializer.Serialize(new { extid = cdpn, phone = cpn, result = "answered", autoOpen = true }, JsonOpts),
                    SourceRef = $"answered-cdr|{ring.Id}"
                });
                _logger.LogInformation("[CallResult] 挂断后补开客户页 ext={Ext} phone={Phone}", cdpn, cpn);
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[CallResult] CDR 回填异常");
        }
    }

    /// <summary>
    /// 接通（交换机 ANSWER/ANSWERED 报文）：
    /// 1) 同分机 30 分钟内最近未终结的 ring 标记 result=in-call（防未接扫描误标长通话；
    ///    result IS NULL 条件天然防止 ANSWER/ANSWERED 双报文重复触发）；
    /// 2) 产出 phone.answered 事件推给应答分机绑定的机器——托盘自动打开来电客户页。
    /// </summary>
    public async Task RecordAnsweredAsync(string? ext, CancellationToken ct)
    {
        if (string.IsNullOrEmpty(ext)) return;
        try
        {
            await using var conn = new NpgsqlConnection(_connStr);
            await conn.OpenAsync();
            var ring = await conn.QuerySingleOrDefaultAsync<(long Id, string? Phone, string? Internal, string? Transferred, string? TransferredFrom)>(
                """
                SELECT id AS Id,
                       payload->>'phone' AS Phone,
                       payload->>'isInternal' AS Internal,
                       payload->>'transferred' AS Transferred,
                       payload->>'transferredFrom' AS TransferredFrom
                FROM notify_event
                WHERE type = 'phone.ring'
                  AND payload->>'extid' = @Ext
                  AND (payload->>'result') IS NULL
                  AND created_at > now() - interval '30 minutes'
                ORDER BY (payload->>'transferred' = 'true') DESC, id DESC LIMIT 1
                """, new { Ext = ext });
            if (ring == default || ring.Id == 0)
                return; // 无未终结的来电事件（重复报文/超窗），跳过

            await conn.ExecuteAsync(
                "UPDATE notify_event SET payload = payload || '{\"result\":\"in-call\"}'::jsonb WHERE id = @Id",
                new { Id = ring.Id });

            // 产出接通事件：外线来电弹页；内线同振（isInternal）不弹客户页——但转接进来的通话例外
            // （DIVERT 生成的振铃事件 transferred=true，转接方必须看到主叫信息，即使主叫是内部分机）；
            // 无号码延后到 CDR（方案 C）
            var phone = ring.Phone ?? "";
            var transferred = ring.Transferred == "true";
            if (ring.Internal == "true" && !transferred)
            {
                _logger.LogInformation("[CallResult] 接通标记 in-call ext={Ext}（内线同振，不弹客户页）", ext);
                return;
            }
            if (phone.Length == 0)
            {
                _logger.LogInformation("[CallResult] 接通标记 in-call ext={Ext}（无号码，弹页延后到 CDR）", ext);
                return;
            }

            var title = phone.Length > 0 ? $"通话接通（分机 {ext}，来电 {phone}）" : $"通话接通（分机 {ext}）";
            if (transferred)
                title += $"（分机 {ring.TransferredFrom} 转接）";

            await _dispatcher.DispatchAsync(new NotifyEvent
            {
                Type = PhoneEventTypes.Answered,
                Priority = NotifyPriorities.Info,
                RouteKey = ext,
                Title = title,
                Body = transferred ? "已接听（转接）" : "已接听",
                ClickUrl = phone.Length > 0 ? "/phone/call?phone=" + Uri.EscapeDataString(phone) : "/phone/call",
                Payload = JsonSerializer.Serialize(new
                {
                    extid = ext, phone, result = "in-call", autoOpen = true,
                    transferred,
                    transferredFrom = ring.TransferredFrom
                }, JsonOpts),
                SourceRef = $"answered|{ring.Id}"
            });
            _logger.LogInformation("[CallResult] 接通回填 ext={Ext} phone={Phone} transferred={Transferred}", ext, phone, transferred);
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[CallResult] 接通回填异常 ext={Ext}", ext);
        }
    }

    /// <summary>
    /// DIVERT 转接（未接转接/通话中人工转接；实测报文 &lt;divert from="60" to="93" reason="no-answer"/&gt;）：
    /// 1) from 30 分钟内最近振铃（不限终结状态——未接转接时未终结则标记 transferred；通话中转接时已终结，仅取主叫号码不改记录）；
    /// 2) 同窗口内其它未终结振铃（同振逻辑给主叫侧生成的"呼入"事件）标记终结，堵住 ANSWER 误投主叫工位的路径；
    /// 3) 以 to（实际接听分机）身份生成振铃事件——后续 ANSWER(to) 自动触发 phone.answered
    ///    在转接方工位弹屏并自动打开客户页，BYE/CDR 把录音/时长回填到 to 名下
    ///    （交换机录音文件本就记在实际接听方名下，如 99_93_xxx.wav）。
    /// </summary>
    public async Task RecordDivertAsync(string? from, string? to, string? reason, CancellationToken ct)
    {
        if (string.IsNullOrEmpty(from) || string.IsNullOrEmpty(to)) return;
        try
        {
            await using var conn = new NpgsqlConnection(_connStr);
            await conn.OpenAsync();
            var ring = await conn.QuerySingleOrDefaultAsync<(long Id, string? Phone, string? Internal, string? Result)>(
                """
                SELECT id AS Id,
                       payload->>'phone' AS Phone,
                       payload->>'isInternal' AS Internal,
                       payload->>'result' AS Result
                FROM notify_event
                WHERE type = 'phone.ring'
                  AND payload->>'extid' = @From
                  AND created_at > now() - interval '30 minutes'
                ORDER BY id DESC LIMIT 1
                """, new { From = from });

            var phone = ring.Phone ?? "";
            var isInternal = ring.Internal == "true";

            // from 的未终结振铃 → transferred（防未接扫描误标/重复处理）；已终结（通话中转接）则不改记录
            if (ring.Id != 0 && ring.Result == null)
            {
                var patch = JsonSerializer.Serialize(new Dictionary<string, object?>
                {
                    ["result"] = "transferred",
                    ["transferTo"] = to,
                    ["transferReason"] = reason ?? ""
                }, JsonOpts);
                await conn.ExecuteAsync(
                    "UPDATE notify_event SET payload = payload || @Patch::jsonb WHERE id = @Id",
                    new { Id = ring.Id, Patch = patch });

                // 同振对端（主叫侧）的"呼入"事件与 from 振铃同一报文同秒生成，
                // 按 from 振铃时间戳前后 30 秒窗口精确圈定，不影响其它无关通话
                await conn.ExecuteAsync("""
                    UPDATE notify_event
                    SET payload = payload || jsonb_build_object('result','transferred','transferTo',@To)
                    WHERE type = 'phone.ring'
                      AND (payload->>'result') IS NULL
                      AND payload->>'extid' <> @From
                      AND payload->>'extid' <> @To
                      AND id <> @RingId
                      AND created_at > (SELECT created_at FROM notify_event WHERE id = @RingId) - interval '30 seconds'
                    """, new { To = to, From = from, RingId = ring.Id });
            }

            await _dispatcher.DispatchAsync(new NotifyEvent
            {
                Type = PhoneEventTypes.Ring,
                Priority = NotifyPriorities.Info,
                RouteKey = to,
                Title = phone.Length > 0 ? $"呼入:{phone}（分机 {from} 转接）" : $"呼入（分机 {from} 转接）",
                Body = "转接来电",
                ClickUrl = phone.Length > 0 ? "/phone/call?phone=" + Uri.EscapeDataString(phone) : "/phone/call",
                Payload = JsonSerializer.Serialize(new
                {
                    extid = to,
                    phone,
                    isInternal,
                    transferred = true,
                    transferredFrom = from,
                    transferReason = reason ?? ""
                }, JsonOpts),
                SourceRef = $"divert|{from}|{to}|{DateTime.Now:yyyyMMddHHmmssfff}"
            });
            _logger.LogInformation(
                "[CallResult] DIVERT 转接 from={From} to={To} reason={Reason} phone={Phone} → 以转接目标身份生成振铃事件",
                from, to, reason, phone);
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[CallResult] DIVERT 转接处理异常 from={From} to={To}", from, to);
        }
    }

    /// <summary>
    /// 给定分机组是否在近 60 秒内参与了 DIVERT 转接（存在转接生成的振铃事件
    /// extid=该分机，或 transferredFrom=该分机）。交换机在转接后会重发 RING（ext=[to, from]），
    /// 此时不应再产生同振事件：否则转接方会被误弹"呼入:转接目标"，
    /// 转接方名下还会多一条"呼入:转接源"事件盖住真实转接事件。
    /// 查询失败返回 false（降级为照常处理，不阻塞来电链路）。
    /// </summary>
    public async Task<bool> HasRecentDivertAsync(IReadOnlyCollection<string> exts, CancellationToken ct)
    {
        if (exts.Count == 0) return false;
        try
        {
            await using var conn = new NpgsqlConnection(_connStr);
            await conn.OpenAsync();
            var args = new Dictionary<string, object>();
            var inList = string.Join(",", exts.Select((e, i) => { args[$"e{i}"] = e; return $"@e{i}"; }));
            var hit = await conn.ExecuteScalarAsync<long?>(
                $$"""
                SELECT COUNT(*) FROM notify_event
                WHERE type = 'phone.ring'
                  AND payload->>'transferred' = 'true'
                  AND created_at > now() - interval '60 seconds'
                  AND (payload->>'extid' IN ({{inList}}) OR payload->>'transferredFrom' IN ({{inList}}))
                """, args);
            return hit > 0;
        }
        catch (OperationCanceledException) { return false; }
        catch (Exception ex)
        {
            _logger.LogDebug(ex, "[CallResult] 转接近期检测失败（降级照常处理振铃）");
            return false;
        }
    }

    /// <summary>
    /// 查询 ext 当前是否处于通话中（存在未终结的 in-call 振铃事件，通话结束会被 BYE/CDR 覆盖为 answered 而自然失效）。
    /// 返回其原始主叫号码（phone）与是否内线——转接场景下转接目标工位应继承的号码。
    /// 实测转接时交换机上报不一致（RING 有时带原始主叫 visitor、有时仅双分机且无 DIVERT），据此兜底。
    /// 查询失败返回空（降级为照常处理振铃，不阻塞来电链路）。
    /// </summary>
    public async Task<(bool InCall, string? Phone, bool PhoneInternal)> GetInCallInfoAsync(string ext, CancellationToken ct)
    {
        if (string.IsNullOrEmpty(ext)) return (false, null, false);
        try
        {
            await using var conn = new NpgsqlConnection(_connStr);
            await conn.OpenAsync();
            var row = await conn.QuerySingleOrDefaultAsync<(string? Phone, string? Internal)>(
                """
                SELECT payload->>'phone' AS Phone,
                       payload->>'isInternal' AS Internal
                FROM notify_event
                WHERE type = 'phone.ring'
                  AND payload->>'extid' = @Ext
                  AND payload->>'result' = 'in-call'
                  AND created_at > now() - interval '30 minutes'
                ORDER BY id DESC LIMIT 1
                """, new { Ext = ext });
            return (row.Phone != null, row.Phone, row.Internal == "true");
        }
        catch (OperationCanceledException) { return (false, null, false); }
        catch (Exception ex)
        {
            _logger.LogDebug(ex, "[CallResult] 通话中状态检测失败（降级照常处理振铃）ext={Ext}", ext);
            return (false, null, false);
        }
    }

    /// <summary>BYE 挂断回填：录音相对路径（result=answered，通话已建立才产生 BYE）</summary>
    public async Task RecordByeAsync(string? ext, string? from, string? recording)
    {
        if (string.IsNullOrEmpty(ext) || string.IsNullOrEmpty(recording)) return;
        try
        {
            var patch = JsonSerializer.Serialize(new Dictionary<string, object?>
            {
                ["result"] = "answered",
                ["recording"] = recording
            }, JsonOpts);

            var updated = await UpdateLatestRingAsync(ext, patch, requireNoResult: false,
                types: new[] { "phone.ring", "phone.outbound" });
            if (updated)
                _logger.LogInformation("[CallResult] BYE 回填录音 ext={Ext} recording={Recording}", ext, recording);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[CallResult] BYE 回填异常");
        }
    }

    /// <summary>更新同分机 + 30 分钟窗口内最近的通话事件 payload（jsonb 合并，返回是否命中）</summary>
    private async Task<bool> UpdateLatestRingAsync(string ext, string patch, bool requireNoResult, string[]? types = null)
    {
        await using var conn = new NpgsqlConnection(_connStr);
        await conn.OpenAsync();
        // requireNoResult：BUSY 判定只认"未终结"的来电；CDR/BYE 可合并到已有结果的事件（补 duration/录音）
        // types：默认仅来电；BYE 需覆盖外呼（外呼通话同样有 BYE 录音）
        // 注：IN 列表内联字面量（内部常量，非用户输入）——Dapper 不展开数组参数，`IN @Types` 会退化为 `IN $2` 语法错误
        var guard = requireNoResult ? "AND (payload->>'result') IS NULL" : "";
        var typeIn = string.Join(",", (types ?? new[] { "phone.ring" }).Select(t => $"'{t}'"));
        var sql = $"""
            UPDATE notify_event
            SET payload = payload || @Patch::jsonb
            WHERE id = (
                SELECT id FROM notify_event
                WHERE type IN ({typeIn})
                  AND payload->>'extid' = @Ext
                  {guard}
                  AND created_at > now() - interval '30 minutes'
                ORDER BY id DESC LIMIT 1
            )
            """;
        var rows = await conn.ExecuteAsync(sql, new { Ext = ext, Patch = patch });
        return rows > 0;
    }

    /// <summary>BUSY（摘机）：仅将同分机未终结振铃标记 in-call（防未接扫描误标长通话）；弹页由 ANSWER/CDR 负责（需号码）</summary>
    public async Task<bool> MarkBusyAsync(string? ext)
    {
        if (string.IsNullOrEmpty(ext)) return false;
        try
        {
            var patch = JsonSerializer.Serialize(new Dictionary<string, object?> { ["result"] = "in-call" }, JsonOpts);
            return await UpdateLatestRingAsync(ext, patch, requireNoResult: true);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[CallResult] BUSY 回填异常 ext={Ext}", ext);
            return false;
        }
    }

    /// <summary>未接扫描：RING 后 15 分钟仍无 result → missed</summary>
    private async Task SweepMissedAsync(CancellationToken ct)
    {
        await using var conn = new NpgsqlConnection(_connStr);
        await conn.OpenAsync();
        var count = await conn.ExecuteAsync("""
            UPDATE notify_event
            SET payload = payload || '{"result":"missed"}'::jsonb
            WHERE type = 'phone.ring'
              AND (payload->>'result') IS NULL
              AND (payload->>'extid') IS NOT NULL
              AND created_at < now() - interval '15 minutes'
            """);
        if (count > 0)
            _logger.LogInformation("[CallResult] 未接扫描：标记 {Count} 条来电为 missed", count);
    }

    private static long ParseElapsedSec(string? start, string? end)
    {
        const string fmt = "yyyyMMddHHmmss";
        if (DateTime.TryParseExact(start, fmt, CultureInfo.InvariantCulture, DateTimeStyles.None, out var s) &&
            DateTime.TryParseExact(end, fmt, CultureInfo.InvariantCulture, DateTimeStyles.None, out var e))
            return (long)Math.Max(0, (e - s).TotalSeconds);
        return -1;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await SweepMissedAsync(stoppingToken);
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[CallResult] 未接扫描异常，下一周期重试");
            }
            await Task.Delay(TimeSpan.FromSeconds(60), stoppingToken);
        }
    }
}
