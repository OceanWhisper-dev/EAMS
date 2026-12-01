using System.Collections.Concurrent;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using System.Xml;
using Dapper;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

// CS0618: System.Data.SqlClient 已过时，但 Windows 上兼容 SQL Server 2005 仍需使用（与 ErpConnectionFactory 一致）
#pragma warning disable CS0618

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>EAI 交换配置（appsettings "EaiSettings" 节）</summary>
public class EaiSettings
{
    /// <summary>EAI 入口路径（U8 EAI 组件固定为 /u8eai/import.asp）</summary>
    public string UriPath { get; set; } = "/u8eai/import.asp";
    /// <summary>本地（同机房）U8 服务器主机名或 IP</summary>
    public string LocalSrv { get; set; } = "u8srv";
    public int LocalPort { get; set; } = 80;
    /// <summary>EAI 请求超时（秒）。旧工具为 600s，U8 EAI 单据量大时较慢</summary>
    public int TimeoutSeconds { get; set; } = 600;
}

/// <summary>
/// U8 EAI 客户端（Web 化迁移自 WinForms 工具 EAIExchange_0.3 的 erpEAI.eaiHelper）
/// · 构造 ufinterface XML（Query 请求 / 导入请求交换 sender/receiver）
/// · UFMeta_{账套} 元数据库读取：单据目录（EAI_Operation）、节点字段映射（EAI_RsXml）、外部账套（EAI_SenderAccount）
/// · HTTP 分发到 U8 EAI（http://{srv}:{port}{UriPath}，POST body=XML，超时 600s）
/// 交换日志（eai_log 全文留痕）由 EaiExchangeService 在调用侧写入。
/// </summary>
public partial class EaiClient : IEaiClient
{
    static EaiClient()
    {
        // GB2312/GBK（代码页 936）属 Windows 代码页，.NET 8 需显式注册编码提供器方可使用
        Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);
    }

    /// <summary>
    /// EAI 替换规则正则缓存（H4 修复）：模式来自配置表（有限集合），此前每节点每规则重复
    /// new Regex 编译；按模式缓存后每规则仅编译一次。
    /// </summary>
    private static readonly ConcurrentDictionary<string, Regex> ReplRegexCache = new(StringComparer.Ordinal);

    private readonly HttpClient _http;
    private readonly Data.ErpConnectionFactory _erpFactory;
    private readonly EaiSettings _settings;
    private readonly ILogger<EaiClient> _logger;

    public EaiClient(HttpClient http, Data.ErpConnectionFactory erpFactory,
        IOptions<EaiSettings> settings, ILogger<EaiClient> logger)
    {
        _http = http;
        _erpFactory = erpFactory;
        _settings = settings.Value;
        _logger = logger;
        _http.Timeout = TimeSpan.FromSeconds(Math.Max(30, _settings.TimeoutSeconds));
    }

    // ==================== UFMeta 元数据 ====================

    /// <summary>单据目录：读 EAI_Operation(Name='DIR') 解析 EAI XML（roottag→vouchName，family/display→描述）</summary>
    public async Task<List<EaiVouchInfo>> GetVouchsAsync(string accId)
    {
        var dirXml = await QueryUfmetaScalarAsync<string>(accId,
            "SELECT Content FROM EAI_Operation WHERE Name = @Name", new { Name = "DIR" })
            ?? throw new InvalidOperationException($"UFMeta_{accId} 中未找到 EAI_Operation(DIR) 配置，请检查账套号与 U8 EAI 组件安装");

        var doc = new XmlDocument();
        doc.LoadXml(dirXml);
        var result = new List<EaiVouchInfo>();
        var root = doc.SelectSingleNode("EAI") ?? throw new InvalidOperationException("EAI_Operation(DIR) 内容不是合法的 EAI 目录 XML");
        foreach (XmlNode familyNode in root.ChildNodes)
        {
            var family = familyNode.Attributes?["description"]?.Value ?? string.Empty;
            foreach (XmlNode vouchNode in familyNode.ChildNodes)
                result.Add(new EaiVouchInfo(vouchNode.Name, family, vouchNode.Attributes?["description"]?.Value ?? vouchNode.Name));
        }
        return result;
    }

    /// <summary>节点字段映射：读 EAI_RsXml(Name='{vouch}XmlRS') 解析 ufinterface 子节点（name/description/字段）</summary>
    public async Task<List<EaiVouchNodeInfo>> GetVouchNodesAsync(string accId, string vouchName)
    {
        var rsName = $"{vouchName}XmlRS";
        var rsXml = await QueryUfmetaScalarAsync<string>(accId,
            "SELECT Content FROM EAI_RsXml WHERE Name = @Name", new { Name = rsName })
            ?? throw new InvalidOperationException($"UFMeta_{accId} 中未找到 EAI_RsXml({rsName}) 配置");

        var doc = new XmlDocument();
        doc.LoadXml(rsXml);
        var result = new List<EaiVouchNodeInfo>();
        var root = doc.SelectSingleNode("ufinterface") ?? throw new InvalidOperationException($"EAI_RsXml({rsName}) 内容不是合法的 ufinterface XML");
        foreach (XmlNode l1 in root.ChildNodes)
        {
            foreach (XmlNode l2 in l1.ChildNodes)
            {
                if (l2 is XmlComment) continue; // 对齐旧 analyticXMLVouchNode：跳过注释节点
                var title = l2.Attributes?["description"]?.Value ?? string.Empty;
                result.Add(new EaiVouchNodeInfo(l2.Name, title, l2.InnerText));
            }
        }
        return result;
    }

    /// <summary>EAI 外部账套列表：读当前配置 ERP 年度库的 EAI_SenderAccount（对齐旧 getAccID 从 erpDBConn 读取）</summary>
    public async Task<List<string>> GetSenderAccountsAsync()
    {
        using var conn = _erpFactory.CreateConnection();
        var list = await conn.QueryAsync<string>("SELECT sa_sendercode FROM EAI_SenderAccount");
        return list.Where(s => !string.IsNullOrEmpty(s)).Distinct().ToList();
    }

    private async Task<T?> QueryUfmetaScalarAsync<T>(string accId, string sql, object param)
    {
        using var conn = _erpFactory.CreateMetaConnection(accId);
        return await conn.QueryFirstOrDefaultAsync<T>(sql, param);
    }

    // ==================== Query 请求 XML 构造（对齐旧 queryXmlRequest/setVouchXmlRequest） ====================

    /// <summary>
    /// 构造 EAI 查询请求 XML：
    /// &lt;ufinterface sender=账套 receiver=u8 roottag=单据名 proc=Query family= display= paginate=0&gt;
    ///   &lt;{单据名} code=账套 bincrementout=n type=[""(逐条条件)|custom(SQL脚本)]&gt;
    ///     &lt;sql value="脚本" logic=""/&gt; 或 &lt;field name operation value logic display/&gt;...
    /// </summary>
    public string BuildQueryRequestXml(string accId, EaiVouchInfo vouch, List<EaiFilterDto> filters)
    {
        var doc = new XmlDocument();

        var uNode = doc.CreateElement("ufinterface");
        SetAttr(uNode, "sender", accId);
        SetAttr(uNode, "receiver", "u8");
        SetAttr(uNode, "roottag", vouch.VouchName);
        SetAttr(uNode, "proc", EaiXmlProc.Query.ToString());
        SetAttr(uNode, "docid", string.Empty);
        SetAttr(uNode, "codeexchanged", "n");
        SetAttr(uNode, "exportneedexch", "n");
        SetAttr(uNode, "dynamicdate", DateTime.Now.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture));
        SetAttr(uNode, "family", vouch.VouchFamily);
        SetAttr(uNode, "display", vouch.VouchDisplay);
        SetAttr(uNode, "paginate", "0");

        var vNode = doc.CreateElement(vouch.VouchName);
        var scriptFilter = filters.FirstOrDefault(f => !string.IsNullOrEmpty(f.FilterWhereScript));
        SetAttr(vNode, "code", accId);
        SetAttr(vNode, "bincrementout", "n");
        if (scriptFilter != null)
        {
            // SQL 脚本模块（type=custom）：整段 where 脚本
            SetAttr(vNode, "type", "custom");
            var sNode = doc.CreateElement("sql");
            SetAttr(sNode, "value", scriptFilter.FilterWhereScript ?? string.Empty);
            SetAttr(sNode, "logic", scriptFilter.FilterLink ?? string.Empty);
            vNode.AppendChild(sNode);
        }
        else if (filters.Count > 0)
        {
            // 逐条条件模块（type 置空）：field name/operation/value/logic/display
            SetAttr(vNode, "type", string.Empty);
            foreach (var f in filters)
            {
                var fNode = doc.CreateElement("field");
                // 日期值格式化 yyyy-MM-dd（对齐旧逻辑 DateTime.TryParse）
                var value = f.FilterValue ?? string.Empty;
                if (DateTime.TryParse(f.FilterValue, CultureInfo.CurrentCulture, DateTimeStyles.None, out var dtValue))
                    value = dtValue.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
                SetAttr(fNode, "name", f.FilterField ?? string.Empty);
                SetAttr(fNode, "operation", f.FilterComp ?? string.Empty);
                SetAttr(fNode, "value", value);
                SetAttr(fNode, "logic", f.FilterLink ?? string.Empty);
                SetAttr(fNode, "display", f.FilterDisplay ?? string.Empty);
                vNode.AppendChild(fNode);
            }
        }
        uNode.AppendChild(vNode);
        doc.AppendChild(uNode);

        return Serialize(doc);
    }

    // ==================== 导入请求 XML 构造（对齐旧 ImportXmlRequest） ====================

    /// <summary>
    /// 将查询结果 XML 转为导入请求：校验 roottag 与单据名一致、数据行 ≥1；
    /// 交换 sender/receiver（sender=目标导入账套，receiver=原查询账套），置 proc。
    /// </summary>
    public string BuildImportRequestXml(string vouchName, EaiXmlProc proc, string xmlImport, string senderAccId)
    {
        var doc = new XmlDocument();
        doc.LoadXml(xmlImport);
        var uNode = doc.SelectSingleNode("ufinterface") ?? throw new ArgumentException("导入 XML 缺少 ufinterface 根节点");

        if (uNode.Attributes?["roottag"]?.Value == vouchName)
        {
            if (uNode.SelectNodes(vouchName)!.Count < 1)
                throw new ArgumentOutOfRangeException("ufinterface -> " + vouchName,
                    "传入的单据名与导入Xml内的单据名不一致,或者Xml内无数据，请检查！");
        }
        else
        {
            throw new ArgumentOutOfRangeException("ufinterface.roottag", "传入的单据名与导入Xml内的单据名不一致，请检查！");
        }

        // 交换 sender 和 receiver
        var receiver = uNode.Attributes["sender"]?.Value ?? string.Empty;
        SetNodeAttr(uNode, "sender", senderAccId);
        SetNodeAttr(uNode, "receiver", receiver);
        SetNodeAttr(uNode, "proc", proc.ToString());

        return Serialize(doc);
    }

    // ==================== EAI 分发（对齐旧 doEaiDistribute） ====================

    /// <summary>POST XML 到 U8 EAI，返回响应文本（本地通道：EaiSettings.LocalSrv/LocalPort）。</summary>
    public async Task<string> PostEaiAsync(string accId, EaiXmlProc proc, string vouchName, string xmlRequest)
    {
        var url = new UriBuilder("http", _settings.LocalSrv, _settings.LocalPort, _settings.UriPath).Uri.ToString();

        _logger.LogInformation("[EaiClient] {Proc} {Vouch} -> {Url}（{Len} 字节）", proc, vouchName, url, xmlRequest.Length);

        using var content = new StringContent(xmlRequest, Encoding.UTF8, "application/x-www-form-urlencoded");
        var httpResponse = await _http.PostAsync(url, content);
        var bytes = await httpResponse.Content.ReadAsByteArrayAsync();

        // 响应解码：U8 EAI 统一 GBK（请求侧发 UTF-8，响应侧为 GBK COM 组件）——
        // GBK 字节按 UTF-8 解码常恰好成合法序列而"成功"，整段乱码，必须显式 GB2312
        var result = Encoding.GetEncoding("GB2312").GetString(bytes);

        if (!httpResponse.IsSuccessStatusCode)
            throw new InvalidOperationException($"U8 EAI 返回 HTTP {(int)httpResponse.StatusCode}：{Truncate(result, 500)}");

        return result;
    }

    // ==================== 值替换（对齐旧 Form1.replaceNodeValue） ====================

    /// <summary>
    /// 对查询结果 XML 应用值替换规则（四种，按 ReplIndex 顺序执行）：
    /// ① from_node 非空 → 取该节点文本作为目标值；② is_regex → 正则逐匹配替换；
    /// ③ src='*' → 整值替换；④ 其他 → 文本 Replace。
    /// </summary>
    public string ApplyReplacements(string xml, List<EaiReplaceDto> replaces)
    {
        if (replaces.Count == 0) return xml;
        var doc = new XmlDocument();
        doc.LoadXml(xml);
        foreach (var r in replaces.OrderBy(o => o.ReplIndex ?? 0))
        {
            var nodes = doc.SelectNodes("//" + r.ReplNode);
            if (nodes == null) continue;
            foreach (XmlNode n in nodes)
            {
                if (!string.IsNullOrEmpty(r.ReplFromNode))
                {
                    var desc = n.ParentNode?.SelectSingleNode("//" + r.ReplFromNode)?.InnerText;
                    if (desc != null) n.InnerText = desc;
                }
                else if (r.ReplIsRegex == true)
                {
                    if (string.IsNullOrEmpty(r.ReplSrc)) continue;
                    var regex = ReplRegexCache.GetOrAdd(r.ReplSrc, p => new Regex(p));
                    foreach (Match m in regex.Matches(n.InnerText))
                        n.InnerText = n.InnerText.Replace(m.Value, r.ReplDes ?? string.Empty);
                }
                else if (string.IsNullOrEmpty(r.ReplSrc) || r.ReplSrc == "*")
                {
                    // 源值留空或 '*'：整值替换（空源值不能走 String.Replace，会抛 ArgumentException）
                    n.InnerText = r.ReplDes ?? string.Empty;
                }
                else
                {
                    n.InnerText = n.InnerText.Replace(r.ReplSrc, r.ReplDes ?? string.Empty);
                }
            }
        }
        return Serialize(doc);
    }

    // ==================== 工具 ====================

    /// <summary>序列化为 utf-8 声明的 XML 字符串（对齐旧 setXmlDeclaration("1.0","utf-8") + OuterXml）。
    /// ⚠️ 必须建在 MemoryStream 上：XmlWriter 建在 StringWriter 上时 XML 声明取自 TextWriter（恒为 utf-16），
    /// 与实际发送的 UTF-8 字节不一致会导致 U8 EAI 解析失败（返回 dsc=无法解析XML）。</summary>
    private static string Serialize(XmlDocument doc)
    {
        using var ms = new MemoryStream();
        var xw = System.Xml.XmlWriter.Create(ms, new System.Xml.XmlWriterSettings
        {
            Encoding = new UTF8Encoding(false), // 声明= utf-8，且不写 BOM（对齐旧行为）
            OmitXmlDeclaration = false,
            Indent = false
        });
        doc.Save(xw);
        xw.Flush();
        return Encoding.UTF8.GetString(ms.ToArray());
    }

    private static void SetAttr(XmlNode node, string name, string? value)
    {
        var attr = node.OwnerDocument!.CreateAttribute(name);
        attr.InnerText = value ?? string.Empty;
        if (!string.IsNullOrEmpty(value)) // 对齐旧 Node.getNode：空值属性不追加
            node.Attributes!.Append(attr);
    }

    private static void SetNodeAttr(XmlNode node, string name, string value)
    {
        var attr = node.Attributes?[name];
        if (attr == null)
        {
            attr = node.OwnerDocument!.CreateAttribute(name);
            node.Attributes!.Append(attr);
        }
        attr.InnerText = value ?? string.Empty;
    }

    private static string Truncate(string s, int max) => string.IsNullOrEmpty(s) || s.Length <= max ? s : s[..max] + "…";
}

#pragma warning restore CS0618
