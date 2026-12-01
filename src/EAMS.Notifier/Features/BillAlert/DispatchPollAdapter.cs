using System.Data;
using System.Data.Common;
using EAMS.Notifier.Configuration;
using EAMS.Notifier.Contracts;
using EAMS.Notifier.Core.Dispatch;
using EAMS.Notifier.Core.Storage;
using Microsoft.Extensions.Options;

namespace EAMS.Notifier.Features.BillAlert;

/// <summary>
/// 发货单"打印后修改"告警适配器（DispatchPollAdapter，设计文档 4.1/5.1）。
/// 只读轮询 U8 生产年度库视图 dflview_customReport_FHDPrintimes（U8 侧维护，行级：DispatchList ⋈ PrintPolicy_VCH ⋈ 部门/业务员/客户）：
/// 打印='是' 且 退货标识='否' 且 保存时间 >= 打印时间 即候选（候选口径与旧触发器一致）；
/// 其上叠加**键字段指纹比对**过滤非数据操作（审核/弃审等只刷新 dModifySystime，键字段不变）：
/// 键字段 = 表头（DispatchList：cCusCode/cMemo/cShipAddress）+ 明细（DispatchLists 复数表：cInvCode/iQuantity/iTaxUnitPrice）。
/// **修改记录采集**：快照存 ufdata_008.dfl_NotifyBillFingerprint（指纹 MD5 + 序列化串快照）——
///   无快照/快照缺失（首次见单、旧版基线）= 建基线不告警；指纹一致 = 数据未变（审核/弃审等）跳过；
///   指纹不一致 = 字段级 diff（BillModDiff）→ 告警（正文/简述含变更明细）→ 修改记录写 PG notify_bill_modlog → 快照刷新为当前状态。
/// 快照每次记录后刷新：该单后续每一次数据修改都会被追踪（修改记录按单据聚合，前端弹窗展示全部记录）。
/// 视图无修改人字段，LEFT JOIN DispatchList 取 cModifier 并以其非空排除"从未修改"单据
/// （视图保存时间对未修改单回落到建单时间，同秒建单+打印会误报）。按 DLID 聚合：一单一轮一条告警。
/// 消费游标存 ufdata_008.dfl_NotifyCursor（EAMS 自有辅助库），为"保存时间主 + DLID 同秒兜底"复合游标
/// （DLID 在年度库内非时间单调）；首次启用前必须基线化 last_modifysystime=GETDATE()，否则轮询跳过。
/// 写入顺序：事件落库（幂等返回 eventId）→ 修改记录（唯一索引幂等）→ 快照刷新；任一失败整轮下轮重试（游标不推进）。
/// 连接经 ErpU8Access：从 PG erp_settings_datasource 实时读取 ERP 数据源（默认 erp_u871_currentYear），
/// 跨年在 EAMS"系统设置>数据源配置"改 Database= 即自动跟随；平台分支 Windows=SqlClient（SQL2005）/ Linux=ODBC/FreeTDS。
/// 幂等：SourceRef = dlid + dmodifysystime（notify_event 唯一约束兜底）。
/// </summary>
public sealed class DispatchPollAdapter : BackgroundService
{
    private readonly EventDispatcher _dispatcher;
    private readonly NotifyRepository _repo;
    private readonly DispatchPollOptions _options;
    private readonly ErpU8Access _erpAccess;
    private readonly ILogger<DispatchPollAdapter> _logger;

