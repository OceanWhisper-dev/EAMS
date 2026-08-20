using System.Text.RegularExpressions;

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>
/// 报表 SQL 引擎：提供 SQL 安全验证功能
/// </summary>
public static class ReportSqlEngine
{
    /// <summary>
    /// 验证 SQL 是否为安全的 SELECT 查询语句
    /// </summary>
    /// <param name="sql">待验证的 SQL 语句</param>
    /// <exception cref="InvalidOperationException">SQL 不是 SELECT 查询或存在注入风险时抛出</exception>
    public static void ValidateSql(string sql)
    {
        var trimmed = sql.TrimStart();
        if (!trimmed.StartsWith("SELECT ", StringComparison.OrdinalIgnoreCase)
            && !trimmed.StartsWith("SELECT\n", StringComparison.OrdinalIgnoreCase)
            && !trimmed.StartsWith("SELECT\r", StringComparison.OrdinalIgnoreCase))
        {
            throw new InvalidOperationException("仅允许 SELECT 查询语句");
        }

        // 禁止块注释（可被用于隐藏恶意 SQL）
        if (trimmed.Contains("/*"))
            throw new InvalidOperationException("SQL 中不允许包含块注释 (/* */)");

        // 禁止行注释（可被用于折叠后续语句，如 SELECT ... ; -- 之后跟 DROP）
        if (trimmed.Contains("--"))
            throw new InvalidOperationException("SQL 中不允许包含行注释 (--)");

        // 禁止多条语句（分号后跟任何非注释内容）
        var semiIndex = trimmed.IndexOf(';');
        if (semiIndex >= 0)
        {
            var afterSemi = trimmed[(semiIndex + 1)..].TrimStart();
            if (afterSemi.Length > 0 && !afterSemi.StartsWith("--", StringComparison.Ordinal))
                throw new InvalidOperationException("不允许执行多条 SQL 语句");
        }

        // 禁止写库/耗时可利用关键字（\b 词边界匹配，避免误伤列名/表名中的子串）
        foreach (var (name, pattern) in BlockedKeywords)
        {
            if (pattern.IsMatch(trimmed))
                throw new InvalidOperationException($"SQL 中包含被禁止的关键字: {name}");
        }
    }

    /// <summary>
    /// 被禁止的关键字（SELECT 查询中不应出现）：
    /// - INTO: SELECT ... INTO 可写表
    /// - FOR UPDATE: 行锁
    /// - COPY: PostgreSQL 批量导入导出
    /// - PG_SLEEP / WAITFOR: 时间型攻击
    /// - EXEC / EXECUTE: 动态执行
    /// - OPENROWSET / OPENDATASOURCE: SQL Server 跨库/文件读取
    /// - xp_cmdshell: SQL Server 命令执行
    /// </summary>
    private static readonly (string Name, Regex Pattern)[] BlockedKeywords = CreateBlockedKeywords();

    private static (string Name, Regex Pattern)[] CreateBlockedKeywords()
    {
        string[] patterns =
        [
            "INTO",
            @"FOR\s+UPDATE",
            "COPY",
            "PG_SLEEP",
            "WAITFOR",
            @"EXEC(?:UTE)?",
            "OPENROWSET",
            "OPENDATASOURCE",
            "xp_cmdshell",
            // CR 加强（防回归：勿移除）——以下追加覆盖跨库/扩展/CLR 面：
            "OPENQUERY",            // SQL Server 直通远程查询
            "OPENJSON",             // JSON 解析（可配合文件读取面）
            "OPENDATASOURCE",
            @"fn_[a-z_]+",          // SQL Server 系统函数（含 fn_get_sql 读其它会话缓冲）
            @"xp_[a-z_]+",          // 扩展存储过程（xp_dirtree/xp_regread 等）
            @"sp_OACreate",         // COM 自动化（高危）
            @"sp_configure",        // 服务器配置
            @"::",                  // CLR 方法调用 / ODBC 转义
            // 跨库四段式引用 [server].[db].[schema].[table]
            @"\[[^\]\[]+\]\.\[[^\]\[]+\]\.\[[^\]\[]+\]"
        ];
        return patterns.Select(p => (p, new Regex($@"\b{p}\b", RegexOptions.IgnoreCase))).ToArray();
    }
}
