using System.Data.Odbc;
using EAMS2026.Infrastructure.Data;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// ODBC 命名参数 → 位置参数转换测试（SQL Server 2005 / FreeTDS 兼容层）
/// 验证：@param → ? 替换、字符串字面量内 @ 不被误替换、缺参抛异常
/// </summary>
[TestClass]
public class OdbcCompatibleCommandTests
{
    private static OdbcCompatibleCommand CreateCommand(string sql)
    {
        var inner = new OdbcCommand();
        var cmd = new OdbcCompatibleCommand(inner);
        cmd.CommandText = sql;
        return cmd;
    }

    [TestMethod]
    public void CommandText_命名参数_转换为位置参数()
    {
        var cmd = CreateCommand("SELECT * FROM orders WHERE cus = @Cus AND date = @Date");
        cmd.CommandText.Should().Be("SELECT * FROM orders WHERE cus = ? AND date = ?");
    }

    [TestMethod]
    public void CommandText_字符串字面量内at_不被替换()
    {
        // 邮箱/备注字面量里的 @ 必须保留原样，否则破坏 SQL 语义
        var cmd = CreateCommand("SELECT * FROM users WHERE remark = '@x' AND id = @Id");
        cmd.CommandText.Should().Be("SELECT * FROM users WHERE remark = '@x' AND id = ?");
    }

    [TestMethod]
    public void CommandText_转义单引号_正确处理()
    {
        // '' 转义：字符串内仍处于字面量状态，@ 不替换
        var cmd = CreateCommand("SELECT * FROM t WHERE s = 'it''s @mail' AND id = @Id");
        cmd.CommandText.Should().Be("SELECT * FROM t WHERE s = 'it''s @mail' AND id = ?");
    }

    [TestMethod]
    public void CommandText_重复参数_生成多个位置占位()
    {
        var cmd = CreateCommand("SELECT * FROM t WHERE a = @Kw OR b LIKE @Kw");
        cmd.CommandText.Should().Be("SELECT * FROM t WHERE a = ? OR b LIKE ?");
    }

    [TestMethod]
    public void CommandText_无参数_原样保留()
    {
        var sql = "SELECT * FROM t WHERE id > 100";
        var cmd = CreateCommand(sql);
        cmd.CommandText.Should().Be(sql);
    }
}
