using System.Reflection;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.DTOs.Erp.Report;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using EAMS2026.Infrastructure.Services;
using EAMS2026.Infrastructure.Services.Erp;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 报表服务过滤条件构建测试（安全关键：字段名白名单 + 参数化查询，防 SQL 注入）
/// </summary>
[TestClass]
public class ReportServiceTests
{
    private static ReportService CreateService()
    {
        var repo = new Mock<IReportRepository>();
        var connFactory = new DbConnectionFactory("Host=localhost;Database=test;Username=test;Password=test");
        var hwattFactory = new HwattConnectionFactory("Server=x;Database=y;User ID=u;Password=p");
        var excel = new ExcelService();
        var dpContext = new Mock<IDataPermissionContext>();
        var spProvider = new Mock<ISalespersonInfoProvider>();
        var logger = new Mock<ILogger<ReportService>>();
        return new ReportService(repo.Object, connFactory, hwattFactory, excel, dpContext.Object, spProvider.Object, logger.Object);
    }

    private static (string Sql, Dictionary<string, object?> ExtraParams) BuildFilterConditions(
        string sql, List<ReportFilterDto>? filters, Dictionary<string, object?> currentParams)
    {
        var svc = CreateService();
        var m = typeof(ReportService).GetMethod("BuildFilterConditions",
            BindingFlags.NonPublic | BindingFlags.Instance)
            ?? throw new InvalidOperationException("BuildFilterConditions 未找到");
        return ((string, Dictionary<string, object?>))m.Invoke(svc, new object[] { sql, filters!, currentParams! })!;
    }

    private static ReportFilterDto F(string field, string op = "eq") =>
        new() { FieldName = field, Operator = op };

    [TestMethod]
    public void BuildFilterConditions_eq_生成参数化条件()
    {
        var (sql, extra) = BuildFilterConditions(
            "SELECT * FROM orders WHERE 1=1",
            new List<ReportFilterDto> { F("cCusCode") },
            new Dictionary<string, object?> { ["cCusCode"] = "ABC" });

        sql.Should().Contain("cCusCode = @_bf0");
        sql.Should().Contain("AND");
        extra.Should().ContainKey("_bf0").WhoseValue.Should().Be("ABC");
    }

    [TestMethod]
    public void BuildFilterConditions_危险字段名_被拒绝()
    {
        // 字段名注入：不进入 SQL，不生成参数
        var (sql, extra) = BuildFilterConditions(
            "SELECT * FROM orders WHERE 1=1",
            new List<ReportFilterDto> { F("id; DROP TABLE orders --") },
            new Dictionary<string, object?> { ["id; DROP TABLE orders --"] = "x" });

        sql.Should().NotContain("DROP");
        extra.Should().BeEmpty();
    }

    [TestMethod]
    public void BuildFilterConditions_between_生成两个参数()
    {
        // 后端通过 System.Text.Json 反序列化，参数值为 JsonElement 数组
        var je = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>("[\"2026-01-01\",\"2026-01-31\"]");
        var (sql, extra) = BuildFilterConditions(
            "SELECT * FROM orders WHERE 1=1",
            new List<ReportFilterDto> { F("dDate", "between") },
            new Dictionary<string, object?> { ["dDate"] = je });

        sql.Should().Contain("dDate BETWEEN @_bf0 AND @_bf1");
        extra.Should().ContainKey("_bf0");
        extra.Should().ContainKey("_bf1");
    }

    [TestMethod]
    public void BuildFilterConditions_in_生成占位符与参数()
    {
        var je = System.Text.Json.JsonSerializer.Deserialize<System.Text.Json.JsonElement>("[\"A\",\"B\",\"C\"]");
        var (sql, extra) = BuildFilterConditions(
            "SELECT * FROM orders WHERE 1=1",
            new List<ReportFilterDto> { F("cState", "in") },
            new Dictionary<string, object?> { ["cState"] = je });

        sql.Should().Contain("cState IN (@_bf0, @_bf1, @_bf2)");
        extra.Should().HaveCount(3);
    }

    [TestMethod]
    public void BuildFilterConditions_空值空串_跳过()
    {
        var (sql, extra) = BuildFilterConditions(
            "SELECT * FROM orders WHERE 1=1",
            new List<ReportFilterDto> { F("cCusCode"), F("cState") },
            new Dictionary<string, object?> { ["cCusCode"] = "", ["cState"] = null! });

        sql.Should().Be("SELECT * FROM orders WHERE 1=1"); // 无任何条件生成
        extra.Should().BeEmpty();
    }

    [TestMethod]
    public void BuildFilterConditions_无过滤器_原样返回()
    {
        var sql = "SELECT * FROM orders WHERE 1=1";
        var (modified, extra) = BuildFilterConditions(sql, null, new Dictionary<string, object?>());
        modified.Should().Be(sql);
        extra.Should().BeEmpty();
    }
}
