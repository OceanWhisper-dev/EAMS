using EAMS2026.Infrastructure.Services.Erp;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// 报表 SQL 白名单校验测试（安全关键：禁止写库/耗时可利用 SQL）
/// </summary>
[TestClass]
public class ReportSqlEngineTests
{
    [TestMethod]
    public void ValidateSql_普通SELECT_通过()
    {
        var sql = "SELECT id, name FROM users WHERE id = @Id ORDER BY id";
        var act = () => ReportSqlEngine.ValidateSql(sql);
        act.Should().NotThrow();
    }

    [TestMethod]
    [DataRow("INSERT INTO users (name) VALUES ('x')")]
    [DataRow("UPDATE users SET name = 'x'")]
    [DataRow("DELETE FROM users")]
    [DataRow("DROP TABLE users")]
    public void ValidateSql_非SELECT_拒绝(string sql)
    {
        var act = () => ReportSqlEngine.ValidateSql(sql);
        act.Should().Throw<InvalidOperationException>().WithMessage("*仅允许 SELECT*");
    }

    [TestMethod]
    public void ValidateSql_行注释_拒绝()
    {
        // 行注释可折叠后续语句：SELECT 1; -- 注释 之后跟 DROP
        var sql = "SELECT 1; -- drop table users";
        var act = () => ReportSqlEngine.ValidateSql(sql);
        act.Should().Throw<InvalidOperationException>().WithMessage("*行注释*");
    }

    [TestMethod]
    public void ValidateSql_块注释_拒绝()
    {
        var act = () => ReportSqlEngine.ValidateSql("SELECT 1 /* DROP */");
        act.Should().Throw<InvalidOperationException>().WithMessage("*块注释*");
    }

    [TestMethod]
    [DataRow("SELECT * INTO temp FROM users")]
    [DataRow("SELECT * FROM users FOR UPDATE")]
    [DataRow("SELECT * FROM t WHERE 1=1 COPY")]
    [DataRow("SELECT pg_sleep(10)")]
    [DataRow("SELECT WAITFOR DELAY '00:00:10'")]
    [DataRow("SELECT * FROM OPENROWSET('x')")]
    [DataRow("SELECT * FROM t EXEC sp_who")]
    public void ValidateSql_危险关键字_拒绝(string sql)
    {
        // 注意：COPY/EXEC 作为语句开头会被"仅允许 SELECT"拦截（同样是安全行为），
        // 这里用 SELECT 前缀形式验证关键字本身被词边界匹配拒绝
        var act = () => ReportSqlEngine.ValidateSql(sql);
        act.Should().Throw<InvalidOperationException>().WithMessage("*禁止的关键字*");
    }

    [TestMethod]
    public void ValidateSql_多条语句_拒绝()
    {
        var act = () => ReportSqlEngine.ValidateSql("SELECT 1; SELECT 2");
        act.Should().Throw<InvalidOperationException>().WithMessage("*多条*");
    }

    [TestMethod]
    public void ValidateSql_列名含into子串_不误伤()
    {
        // 词边界匹配：列名 printer_introduction 不应被 INTO 误判
        var act = () => ReportSqlEngine.ValidateSql("SELECT printer_introduction FROM products");
        act.Should().NotThrow();
    }
}
