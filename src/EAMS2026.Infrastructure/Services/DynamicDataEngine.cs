using System.Net;
using System.Text.RegularExpressions;
using System.Text.Json;
using Dapper;
using EAMS2026.Domain.Interfaces;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Services;

public class DynamicDataEngine : IDynamicDataEngine
{
    private readonly DbConnectionFactory _connectionFactory;
    private readonly HttpClient _httpClient;

    /// <summary>
    /// 已知安全的数据库表名白名单（防止 SQL 注入通过表名注入）
    /// </summary>
    private static readonly HashSet<string> KnownSafeTables = new(StringComparer.OrdinalIgnoreCase)
    {
        "sys_users",
        "sys_roles",
        "sys_employees",
        "sys_departments",
        "sys_operation_logs",
        "sys_messages",
        "sys_user_roles",
        "sys_permissions",
        "sys_role_permissions",
        "sys_notifications"
    };

    public DynamicDataEngine(DbConnectionFactory connectionFactory, HttpClient httpClient)
    {
        _connectionFactory = connectionFactory;
        _httpClient = httpClient;
    }

    /// <summary>
    /// 验证表名是否在白名单中，防止 SQL 注入
    /// </summary>
    private static void ValidateTableName(string tableName)
    {
        if (string.IsNullOrWhiteSpace(tableName))
            throw new ArgumentException("表名不能为空");
        if (!KnownSafeTables.Contains(tableName))
            throw new ArgumentException($"不安全的表名 '{tableName}'，仅允许预定义的安全表名");
    }

    public async Task<object> ExecuteAsync(string dataSourceType, string? dataSourceConfig)
    {
        if (string.IsNullOrEmpty(dataSourceConfig)) return new Dictionary<string, object>();

        Dictionary<string, object> config;
        try
        {
            config = JsonSerializer.Deserialize<Dictionary<string, object>>(dataSourceConfig)
                ?? new Dictionary<string, object>();
        }
        catch (JsonException)
        {
            throw new ArgumentException("数据源配置不是有效的JSON格式，请输入正确的JSON字符串");
        }

        // 如果是 builtin 类型，从配置中读取真正的类型
        if (dataSourceType == "builtin" && config.TryGetValue("type", out var typeObj))
        {
            dataSourceType = typeObj.ToString() ?? "";
        }

        return dataSourceType switch
        {
            "sql" => await ExecuteSqlAsync(config),
            "api" => await ExecuteApiAsync(config),
            "count" => await ExecuteCountAsync(config),
            "recent_logs" => await ExecuteRecentLogsAsync(config),
            "unread_messages" => await ExecuteUnreadMessagesAsync(),
            _ => new Dictionary<string, object>()
        };
    }

    private async Task<object> ExecuteSqlAsync(Dictionary<string, object> config)
    {
        if (!config.TryGetValue("sql", out var sqlObj) || sqlObj == null)
            return new Dictionary<string, object>();

        var sql = sqlObj.ToString() ?? "";
        var parameters = new Dictionary<string, object>();

        if (config.TryGetValue("parameters", out var paramObj) && paramObj != null)
        {
            var paramJson = paramObj.ToString() ?? "{}";
            parameters = JsonSerializer.Deserialize<Dictionary<string, object>>(paramJson) ?? new Dictionary<string, object>();
        }

        // 尝试从 SQL 中提取表名进行白名单验证
        ExtractAndValidateTableNames(sql);

        using var conn = _connectionFactory.CreateConnection();
        var dynamicParams = new DynamicParameters();
        foreach (var (key, value) in parameters)
        {
            dynamicParams.Add(key, value);
        }

        var rows = await conn.QueryAsync(sql, dynamicParams);
        return rows.ToList();
    }

    /// <summary>
    /// 从 SQL 中提取表名并进行白名单验证
    /// </summary>
    private static void ExtractAndValidateTableNames(string sql)
    {
        if (string.IsNullOrWhiteSpace(sql)) return;

        // D-SQLI 强化：拒绝正则白名单可绕过的方式——
        // 1) 子查询表来源 `FROM (` / `JOIN (`（可绕过表名白名单访问任意表）
        // 2) CTE `WITH xxx AS`（同样可绕过白名单）
        // 3) 多语句/注释（; -- /* UNION 等）
        if (Regex.IsMatch(sql, @"\b(?:FROM|JOIN)\s*\(", RegexOptions.IgnoreCase | RegexOptions.Singleline))
            throw new ArgumentException("SQL 不允许子查询作为表来源");
        if (Regex.IsMatch(sql, @"\bWITH\s+[a-zA-Z_][a-zA-Z0-9_]*\s+AS\b", RegexOptions.IgnoreCase | RegexOptions.Singleline))
            throw new ArgumentException("SQL 不允许 CTE 表来源");
        if (Regex.IsMatch(sql, @"(--|;|\bUNION\b|\bINSERT\b|\bUPDATE\b|\bDELETE\b|\bDROP\b|\bEXEC\b|\bINTO\b|\bCREATE\b|\bALTER\b|\bTRUNCATE\b)",
                RegexOptions.IgnoreCase | RegexOptions.Singleline))
            throw new ArgumentException("SQL 不允许注释/多语句/复合语句");

        // 使用正则提取 FROM 或 JOIN 后的表名（简单提取，防止 sqlmap 类型注入）
        var tableMatches = Regex.Matches(sql,
            @"\b(?:FROM|JOIN)\s+([a-zA-Z_][a-zA-Z0-9_]*)",
            RegexOptions.IgnoreCase | RegexOptions.Singleline);

        foreach (System.Text.RegularExpressions.Match match in tableMatches)
        {
            if (match.Success)
            {
                var tableName = match.Groups[1].Value;
                if (!KnownSafeTables.Contains(tableName))
                    throw new ArgumentException($"SQL 中引用了不安全的表名 '{tableName}'，仅允许预定义的安全表名");
            }
        }
    }

