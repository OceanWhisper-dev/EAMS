using System.Net;
using System.Net.Http;
using EAMS2026.Application.Common.Interfaces.Attendance;
using EAMS2026.Infrastructure.Data;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;
using Moq.Protected;

namespace EAMS2026.Tests;

/// <summary>
/// 钉钉服务测试：token 缓存（避免重复请求）、并发锁（仅刷新一次）
/// </summary>
[TestClass]
public class DingTalkServiceTests
{
    private static (DingTalkService Service, Mock<HttpMessageHandler> Handler) CreateService()
    {
        var handler = new Mock<HttpMessageHandler>(MockBehavior.Strict);
        handler.Protected()
            .Setup<Task<HttpResponseMessage>>("SendAsync",
                ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>())
            .ReturnsAsync(() => new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StringContent("""{"errcode":0,"access_token":"tok-123","expires_in":7200}""")
            });

        var client = new HttpClient(handler.Object) { BaseAddress = new Uri("https://oapi.dingtalk.com") };
        var options = Options.Create(new DingTalkOptions
        {
            AppKey = "appkey",
            AppSecret = "appsecret",
            TokenExpireBufferSeconds = 7000
        });
        var logger = new Mock<ILogger<DingTalkService>>();
        var svc = new DingTalkService(client, options, logger.Object);
        return (svc, handler);
    }

    [TestMethod]
    public async Task GetAttendanceRecordsAsync_单天导入_能拉取当天记录()
    {
        // 回归测试：修复前 while (currentStart < endDate) 在 beginDate==endDate 时循环不执行，
        // 单天导入拉不到钉钉打卡记录，导致 bAtt/eAtt 全为 00:00:00
        var handler = new Mock<HttpMessageHandler>(MockBehavior.Strict);
        var timeMs = DateTimeOffset.Parse("2026-08-04T08:30:00+08:00").ToUnixTimeMilliseconds();
        // 字段名与 AttendanceRecordItem 的 [JsonPropertyName] 保持一致（驼峰）
        var attendanceJson = $"{{\"errcode\":0,\"has_more\":false,\"recordresult\":[{{\"userId\":\"u1\",\"workDate\":{timeMs},\"userCheckTime\":{timeMs},\"checkType\":\"OnDuty\",\"timeResult\":\"Normal\"}}]}}";

        handler.Protected()
            .Setup<Task<HttpResponseMessage>>("SendAsync",
                ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>())
            .ReturnsAsync((HttpRequestMessage req, CancellationToken _) =>
                req.RequestUri!.AbsolutePath.Contains("/attendance/list")
                    ? new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent(attendanceJson) }
                    : new HttpResponseMessage(HttpStatusCode.OK) { Content = new StringContent("""{"errcode":0,"access_token":"tok-single-day","expires_in":7200}""") });

        var client = new HttpClient(handler.Object) { BaseAddress = new Uri("https://oapi.dingtalk.com") };
        var options = Options.Create(new DingTalkOptions
        {
            AppKey = "k", AppSecret = "s",
            AttendancePageSize = 100, AttendanceBatchDays = 7,
            AttendanceGroupName = "考勤组"
        });
        var svc = new DingTalkService(client, options, new Mock<ILogger<DingTalkService>>().Object);

        // 单天：startDate == endDate（与前端单天导入一致）
        var records = await svc.GetAttendanceRecordsAsync(
            new DateTime(2026, 8, 4), new DateTime(2026, 8, 4), new List<string> { "u1" });

        records.Should().ContainSingle();
        records[0].UserId.Should().Be("u1");
        // ConvertDingTalkTime 按 UTC 基准换算（+08:00 转 UTC），只比较日期部分
        records[0].WorkDate.Date.Should().Be(new DateTime(2026, 8, 4));
    }

    [TestMethod]
    public async Task GetTokenAsync_首次调用_请求一次并返回token()
    {
        var (svc, handler) = CreateService();
        var token = await svc.GetTokenAsync();

        token.Should().Be("tok-123");
        handler.Protected().Verify("SendAsync", Times.Once(),
            ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>());
    }

    [TestMethod]
    public async Task GetTokenAsync_缓存命中_不重复请求()
    {
        var (svc, handler) = CreateService();
        _ = await svc.GetTokenAsync(); // 首次：请求并缓存
        _ = await svc.GetTokenAsync(); // 二次：命中缓存

        handler.Protected().Verify("SendAsync", Times.Once(),
            ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>());
    }

    [TestMethod]
    public async Task GetTokenAsync_并发调用_仅刷新一次()
    {
        var (svc, handler) = CreateService();
        // 并发首次调用：SemaphoreSlim 双检锁保证只发一次请求
        var tasks = Enumerable.Range(0, 5).Select(_ => svc.GetTokenAsync()).ToArray();
        var tokens = await Task.WhenAll(tasks);

        tokens.Should().AllBeEquivalentTo("tok-123");
        handler.Protected().Verify("SendAsync", Times.Once(),
            ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>());
    }

    [TestMethod]
    public async Task GetTokenAsync_返回错误码_抛异常()
    {
        var handler = new Mock<HttpMessageHandler>(MockBehavior.Strict);
        handler.Protected()
            .Setup<Task<HttpResponseMessage>>("SendAsync",
                ItExpr.IsAny<HttpRequestMessage>(), ItExpr.IsAny<CancellationToken>())
            .ReturnsAsync(() => new HttpResponseMessage(HttpStatusCode.OK)
            {
                Content = new StringContent("""{"errcode":40013,"errmsg":"invalid appkey"}""")
            });

        var client = new HttpClient(handler.Object) { BaseAddress = new Uri("https://oapi.dingtalk.com") };
        var options = Options.Create(new DingTalkOptions { AppKey = "k", AppSecret = "s" });
        var svc = new DingTalkService(client, options, new Mock<ILogger<DingTalkService>>().Object);

        var act = () => svc.GetTokenAsync();
        await act.Should().ThrowAsync<InvalidOperationException>();
    }

    [TestMethod]
    public async Task GetTokenAsync_请求地址包含appkey与appsecret()
    {
        var (svc, handler) = CreateService();
        await svc.GetTokenAsync();

        // 官方 gettoken 协议要求 GET + query 携带 appkey/appsecret
        handler.Protected().Verify("SendAsync", Times.Once(),
            ItExpr.Is<HttpRequestMessage>(req =>
                req.RequestUri!.PathAndQuery.Contains("appkey=appkey") &&
                req.RequestUri.PathAndQuery.Contains("appsecret=appsecret")),
            ItExpr.IsAny<CancellationToken>());
    }
}
