using System.Data;
using System.Data.Common;
using System.Data.Odbc;
using System.Text;
using System.Text.RegularExpressions;
using Dapper;
using EAMS.Notifier.Configuration;
using Microsoft.Extensions.Options;
using Npgsql;

// CS0618: System.Data.SqlClient 已过时，但 Windows 上兼容 SQL Server 2005 仍需使用
#pragma warning disable CS0618

namespace EAMS.Notifier.Features.BillAlert;

/// <summary>
/// U8 连接访问层：与 EAMS2026.Infrastructure 的 ErpConnectionFactory 机制一致
/// （不引用 Infrastructure 程序集，保持通知模块独立部署，连接串转换逻辑复制移植）：
/// - 连接串从 PG erp_settings_datasource 表<b>实时读取</b>（ERP 模块共享数据源，
///   默认名 erp_u871_currentYear）——跨年后在 EAMS"系统设置>数据源配置"把
///   Database= 改为新年度库即自动跟随，无需改中间件配置或重新部署；
/// - 连接串的 Database= 即当前年度库（UFDATA_{账套}_{年}），SQL 无需跨库前缀；
/// - 辅助库（消费游标，ufdata_008）复用 ERP 连接串的服务器/凭据，仅替换库名；
/// - 平台分支：Windows=System.Data.SqlClient（直接支持 SQL Server 2005）；
///   Linux=System.Data.Odbc + FreeTDS（绕过 OpenSSL 3.0 的 TLS 1.0 兼容问题，生产 lxc131）。
/// </summary>
public partial class ErpU8Access
{
    private readonly NotifierOptions _notifier;
    private readonly DispatchPollOptions _options;
    private readonly ILogger<ErpU8Access> _logger;
    private readonly bool _useOdbc;

    public ErpU8Access(IOptions<NotifierOptions> notifier, IOptions<DispatchPollOptions> options, ILogger<ErpU8Access> logger)
    {
        _notifier = notifier.Value;
        _options = options.Value;
        _logger = logger;
        _useOdbc = OperatingSystem.IsLinux();
    }

    /// <summary>
    /// 从 erp_settings_datasource 实时加载 ERP 连接串（按 name 查询，不缓存），
    /// 与 ERP 模块 ErpConnectionFactory.GetConnectionString 行为一致。
    /// </summary>
    public async Task<string> GetErpConnectionStringAsync()
    {
        await using var conn = new NpgsqlConnection(_notifier.PgConnectionString);
        var connectionString = await conn.ExecuteScalarAsync<string>("""
            SELECT connection_string FROM erp_settings_datasource
            WHERE name = @Name AND is_deleted = FALSE AND is_enabled = TRUE
            """, new { Name = _options.DataSourceName });

        if (string.IsNullOrEmpty(connectionString))
            throw new InvalidOperationException(
                $"ERP 数据源未在 erp_settings_datasource 表中配置（name='{_options.DataSourceName}'）。请先在 系统设置 > 数据源配置 中添加。");

        return connectionString;
    }

    /// <summary>年度库连接（连接串 Database= 即当前年度库，由数据源配置统一维护）</summary>
    public async Task<DbConnection> CreateYearConnectionAsync()
        => CreateConnection(await GetErpConnectionStringAsync());

    /// <summary>辅助库连接（消费游标等）：复用 ERP 连接串的服务器/凭据，仅换库名为 AuxiliaryDatabase</summary>
    public async Task<DbConnection> CreateAuxiliaryConnectionAsync()
        => CreateConnection(SetDatabase(await GetErpConnectionStringAsync(), _options.AuxiliaryDatabase));

    private static DbConnection CreateConnection(string connStr)
    {
        connStr = AppendSqlServerCompat(connStr);
        return OperatingSystem.IsLinux()
            ? new OdbcCompatibleConnection(new OdbcConnection(ConvertToOdbcConnectionString(connStr)))
            : new global::System.Data.SqlClient.SqlConnection(connStr);
    }

