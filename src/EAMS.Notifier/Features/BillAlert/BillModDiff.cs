using System.Text.RegularExpressions;
using EAMS.Notifier.Contracts;

namespace EAMS.Notifier.Features.BillAlert;

/// <summary>
/// 键字段序列化串的字段级 diff（功能二：生成修改记录 + 修改简述）。
/// 序列化格式（SQL 输出）：{客户代码}|{备注}|{收货地址}|&lt;row s="存货|数量|价税单价"/&gt;...
/// 明细行已在 SQL 内确定性排序（ORDER BY 存货,数量,价税单价）且经 FOR XML RAW 转义，新旧两侧格式一致，diff 结果稳定。
/// 表头三字段逐个比；明细按存货代码分组比（新增/删除存货、行数变化、逐行数量/价税变化）。
/// </summary>
public static partial class BillModDiff
{
    [GeneratedRegex(@"<row s=""([^""]*)""/>")]
    private static partial Regex RowRe();

    /// <summary>基线快照 vs 当前状态 → 修改记录列表（上限 50 条，防批量修改爆炸）</summary>
    public static List<BillModEntry> Diff(string? oldRaw, string? newRaw)
    {
        var (oHead, oLines) = Parse(oldRaw ?? "");
        var (nHead, nLines) = Parse(newRaw ?? "");
        var mods = new List<BillModEntry>();

        mods.AddIfChanged("header", "cus_code", "客户代码", oHead[0], nHead[0]);
        mods.AddIfChanged("header", "memo", "备注", oHead[1], nHead[1]);
        mods.AddIfChanged("header", "ship_addr", "收货地址", oHead[2], nHead[2]);

        var oG = GroupByInv(oLines);
        var nG = GroupByInv(nLines);
        foreach (var inv in oG.Keys.Union(nG.Keys).OrderBy(x => x, StringComparer.Ordinal))
        {
            if (!nG.ContainsKey(inv))
            {
                mods.Add(new BillModEntry { Scope = "detail", Key = "inv_del", Label = $"存货 {inv} 删除", Old = $"共{SumQty(oG[inv])}数量", New = "" });
                continue;
            }
            if (!oG.ContainsKey(inv))
            {
                mods.Add(new BillModEntry { Scope = "detail", Key = "inv_add", Label = $"存货 {inv} 新增", Old = "", New = $"共{SumQty(nG[inv])}数量" });
                continue;
            }
            var oL = oG[inv];
            var nL = nG[inv];
            if (oL.Count != nL.Count)
                mods.Add(new BillModEntry { Scope = "detail", Key = "line_count", Label = $"存货 {inv} 行数", Old = oL.Count.ToString(), New = nL.Count.ToString() });
            for (var i = 0; i < Math.Min(oL.Count, nL.Count); i++)
            {
                if (oL[i][1] != nL[i][1])
                    mods.Add(new BillModEntry { Scope = "detail", Key = "inv_qty", Label = $"存货 {inv} 数量", Old = oL[i][1], New = nL[i][1] });
                if (oL[i][2] != nL[i][2])
                    mods.Add(new BillModEntry { Scope = "detail", Key = "inv_price", Label = $"存货 {inv} 价税单价", Old = oL[i][2], New = nL[i][2] });
            }
        }

        return mods.Take(50).ToList();
    }

    /// <summary>修改简述（列表列 + 告警正文）：前 3 项拼接 + 总变更数；长值截断 30 字符</summary>
    public static string BuildSummary(IReadOnlyList<BillModEntry> mods)
    {
        if (mods.Count == 0) return "键字段数据已变化";
        var shown = mods.Take(3).Select(m => $"{m.Label} {Short(m.Old)}→{Short(m.New)}");
        var s = string.Join("；", shown);
        return mods.Count > 3 ? $"{s} 等共{mods.Count}处变更" : $"{s}（共{mods.Count}处变更）";
    }

    static string Short(string? v)
    {
        if (string.IsNullOrEmpty(v)) return "(空)";
        return v.Length > 30 ? v[..30] + "…" : v;
    }

    /// <summary>解析序列化串 → (表头[客户代码,备注,收货地址], 明细行[存货,数量,价税单价])</summary>
    static (string[] head, List<string[]> lines) Parse(string raw)
    {
        var sep = raw.IndexOf("<row", StringComparison.Ordinal);
        var headPart = sep < 0 ? raw : raw[..sep];
        var xmlPart = sep < 0 ? "" : raw[sep..];
        var hs = headPart.Split('|');
        var head = new[]
        {
            Unescape(hs.Length > 0 ? hs[0] : ""),
            Unescape(hs.Length > 1 ? hs[1] : ""),
            Unescape(hs.Length > 2 ? hs[2] : "")
        };
        var lines = RowRe().Matches(xmlPart)
            .Select(m => m.Groups[1].Value.Split('|').Select(Unescape).ToArray())
            .Where(a => a.Length >= 3)
            .ToList();
        return (head, lines);
    }

    static Dictionary<string, List<string[]>> GroupByInv(List<string[]> lines)
    {
        var g = new Dictionary<string, List<string[]>>();
        foreach (var l in lines)
        {
            if (!g.TryGetValue(l[0], out var list)) g[l[0]] = list = new List<string[]>();
            list.Add(l);
        }
        return g;
    }

    static double SumQty(List<string[]> lines) => lines.Sum(l => double.TryParse(l[1], out var q) ? q : 0);

    /// <summary>FOR XML RAW 转义还原（diff 两侧格式一致，展示值用还原后的明文）</summary>
    static string Unescape(string s) => s
        .Replace("&lt;", "<").Replace("&gt;", ">").Replace("&quot;", "\"").Replace("&apos;", "'").Replace("&amp;", "&");

    static void AddIfChanged(this List<BillModEntry> mods, string scope, string key, string label, string? oldV, string? newV)
    {
        if (oldV != newV)
            mods.Add(new BillModEntry { Scope = scope, Key = key, Label = label, Old = oldV, New = newV });
    }
}
