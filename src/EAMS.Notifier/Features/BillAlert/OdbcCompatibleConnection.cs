using System.Data;
using System.Data.Common;
using System.Data.Odbc;
using System.Text;

// 来源：EAMS2026.Infrastructure/Data/OdbcCompatibleConnection.cs（ERP 生产 Linux 路径已验证）。
// 通知中间件保持独立部署设计，不引用 Infrastructure 程序集，此处复制移植（含 ODBC 位置参数转换逻辑）。

namespace EAMS.Notifier.Features.BillAlert;

/// <summary>
/// ODBC 连接包装器（继承 DbConnection 以支持 Dapper 异步查询）：
/// - 自动将 SQL 中的 @param 命名参数转换为 ? 位置参数（ODBC/FreeTDS 要求）
/// - 仅在 Linux 上连接 SQL Server 2005 时使用
///
/// 为什么要继承 DbConnection 而非仅实现 IDbConnection：
/// Dapper 的异步方法（QueryAsync、ExecuteAsync 等）要求连接是 DbConnection
/// 或 CreateCommand() 返回 DbCommand，否则会抛出 InvalidOperationException。
/// </summary>
public sealed partial class OdbcCompatibleConnection : DbConnection
{
    private readonly OdbcConnection _inner;

    public OdbcCompatibleConnection(OdbcConnection inner)
    {
        _inner = inner;
    }

    // ── DbConnection 抽象成员 ──

    protected override DbTransaction BeginDbTransaction(IsolationLevel isolationLevel)
        => _inner.BeginTransaction(isolationLevel);

    public override void Close() => _inner.Close();

    public override void ChangeDatabase(string databaseName) => _inner.ChangeDatabase(databaseName);

    public override string? ConnectionString
    {
#pragma warning disable CS8764, CS8765 // 内层 OdbcConnection 的 ConnectionString 不是可为 null 的，但包装层暴露的 nullable 合同符合 DbConnection 基类要求
        get => _inner.ConnectionString;
        set => _inner.ConnectionString = value!;
#pragma warning restore CS8764, CS8765
    }

    public override string Database => _inner.Database;
    public override string DataSource => _inner.DataSource;
    public override string ServerVersion => _inner.ServerVersion;
    public override ConnectionState State => _inner.State;

    public override void Open() => _inner.Open();

    /// <summary>
    /// 创建 ODBC 兼容命令。
    /// 注意：内层 OdbcCommand 的 Connection 已由 OdbcConnection.CreateCommand()
    /// 自动设为 inner OdbcConnection，此处无需额外设置。
    /// </summary>
    protected override DbCommand CreateDbCommand()
    {
        return new OdbcCompatibleCommand(_inner.CreateCommand());
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) _inner.Dispose();
        base.Dispose(disposing);
    }
}

/// <summary>
/// ODBC 命令包装器（继承 DbCommand）：
/// 自动将 SQL 中的 @paramName 替换为 ?，适配 ODBC 位置参数。
///
/// Dapper 异步路径要求命令是 DbCommand，因此必须继承 DbCommand。
/// 内层 OdbcCommand 的 Connection 由 OdbcConnection.CreateCommand() 自动维护，
/// 外层 DbConnection 属性仅用于跟踪包装连接供 Dapper 管理连接状态。
/// </summary>
public sealed partial class OdbcCompatibleCommand : DbCommand
{
    private readonly OdbcCommand _inner;
    private DbConnection? _connection;
    private List<string>? _positionalNames;

    public OdbcCompatibleCommand(OdbcCommand inner)
    {
        _inner = inner;
    }

    // ── DbCommand 核心属性 ──

    public override string? CommandText
    {
#pragma warning disable CS8764 // 内层 OdbcCommand 的 CommandText 不是可为 null 的，但包装层暴露的 nullable 合同符合 DbCommand 基类要求
        get => _inner.CommandText;
#pragma warning restore CS8764
        set
        {
            // 转换时记录每个 ? 对应的原始参数名，供执行前按名复制重复参数
            var (sql, names) = ConvertNamedToPositionalWithNames(value ?? string.Empty);
            _positionalNames = names;
            _inner.CommandText = sql;
        }
    }

    public override int CommandTimeout
    {
        get => _inner.CommandTimeout;
        set => _inner.CommandTimeout = value;
    }

    public override CommandType CommandType
    {
        get => _inner.CommandType;
        set => _inner.CommandType = value;
    }

    public override UpdateRowSource UpdatedRowSource
    {
        get => _inner.UpdatedRowSource;
        set => _inner.UpdatedRowSource = value;
    }

    public override bool DesignTimeVisible
    {
        get => false;
        set { }
    }

    /// <summary>
    /// DbConnection：Dapper 通过此属性管理连接状态（Open/Close）。
    /// 不会设置到内层 OdbcCommand.Connection（内层已由 CreateCommand() 自动维护）。
    /// </summary>
    protected override DbConnection? DbConnection
    {
        get => _connection;
        set => _connection = value;
    }

    protected override DbParameterCollection DbParameterCollection => _inner.Parameters;

    /// <summary>
    /// DbTransaction：Dapper 通过此属性管理事务。
    /// 内层 OdbcCommand 的 Transaction 由实际 OdbcTransaction 管理。
    /// </summary>
    protected override DbTransaction? DbTransaction
    {
        get => _inner.Transaction;
        set => _inner.Transaction = value as OdbcTransaction;
    }

    // ── DbCommand 核心方法 ──

    public override void Cancel() => _inner.Cancel();

    public override int ExecuteNonQuery()
    {
        FixParameterTypes();
        return _inner.ExecuteNonQuery();
    }

    public override object? ExecuteScalar()
    {
        FixParameterTypes();
        return _inner.ExecuteScalar();
    }

