using System.Reflection;
using EAMS2026.Infrastructure.Data;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// ERP 连接工厂测试：SqlClient→ODBC 连接串转换、SQL Server 2005 兼容参数、年份数据库名
/// （internal static 方法通过反射调用）
/// </summary>
[TestClass]
public class ErpConnectionFactoryTests
{
    private static object InvokeStatic(string method, params object[] args)
    {
        var m = typeof(ErpConnectionFactory).GetMethod(method,
            BindingFlags.NonPublic | BindingFlags.Static)
            ?? throw new InvalidOperationException($"静态方法 {method} 未找到");
        return m.Invoke(null, args)!;
    }

    [TestMethod]
    public void ConvertToOdbcConnectionString_SqlClient格式_转为ODBC格式()
    {
        var result = (string)InvokeStatic("ConvertToOdbcConnectionString",
            "Server=192.168.1.10;Database=AppData;User ID=sa;Password=secret;TrustServerCertificate=True",
            "FreeTDS");

        result.Should().Contain("Driver=FreeTDS;");
        result.Should().Contain("Server=192.168.1.10;");
        result.Should().Contain("Port=1433;");
        result.Should().Contain("Database=AppData;");
        result.Should().Contain("Uid=sa;");
        result.Should().Contain("Pwd=secret;");
        // SQL Server 2005 兼容参数
        result.Should().Contain("TDS_Version=7.0;");
        result.Should().Contain("ClientCharset=UTF-8;");
    }

    [TestMethod]
    public void ConvertToOdbcConnectionString_Server带端口_拆分解析()
    {
        var result = (string)InvokeStatic("ConvertToOdbcConnectionString",
            "Server=192.168.1.10,14330;Database=AppData;User ID=sa;Password=p",
            "FreeTDS");

        result.Should().Contain("Server=192.168.1.10;");
        result.Should().Contain("Port=14330;");
    }

    [TestMethod]
    public void ConvertToOdbcConnectionString_显式Port_优先使用()
    {
        var result = (string)InvokeStatic("ConvertToOdbcConnectionString",
            "Server=db;Port=14333;Database=AppData;User ID=sa;Password=p",
            "FreeTDS");

        result.Should().Contain("Port=14333;");
    }

    [TestMethod]
    public void AppendSqlServerCompat_无Encrypt_追加2005兼容参数()
    {
        var result = (string)InvokeStatic("AppendSqlServerCompat",
            "Driver=FreeTDS;Server=db;Port=1433;");

        result.Should().Contain("Encrypt=False;TrustServerCertificate=True;");
    }

    [TestMethod]
    public void AppendSqlServerCompat_已有Encrypt_不重复追加()
    {
        var result = (string)InvokeStatic("AppendSqlServerCompat",
            "Driver=FreeTDS;Server=db;Port=1433;Encrypt=True;");

        result.Should().NotContain("Encrypt=False");
        result.Should().Contain("Encrypt=True;");
    }

    [TestMethod]
    public void GetDatabaseName_按账套年份拼接()
    {
        var factory = new ErpConnectionFactory(
            new DbConnectionFactory("Host=localhost;Database=test;Username=u;Password=p"),
            accountSet: "008", dataSourceName: "erp");
        factory.GetDatabaseName(2026).Should().Be("UFDATA_008_2026");
    }
}