    // ==================== 连接串转换（来源：ErpConnectionFactory 同名静态方法） ====================

    /// <summary>
    /// 创建 ODBC 连接字符串，并将 SqlClient 格式的连接字符串转为 ODBC 格式
    /// </summary>
    internal static string ConvertToOdbcConnectionString(string sqlClientConnStr, string driverName = "FreeTDS")
    {
        // 解析 SqlClient 格式
        var server = ExtractValue(sqlClientConnStr, "Server", "Data Source", "Address", "Addr", "Network Address");
        var database = ExtractValue(sqlClientConnStr, "Database", "Initial Catalog");
        var user = ExtractValue(sqlClientConnStr, "User Id", "User ID", "Uid", "User");
        var password = ExtractValue(sqlClientConnStr, "Password", "Pwd");

        // 如果连接字符串中包含 Port=，直接使用
        var port = ExtractValue(sqlClientConnStr, "Port");
        if (string.IsNullOrEmpty(port) && !string.IsNullOrEmpty(server))
        {
            // 从 Server 中提取端口 (host,port)
            var portMatch = ServerPortRegex().Match(server);
            if (portMatch.Success)
            {
                server = portMatch.Groups[1].Value;
                port = portMatch.Groups[2].Value;
            }
        }
        if (string.IsNullOrEmpty(port)) port = "1433";

        if (string.IsNullOrEmpty(server))
            throw new ArgumentException("无法从连接字符串中解析 Server 地址");

        var sb = new StringBuilder();
        sb.Append($"Driver={driverName};");
        sb.Append($"Server={server};");
        sb.Append($"Port={port};");
        sb.Append($"Database={database ?? "master"};");
        if (!string.IsNullOrEmpty(user)) sb.Append($"Uid={user};");
        if (!string.IsNullOrEmpty(password)) sb.Append($"Pwd={password};");
        sb.Append("TDS_Version=7.0;");
        sb.Append("ClientCharset=UTF-8;");

        return sb.ToString();
    }

    /// <summary>替换连接字符串中的 Database= 值</summary>
    internal static string SetDatabase(string connStr, string database)
    {
        if (OperatingSystem.IsLinux())
            return DatabaseRegex().Replace(ConvertToOdbcConnectionString(connStr), $"Database={database};");

        var builder = new global::System.Data.SqlClient.SqlConnectionStringBuilder(connStr)
        {
            InitialCatalog = database
        };
        return builder.ConnectionString;
    }

    /// <summary>从连接字符串中提取指定键的值（不区分大小写）</summary>
    private static string? ExtractValue(string connStr, params string[] keys)
    {
        var keySet = new HashSet<string>(keys, StringComparer.OrdinalIgnoreCase);
        foreach (var part in connStr.Split(';'))
        {
            var trimmed = part.Trim();
            var eqIndex = trimmed.IndexOf('=');
            if (eqIndex < 0) continue;
            var k = trimmed[..eqIndex].Trim();
            var v = trimmed[(eqIndex + 1)..].Trim();
            if (keySet.Contains(k) && !string.IsNullOrEmpty(v))
                return v;
        }
        return null;
    }

    /// <summary>
    /// 追加 SQL Server 2005 兼容参数：禁用加密协商
    /// </summary>
    internal static string AppendSqlServerCompat(string connectionString)
    {
        if (connectionString.IndexOf("Encrypt", StringComparison.OrdinalIgnoreCase) >= 0)
            return connectionString;
        var separator = connectionString.TrimEnd().EndsWith(";") ? "" : ";";
        return connectionString + separator + "Encrypt=False;TrustServerCertificate=True;";
    }

    [GeneratedRegex(@"^(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}|[a-zA-Z][\w.-]*),(\d+)$")]
    private static partial Regex ServerPortRegex();

    [GeneratedRegex(@"Database=[^;]+")]
    private static partial Regex DatabaseRegex();
}