    public override void Prepare() => _inner.Prepare();

    protected override DbParameter CreateDbParameter() => _inner.CreateParameter();

    protected override DbDataReader ExecuteDbDataReader(CommandBehavior behavior)
    {
        FixParameterTypes();
        return _inner.ExecuteReader(behavior);
    }

    protected override async Task<DbDataReader> ExecuteDbDataReaderAsync(CommandBehavior behavior, CancellationToken cancellationToken)
    {
        FixParameterTypes();
        return await _inner.ExecuteReaderAsync(behavior, cancellationToken);
    }

    /// <summary>
    /// FreeTDS + SQL Server 2005 下，OdbcParameter 若未显式设置 OdbcType，
    /// ODBC 驱动会将 DateTime 值作为字符传传递，导致 SQL Server 报
    /// "Conversion failed when converting datetime from character string"。
    /// 在执行前扫描参数，对 DateTime 值强制设置 OdbcType = DateTime。
    /// 同时按 CommandText 中 ? 的顺序复制重复出现的命名参数
    /// （同一 @param 出现 N 次即复制 N 份同值参数，适配 ODBC 位置参数）。
    /// </summary>
    private void FixParameterTypes()
    {
        RebindPositionalParameters();
        foreach (OdbcParameter p in _inner.Parameters)
        {
            if (p.Value is DateTime && p.OdbcType != OdbcType.DateTime)
                p.OdbcType = OdbcType.DateTime;
        }
    }

    /// <summary>
    /// ODBC 位置参数要求参数数量与 SQL 中 ? 数量一致、且顺序与 ? 一一对应。
    /// 当同一命名参数在 SQL 中出现多次（如 LIKE @kw OR cInvName LIKE @kw）时，
    /// 转换后的 SQL 会包含多个 ?，但 Dapper 只传入一个参数值。
    /// 这里按名从 Dapper 传入的参数中取值，为每个 ? 复制一份同值参数，
    /// 重建参数集合，使数量与 ? 一一对应。
    /// 注意：即使数量一致也必须重建 —— Dapper 匿名对象按属性声明顺序添加参数，
    /// 与 SQL 中 @name 的出现顺序可能不同（如 "SET cdefine12 = @TaxNo WHERE dlid = @Dlid"
    /// 配 new { Dlid, TaxNo }），若不按名重排，ODBC 位置绑定会把 Dlid 值写入 cdefine12、
    /// 把税票号字符串与 int 列 dlid 比较，报 "overflowed an int column"。
    /// </summary>
    private void RebindPositionalParameters()
    {
        if (_positionalNames == null || _positionalNames.Count == 0)
            return;

        // 按参数名索引 Dapper 传入的参数（ParameterName 可能带 @ 前缀）
        var byName = new Dictionary<string, OdbcParameter>(StringComparer.OrdinalIgnoreCase);
        foreach (OdbcParameter p in _inner.Parameters)
        {
            var name = (p.ParameterName ?? "").TrimStart('@');
            if (name.Length > 0 && !byName.ContainsKey(name))
                byName[name] = p;
        }

        var rebuilt = new List<OdbcParameter>();
        foreach (var name in _positionalNames)
        {
            // 缺参时抛异常而非静默跳过：静默跳过会导致参数错位/少参，错误难以排查
            if (!byName.TryGetValue(name, out var src))
                throw new InvalidOperationException($"ODBC 参数转换失败：找不到命名参数 @{name} 对应的值，请检查 SQL 与传入参数是否一致");

            var copy = new OdbcParameter
            {
                ParameterName = "?",
                Value = src.Value,
                OdbcType = src.OdbcType,
                Size = src.Size,
                Precision = src.Precision,
                Scale = src.Scale
            };
            rebuilt.Add(copy);
        }

        _inner.Parameters.Clear();
        foreach (var p in rebuilt)
            _inner.Parameters.Add(p);
    }

    protected override void Dispose(bool disposing)
    {
        if (disposing) _inner.Dispose();
        base.Dispose(disposing);
    }

    // ── 命名参数 → 位置参数转换 ──

    /// <summary>
    /// 将 SQL 中的命名参数（@name）替换为 ODBC 位置参数（?），
    /// 同时记录每个 ? 对应的原始参数名（含重复出现），供执行前按名复制参数。
    /// 采用词法扫描：识别单引号字符串字面量（含 '' 转义），字面量内的 @ 不会被误替换
    /// （如 WHERE remark = '@x' 中的 @x 保持原样，避免破坏 SQL 语义）。
    /// </summary>
    private static (string Sql, List<string> Names) ConvertNamedToPositionalWithNames(string sql)
    {
        var names = new List<string>();
        var sb = new StringBuilder(sql.Length);
        var inString = false;

        for (var i = 0; i < sql.Length; i++)
        {
            var c = sql[i];

            if (inString)
            {
                sb.Append(c);
                // '' 是转义的单引号，仍处于字符串内
                if (c == '\'' && i + 1 < sql.Length && sql[i + 1] == '\'')
                {
                    sb.Append('\'');
                    i++;
                }
                else if (c == '\'')
                {
                    inString = false;
                }
                continue;
            }

            if (c == '\'')
            {
                inString = true;
                sb.Append(c);
                continue;
            }

            // 字符串外的 @name（\w+）→ ?
            if (c == '@' && i + 1 < sql.Length && (char.IsLetterOrDigit(sql[i + 1]) || sql[i + 1] == '_'))
            {
                var start = i + 1;
                var end = start;
                while (end < sql.Length && (char.IsLetterOrDigit(sql[end]) || sql[end] == '_'))
                    end++;
                names.Add(sql[start..end]);
                sb.Append('?');
                i = end - 1;
                continue;
            }

            sb.Append(c);
        }

        return (sb.ToString(), names);
    }
}
