using EAMS2026.Api.Controllers;
using FluentAssertions;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Configuration;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 政采静态站控制器测试：路径穿越防护、charset=utf-8 编码修复、目录缺失降级 503
/// </summary>
[TestClass]
public class GovtPortalControllerTests
{
    private string _tempRoot = string.Empty;

    [TestInitialize]
    public void Setup()
    {
        _tempRoot = Path.Combine(Path.GetTempPath(), "eams_govt_test_" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(Path.Combine(_tempRoot, "sdzc_files"));
        File.WriteAllText(Path.Combine(_tempRoot, "index.html"), "<!doctype html><html><head><meta charset=\"UTF-8\"></head><body>测试</body></html>", System.Text.Encoding.UTF8);
        File.WriteAllText(Path.Combine(_tempRoot, "sdzc_files", "config.js"), "var cfg = {};", System.Text.Encoding.UTF8);
    }

    [TestCleanup]
    public void Cleanup()
    {
        if (Directory.Exists(_tempRoot)) Directory.Delete(_tempRoot, true);
    }

    private static GovtPortalController CreateController(string rootPath)
    {
        var config = new ConfigurationBuilder()
            .AddInMemoryCollection(new Dictionary<string, string?> { ["GovStatic:RootPath"] = rootPath })
            .Build();
        var env = new Mock<IWebHostEnvironment>();
        // ContentRootPath 必须非 null，否则 TryResolveRootPath 中 Path.Combine 抛 ArgumentNullException
        env.SetupGet(e => e.ContentRootPath).Returns(Directory.GetCurrentDirectory());
        return new GovtPortalController(config, env.Object);
    }

    [TestMethod]
    public void Serve_默认文档_返回indexHtml且charset为utf8()
    {
        var ctrl = CreateController(_tempRoot);
        var result = ctrl.Serve(null) as PhysicalFileResult;

        result.Should().NotBeNull();
        result!.FileDownloadName.Should().Be("");
        // 遗留风险3：文本资源必须带 charset=utf-8，否则中文按 GBK 解码乱码
        result.ContentType.Should().Be("text/html; charset=utf-8");
    }

    [TestMethod]
    public void Serve_js资源_charset为utf8()
    {
        var ctrl = CreateController(_tempRoot);
        var result = ctrl.Serve("sdzc_files/config.js") as PhysicalFileResult;

        result.Should().NotBeNull();
        result!.ContentType.Should().Be("text/javascript; charset=utf-8");
    }

    [TestMethod]
    public void Serve_路径穿越_拒绝()
    {
        var ctrl = CreateController(_tempRoot);
        // ../ 逃逸到根目录外 → 必须 404
        var result = ctrl.Serve("../windows/system32/drivers/etc/hosts");
        result.Should().BeOfType<NotFoundResult>();
    }

    [TestMethod]
    public void Serve_编码后的路径穿越_拒绝()
    {
        var ctrl = CreateController(_tempRoot);
        var result = ctrl.Serve("..%2fsecret.txt");
        result.Should().BeOfType<NotFoundResult>();
    }

    [TestMethod]
    public void Serve_文件不存在_返回404()
    {
        var ctrl = CreateController(_tempRoot);
        var result = ctrl.Serve("no-such-file.html");
        result.Should().BeOfType<NotFoundResult>();
    }

    [TestMethod]
    public void Serve_静态站目录缺失_降级503不抛异常()
    {
        // 遗留风险1：目录缺失时不能抛异常拖垮整个 API，仅该接口 503
        var missingRoot = Path.Combine(Path.GetTempPath(), "eams_govt_missing_" + Guid.NewGuid().ToString("N"));
        var ctrl = CreateController(missingRoot);

        var result = ctrl.Serve(null) as ObjectResult;
        result.Should().NotBeNull();
        result!.StatusCode.Should().Be(503);
    }
}