    private async Task<object> ExecuteApiAsync(Dictionary<string, object> config)
    {
        if (!config.TryGetValue("url", out var urlObj) || urlObj == null)
            return new Dictionary<string, object>();

        var url = urlObj.ToString() ?? "";
        // D-SSRF 修复：请求前校验目标 URL——仅允许公网 http(s)，
        // 拦截私网/回环/链路本地/云元数据（如 169.254.169.254）地址，防 SSRF 横向探测
        await ValidatePublicHttpUrlAsync(url);
        var response = await _httpClient.GetAsync(url);
        response.EnsureSuccessStatusCode();
        var content = await response.Content.ReadAsStringAsync();
        return JsonSerializer.Deserialize<object>(content) ?? new Dictionary<string, object>();
    }

    /// <summary>
    /// D-SSRF 修复：校验 URL 为公网 http(s) 目标。
    /// 拦截：非 http(s) 协议、私网（10/8、172.16/12、192.168/16）、回环（127/8、::1）、
    /// 链路本地（169.254/16 含云元数据 169.254.169.254、fe80::/10）、未指定（0.0.0.0、::）等。
    /// 域名经 DNS 解析后逐一校验，任一解析地址非公网即拒绝。
    /// </summary>
    private static async Task ValidatePublicHttpUrlAsync(string url)
    {
        if (string.IsNullOrWhiteSpace(url)
            || !Uri.TryCreate(url, UriKind.Absolute, out var uri)
            || (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps))
        {
            throw new ArgumentException("数据源 API 地址仅支持 http/https 协议");
        }

        // host 为 IP 时直接校验；为域名时解析后校验全部地址
        if (IPAddress.TryParse(uri.Host, out var hostIp))
        {
            if (!IsPublicAddress(hostIp))
                throw new ArgumentException($"数据源 API 地址不允许访问私网/回环地址: {uri.Host}");
            return;
        }

        var addresses = await System.Net.Dns.GetHostAddressesAsync(uri.Host);
        if (addresses.Length == 0)
            throw new ArgumentException($"数据源 API 域名无法解析: {uri.Host}");
        foreach (var addr in addresses)
        {
            if (!IsPublicAddress(addr))
                throw new ArgumentException($"数据源 API 域名解析到非公网地址: {uri.Host} ({addr})");
        }
    }

    /// <summary>判断是否为公网可访问地址（非私网/回环/链路本地/未指定）</summary>
    private static bool IsPublicAddress(IPAddress address)
    {
        if (address.IsIPv6LinkLocal || address.IsIPv6Multicast)
            return false;
        if (address.Equals(IPAddress.IPv6None) || address.Equals(IPAddress.IPv6Loopback))
            return false;

        if (address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetwork)
        {
            var ip = address.GetAddressBytes();
            var octet = ip[0];
            // 10/8, 127/8(回环), 169.254/16(链路本地含云元数据), 172.16/12, 192.168/16, 0.0.0.0/8
            if (octet == 10 || octet == 127 || octet == 0) return false;
            if (octet == 169 && ip[1] == 254) return false;
            if (octet == 172 && ip[1] is >= 16 and <= 31) return false;
            if (octet == 192 && ip[1] == 168) return false;
            // 100.64/10（CGNAT 共享地址空间，亦不可达）
            if (octet == 100 && ip[1] is >= 64 and <= 127) return false;
            return true;
        }

        if (address.AddressFamily == System.Net.Sockets.AddressFamily.InterNetworkV6)
        {
            // fc00::/7（唯一本地）、fe80::/10（链路本地，上面已拦）
            var bytes = address.GetAddressBytes();
            if (bytes[0] == 0xfc || bytes[0] == 0xfd) return false;
            // P1-SSRF 修复：真实 IPv4-mapped IPv6 为 ::ffff:a.b.c.d（80 位 0 + 0xffff 位于 bytes[10]/[11] + IPv4 在 [12..15]）。
            // 原检测 bytes[5]==0xff 只匹配退化空间 ::ffff:0:0 的错位写法，真实 mapped 地址落入下方 return true → SSRF 可绕过
            // （如 http://[::ffff:10.0.0.1]/、[::ffff:127.0.0.1]/、[::ffff:169.254.169.254]/ 云元数据）。
            if (bytes[0..9].All(b => b == 0) && bytes[10] == 0xff && bytes[11] == 0xff)
            {
                var mapped = new IPAddress(new[] { bytes[12], bytes[13], bytes[14], bytes[15] });
                return IsPublicAddress(mapped);
            }
            // 保守：其它 IPv6（含未覆盖范围）一律视为非公网拒绝——SSRF 防护优先（不确定不放行）
            return false;
        }

        return false;
    }