    public DispatchPollAdapter(EventDispatcher dispatcher, NotifyRepository repo, IOptions<DispatchPollOptions> options,
        ErpU8Access erpAccess, ILogger<DispatchPollAdapter> logger)
    {
        _dispatcher = dispatcher;
        _repo = repo;
        _options = options.Value;
        _erpAccess = erpAccess;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        if (!_options.Enabled)
        {
            _logger.LogInformation("[DispatchPoll] 告警轮询适配器未启用（DispatchPoll:Enabled=false）");
            return;
        }

        await EnsureAuxTablesAsync(stoppingToken);
        _logger.LogInformation("[DispatchPoll] 告警轮询已启动，间隔 {Seconds}s（数据源 {DataSource}）", _options.IntervalSeconds, _options.DataSourceName);

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await PollOnceAsync(stoppingToken);
            }
            catch (OperationCanceledException) { break; }
            catch (Exception ex)
            {
                // 事件源隔离：轮询失败只记录，等待下一轮（游标未推进，事件不丢）
                _logger.LogWarning(ex, "[DispatchPoll] 轮询失败，等待下一轮");
            }
            await Task.Delay(TimeSpan.FromSeconds(Math.Max(5, _options.IntervalSeconds)), stoppingToken);
        }
    }

    /// <summary>辅助库对象幂等初始化（游标表 + 键字段指纹/快照表，均为 EAMS 自有对象）</summary>
    private async Task EnsureAuxTablesAsync(CancellationToken ct)
    {
        const string sql = """
            IF OBJECT_ID('dbo.dfl_NotifyCursor') IS NULL
            BEGIN
                CREATE TABLE dbo.dfl_NotifyCursor (
                    event_type         VARCHAR(50) NOT NULL PRIMARY KEY,
                    last_dlid          INT         NOT NULL DEFAULT 0,
                    last_modifysystime DATETIME    NULL,
                    updated_at         DATETIME    NOT NULL DEFAULT GETDATE()
                );
            END
            IF NOT EXISTS (SELECT 1 FROM dbo.dfl_NotifyCursor WHERE event_type = 'erp.bill.modified-after-print')
                INSERT dbo.dfl_NotifyCursor (event_type) VALUES ('erp.bill.modified-after-print');
            IF OBJECT_ID('dbo.dfl_NotifyBillFingerprint') IS NULL
            BEGIN
                -- 键字段指纹+快照：dlid → MD5(明细键字段+表头字段序列化)；体量与单据数同阶（每年数千行），暂不挂清理
                CREATE TABLE dbo.dfl_NotifyBillFingerprint (
                    dlid        BIGINT        NOT NULL PRIMARY KEY,
                    fingerprint VARCHAR(32)   NOT NULL,
                    snapshot    NVARCHAR(MAX) NULL,
                    updated_at  DATETIME      NOT NULL DEFAULT GETDATE()
                );
            END
            -- 幂等迁移：旧版表（仅指纹列）补快照列（字段级 diff 需要基线序列化串）
            IF COL_LENGTH('dbo.dfl_NotifyBillFingerprint', 'snapshot') IS NULL
                ALTER TABLE dbo.dfl_NotifyBillFingerprint ADD snapshot NVARCHAR(MAX) NULL;
            """;
        await using var conn = await _erpAccess.CreateAuxiliaryConnectionAsync();
        await conn.OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = sql;
        await cmd.ExecuteNonQueryAsync(ct);
    }

    private async Task PollOnceAsync(CancellationToken ct)
    {
        var (lastDlid, lastModifyTime) = await ReadCursorAsync(ct);

        // 游标必须已基线化（last_modifysystime 非空）：初始部署/开发库首次启用时需
        // UPDATE dfl_NotifyCursor SET last_modifysystime=GETDATE()，只对新修改告警、不回放历史存量
        if (lastModifyTime == null)
        {
            _logger.LogDebug("[DispatchPoll] 游标未基线化（last_modifysystime 为空），本轮跳过。基线化：UPDATE dbo.dfl_NotifyCursor SET last_modifysystime=GETDATE() WHERE event_type='erp.bill.modified-after-print'");
            return;
        }

        // 候选查询：打印后修改（保存时间 >= 打印时间；游标"时间主 + DLID 同秒兜底"——DLID 在年度库内非时间单调）。
        // Fingerprint 列：候选单的键字段**序列化串**（表头 DispatchList：cCusCode/cMemo/cShipAddress，复用外层已 JOIN 的 dl
        // + 明细 DispatchLists 复数表：cInvCode/iQuantity/iTaxUnitPrice，确定性排序）；MD5 在客户端计算
        // （SQL2005 的 CONVERT(VARCHAR, binary, 2) 不支持 style 参数、返回原始字节——开发库实测确认，故不用 HASHBYTES；
        //  .NET 标准 MD5 输出 32 位小写 hex）。
        // 审核/弃审等状态操作不改变这些字段 → 指纹不变 → 被分支判定过滤，不告警。
        // 两层结构（SQL Server 错误 130：聚合函数参数不能包含子查询）：内层行级计算序列化，外层对普通列 GROUP BY + MAX；
        // FOR XML RAW 的序列化列必须显式命名（AS s）。列名/表名已在 UFDATA_008_2026 开发库实测核对。
        // 连接已落在当前年度库（连接串 Database= 由数据源配置维护），SQL 无需跨库前缀。
        const string sql = """
            ;WITH cand AS (
                SELECT CAST(v.DLID AS BIGINT) AS DLID, v.单据编码 AS Code, v.客户名称 AS CusName,
                       v.审核人 AS Auditor, v.部门名称 AS DeptName, v.业务员 AS Salesman,
                       dl.cMaker, dl.cmodifier,
                       v.保存时间 AS ModifyTime, v.打印时间 AS PrintTime,
                       ISNULL(dl.cCusCode,'') + '|' + ISNULL(dl.cMemo,'') + '|' + ISNULL(dl.cShipAddress,'') + '|'
                       + ISNULL((SELECT (ISNULL(d2.cInvCode,'') + '|' + CONVERT(VARCHAR(20), d2.iQuantity) + '|' + CONVERT(VARCHAR(20), d2.iTaxUnitPrice)) AS s
                                 FROM dbo.DispatchLists d2
                                 WHERE d2.DLID = dl.DLID
                                 ORDER BY d2.cInvCode, d2.iQuantity, d2.iTaxUnitPrice
                                 FOR XML RAW), '') AS Fingerprint
                FROM dbo.dflview_customReport_FHDPrintimes v
                LEFT JOIN dbo.DispatchList dl ON dl.DLID = CAST(v.DLID AS BIGINT)
                WHERE v.打印 = N'是'
                  AND v.退货标识 = N'否'
                  AND dl.dModifySystime IS NOT NULL
                  AND v.保存时间 >= v.打印时间
                  AND (v.保存时间 > @LastModifyTime
                       OR (v.保存时间 = @LastModifyTime AND CAST(v.DLID AS BIGINT) > @LastDlid))
            )
            SELECT TOP 50 DLID, Code, CusName, Auditor, DeptName, Salesman, cMaker, cmodifier,
                   MAX(ModifyTime) AS ModifyTime, MAX(PrintTime) AS PrintTime, MAX(Fingerprint) AS Fingerprint
            FROM cand
            GROUP BY DLID, Code, CusName, Auditor, DeptName, Salesman, cMaker, cmodifier
            ORDER BY MAX(ModifyTime), DLID
            """;

        var rows = new List<PollRow>();
        await using (var conn = await _erpAccess.CreateYearConnectionAsync())
        {
            await conn.OpenAsync(ct);
            await using var cmd = conn.CreateCommand();
            cmd.CommandText = sql;
            AddParam(cmd, "@LastDlid", lastDlid);
            AddParam(cmd, "@LastModifyTime", lastModifyTime);
            await using var reader = await cmd.ExecuteReaderAsync(ct);
            while (await reader.ReadAsync(ct))
            {
                var raw = reader["Fingerprint"] as string ?? "";
                rows.Add(new PollRow
                {
                    Dlid = Convert.ToInt64(reader["DLID"]),
                    Code = reader["Code"] as string ?? "",
                    CusName = reader["CusName"] as string,
                    Auditor = reader["Auditor"] as string,
                    DeptName = reader["DeptName"] as string,
                    Salesman = reader["Salesman"] as string,
                    Maker = reader["cMaker"] as string,
                    Modifier = reader["cmodifier"] as string,
                    ModifyTime = reader["ModifyTime"] as DateTime?,
                    PrintTime = reader["PrintTime"] as DateTime?,
                    Raw = raw,
                    Fingerprint = Md5Hex(raw)
                });
            }
        }

        if (rows.Count == 0) return;

        // 分支判定（对照辅助库快照）：基线（无快照/快照缺失）/ 跳过（指纹一致）/ 变更（diff + 告警 + 修改记录 + 快照刷新）
        var snaps = await ReadSnapshotsAsync(rows.Select(r => r.Dlid).ToList(), ct);
        var baselines = 0;
        var alerts = 0;

        foreach (var row in rows)
        {
            if (!snaps.TryGetValue(row.Dlid, out var snap) || snap.Fingerprint == null || snap.Snapshot == null)
            {
                // 首次见单，或旧版基线无快照（旧表只存 MD5）→ 建/补基线，不告警
                await SaveSnapshotAsync(row.Dlid, row.Fingerprint, row.Raw, ct);
                baselines++;
                continue;
            }

            if (string.Equals(snap.Fingerprint, row.Fingerprint, StringComparison.OrdinalIgnoreCase))
                continue; // 数据未变（审核/弃审等状态操作只刷新 dModifySystime）

            // 数据变更：字段级 diff → 告警 → 修改记录 → 快照刷新（任一步失败上抛 → 游标不推进、整轮下轮重试，各步均幂等）
            var mods = BillModDiff.Diff(snap.Snapshot, row.Raw);
            var summary = BillModDiff.BuildSummary(mods);
            var evt = BuildEvent(row, summary, mods);
            await _dispatcher.DispatchAsync(evt); // 幂等（SourceRef），成功后 e.Id = eventId
            await _repo.AddBillModlogsAsync(evt.Id, row.Code, row.Dlid, row.ModifyTime, row.Modifier, mods);
            await SaveSnapshotAsync(row.Dlid, row.Fingerprint, row.Raw, ct);
            alerts++;
        }

        // 游标推进至全部候选行的最大保存时间/DLID（含跳过与基线行——否则下轮重复扫描）
        var maxModify = rows.Select(r => r.ModifyTime).Max();
        var maxDlid = rows.Max(r => r.Dlid);
        await SaveCursorAsync(maxDlid, maxModify, ct);

        var skipped = rows.Count - baselines - alerts;
        _logger.LogInformation("[DispatchPoll] 本轮候选 {Count} 条：告警 {Alerts}，建基线 {Baselines}，跳过(数据未变) {Skipped}；游标推进至 {ModifyTime} / DLID {Cursor}",
            rows.Count, alerts, baselines, skipped, maxModify?.ToString("yyyy-MM-dd HH:mm:ss"), maxDlid);
    }

    /// <summary>按 DLID 批量读指纹+快照（dlid 来自本库查询结果，直接内联无注入风险）</summary>
    private async Task<Dictionary<long, (string? Fingerprint, string? Snapshot)>> ReadSnapshotsAsync(IReadOnlyList<long> dlids, CancellationToken ct)
    {
        var result = new Dictionary<long, (string?, string?)>(dlids.Count);
        if (dlids.Count == 0) return result;
        await using var conn = await _erpAccess.CreateAuxiliaryConnectionAsync();
        await conn.OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT dlid, fingerprint, snapshot FROM dbo.dfl_NotifyBillFingerprint WHERE dlid IN (" + string.Join(",", dlids) + ")";
        await using var r = await cmd.ExecuteReaderAsync(ct);
        while (await r.ReadAsync(ct))
            result[Convert.ToInt64(r["dlid"])] = (r["fingerprint"] as string, r["snapshot"] as string);
        return result;
    }

    /// <summary>写入/刷新快照（幂等 upsert；整轮重试时写同值）</summary>
    private async Task SaveSnapshotAsync(long dlid, string fingerprint, string raw, CancellationToken ct)
    {
        await using var conn = await _erpAccess.CreateAuxiliaryConnectionAsync();
        await conn.OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            IF EXISTS (SELECT 1 FROM dbo.dfl_NotifyBillFingerprint WHERE dlid=@D)
                UPDATE dbo.dfl_NotifyBillFingerprint SET fingerprint=@F, snapshot=@S, updated_at=GETDATE() WHERE dlid=@D
            ELSE
                INSERT dbo.dfl_NotifyBillFingerprint (dlid, fingerprint, snapshot) VALUES (@D, @F, @S)
            """;
        var pD = cmd.CreateParameter(); pD.ParameterName = "@D"; pD.Value = dlid;
        var pF = cmd.CreateParameter(); pF.ParameterName = "@F"; pF.Value = fingerprint;
        var pS = cmd.CreateParameter(); pS.ParameterName = "@S"; pS.Value = raw;
        cmd.Parameters.Add(pD);
        cmd.Parameters.Add(pF);
        cmd.Parameters.Add(pS);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>键字段序列化串的 MD5（32 位小写 hex；SQL2005 无法在库内安全转 hex，故在客户端计算）</summary>
    private static string Md5Hex(string input)
    {
        var bytes = System.Security.Cryptography.MD5.HashData(System.Text.Encoding.UTF8.GetBytes(input ?? ""));
        return Convert.ToHexString(bytes).ToLowerInvariant();
    }

    private static NotifyEvent BuildEvent(PollRow row, string summary, List<BillModEntry> mods)
    {
        var payload = System.Text.Json.JsonSerializer.Serialize(new
        {
            billType = "DispatchList",
            billCode = row.Code,
            dlid = row.Dlid,
            cusName = row.CusName,
            auditor = row.Auditor,
            deptName = row.DeptName,
            salesman = row.Salesman,
            maker = row.Maker,
            modifier = row.Modifier,
            modifyTime = row.ModifyTime,
            printTime = row.PrintTime,
            modsSummary = summary,
            mods = mods.Select(m => new { m.Scope, m.Key, m.Label, m.Old, m.New })
        });

        return new NotifyEvent
        {
            Type = BillAlertEventTypes.ModifiedAfterPrint,
            Priority = NotifyPriorities.Alert,
            RouteKey = null,
            Title = $"发货单打印后修改警告：{row.Code}",
            Body = $"单据 {row.Code}（客户：{row.CusName}，部门：{row.DeptName}）在打印后发生数据修改：{summary}。修改人：{row.Modifier ?? row.Maker}，修改时间：{row.ModifyTime:yyyy-MM-dd HH:mm}，最后打印：{row.PrintTime:yyyy-MM-dd HH:mm}",
            ClickUrl = "/erp/dispatch?code=" + Uri.EscapeDataString(row.Code),
            Payload = payload,
            SourceRef = $"{row.Dlid}|{row.ModifyTime:yyyyMMddHHmmss}"
        };
    }

    private async Task<(long dlid, DateTime? modifyTime)> ReadCursorAsync(CancellationToken ct)
    {
        await using var conn = await _erpAccess.CreateAuxiliaryConnectionAsync();
        await conn.OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = "SELECT last_dlid, last_modifysystime FROM dbo.dfl_NotifyCursor WHERE event_type='erp.bill.modified-after-print'";
        await using var r = await cmd.ExecuteReaderAsync(ct);
        if (await r.ReadAsync(ct))
            return (Convert.ToInt64(r["last_dlid"]), r["last_modifysystime"] as DateTime?);
        return (0, null);
    }

    private async Task SaveCursorAsync(long dlid, DateTime? modifyTime, CancellationToken ct)
    {
        await using var conn = await _erpAccess.CreateAuxiliaryConnectionAsync();
        await conn.OpenAsync(ct);
        await using var cmd = conn.CreateCommand();
        cmd.CommandText = """
            UPDATE dbo.dfl_NotifyCursor
            SET last_dlid=@Dlid, last_modifysystime=@ModifyTime, updated_at=GETDATE()
            WHERE event_type='erp.bill.modified-after-print'
            """;
        AddParam(cmd, "@Dlid", dlid);
        AddParam(cmd, "@ModifyTime", (object?)modifyTime ?? DBNull.Value);
        await cmd.ExecuteNonQueryAsync(ct);
    }

    /// <summary>命名参数添加（Windows=SqlParameter / Linux=OdbcParameter，兼容层按名重排为位置参数）</summary>
    private static void AddParam(DbCommand cmd, string name, object value)
    {
        var p = cmd.CreateParameter();
        p.ParameterName = name;
        p.Value = value;
        cmd.Parameters.Add(p);
    }

    private sealed class PollRow
    {
        public long Dlid { get; set; }
        public string Code { get; set; } = "";
        public string? CusName { get; set; }
        public string? Auditor { get; set; }
        public string? DeptName { get; set; }
        public string? Salesman { get; set; }
        public string? Maker { get; set; }
        public string? Modifier { get; set; }
        public DateTime? ModifyTime { get; set; }
        public DateTime? PrintTime { get; set; }
        public string Raw { get; set; } = "";          // 键字段序列化串（表头三字段 + 明细 FOR XML）
        public string Fingerprint { get; set; } = "";  // MD5(Raw)
    }
}