    private async Task<object> ExecuteCountAsync(Dictionary<string, object> config)
    {
        string table = "";
        string condition = "TRUE";

        if (config.TryGetValue("table", out var tableObj) && tableObj != null)
        {
            table = tableObj is JsonElement je ? je.GetString() ?? "" : tableObj.ToString() ?? "";
        }

        if (config.TryGetValue("condition", out var conditionObj) && conditionObj != null)
        {
            condition = conditionObj is JsonElement je ? je.GetString() ?? "TRUE" : conditionObj.ToString() ?? "TRUE";
        }

        if (string.IsNullOrEmpty(table)) return 0;
        ValidateTableName(table);
        // D-SQLI 修复：condition 仅允许简单字段比较表达式（白名单校验，防注入/子查询/多语句）
        ValidateCountCondition(condition);

        using var conn = _connectionFactory.CreateConnection();
        var sql = $"SELECT COUNT(1) FROM {table} WHERE {condition}";
        return await conn.ExecuteScalarAsync<int>(sql);
    }

    /// <summary>
    /// D-SQLI 修复：COUNT 条件白名单校验。
    /// 允许：字段名（字母数字下划线点）、比较/逻辑运算符、括号、数字、单引号字符串、LIKE(引号内 %)、
    /// TRUE/FALSE/NULL；拒绝注释(--, /*)、分号、子查询关键字(SELECT 等)、DDL/DML、多语句。
    /// </summary>
    private static void ValidateCountCondition(string condition)
    {
        if (string.IsNullOrWhiteSpace(condition)) return;

        // 拒绝注释/分号/复合语句/子查询/DDL-DML 关键字
        if (Regex.IsMatch(condition,
                @"(--|/\*|;|\bUNION\b|\bSELECT\b|\bINSERT\b|\bUPDATE\b|\bDELETE\b|\bDROP\b|\bEXEC\b|\bINTO\b|\bCREATE\b|\bALTER\b|\bTRUNCATE\b|\bGRANT\b|\bREVOKE\b)",
                RegexOptions.IgnoreCase | RegexOptions.Singleline))
        {
            throw new ArgumentException("count 条件仅允许简单字段比较表达式，不允许注释/子查询/复合语句");
        }

        // 拒绝白名单之外的字符（除字母数字与允许符号外的任何字符均非法）
        if (!Regex.IsMatch(condition, @"^[A-Za-z0-9_=<>!&|'() .%]+$"))
        {
            throw new ArgumentException("count 条件包含非法字符");
        }
    }

    // ⚠️ condition 来自 JSON 配置，作为裸 SQL 片段拼接 —
    // 若配置来源不可信，可能引入 SQL 注入风险。
    // 当前仅在仪表盘组件内使用，由管理员配置。
    private async Task<object> ExecuteRecentLogsAsync(Dictionary<string, object> config)
    {
        var limit = 10;
        if (config.ContainsKey("limit"))
        {
            limit = config["limit"] is JsonElement je ? je.GetInt32() : Convert.ToInt32(config["limit"]);
        }

        using var conn = _connectionFactory.CreateConnection();
        var sql = @"SELECT id, username, module, operation_type as operationType, description, 
                    created_at as createdAt FROM sys_operation_logs 
                    ORDER BY created_at DESC LIMIT @Limit";
        var rows = await conn.QueryAsync(sql, new { Limit = limit });
        return rows.Select(r => new Dictionary<string, object>
        {
            { "id", r.id },
            { "username", r.username },
            { "module", r.module },
            { "operationType", r.operationtype },
            { "description", r.description },
            { "createdAt", r.createdat?.ToString() ?? "" }
        }).ToList();
    }

    private async Task<object> ExecuteUnreadMessagesAsync()
    {
        using var conn = _connectionFactory.CreateConnection();
        return await conn.ExecuteScalarAsync<int>(
            "SELECT COUNT(1) FROM sys_messages WHERE is_read = FALSE AND is_deleted = FALSE");
    }
}
