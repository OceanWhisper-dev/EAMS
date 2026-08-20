using EAMS2026.Application.Services.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

[TestClass]
public class OaPrintServiceTests
{
    private readonly Mock<IOaPrintTemplateRepository> _tplRepo = new();
    private readonly Mock<IOaPrintLogRepository> _logRepo = new();
    private readonly Mock<ISignFormRepository> _formRepo = new();
    private readonly Mock<ISysConfigRepository> _configRepo = new();
    private readonly Mock<ILogger<OaPrintService>> _logger = new();

    private OaPrintService CreateService() =>
        new(_tplRepo.Object, _logRepo.Object, _formRepo.Object, _configRepo.Object, _logger.Object);

    [TestMethod]
    public async Task GetTemplatesAsync_正常_返回列表()
    {
        _tplRepo.Setup(r => r.GetByFormTypeAsync("basic")).ReturnsAsync(new List<OaPrintTemplate>
        {
            new() { Id = 1, TemplateCode = "basic", TemplateName = "默认模板", ContentHtml = "<html/>" }
        });

        var svc = CreateService();
        var result = await svc.GetTemplatesAsync("basic");
        result.Should().HaveCount(1);
    }

    [TestMethod]
    public async Task GetDefaultTemplateAsync_存在_返回模板()
    {
        _tplRepo.Setup(r => r.GetDefaultByFormTypeAsync("basic"))
            .ReturnsAsync(new OaPrintTemplate { Id = 1, TemplateCode = "basic", ContentHtml = "<html/>" });

        var svc = CreateService();
        var result = await svc.GetDefaultTemplateAsync("basic");
        result.Should().NotBeNull();
    }

    [TestMethod]
    public async Task GetDefaultTemplateAsync_不存在_返回null()
    {
        _tplRepo.Setup(r => r.GetDefaultByFormTypeAsync("nope")).ReturnsAsync((OaPrintTemplate?)null);
        var svc = CreateService();
        var result = await svc.GetDefaultTemplateAsync("nope");
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task CreateTemplateAsync_正常_创建成功()
    {
        _tplRepo.Setup(r => r.AddAsync(It.IsAny<OaPrintTemplate>())).ReturnsAsync(1L);
        var svc = CreateService();
        var result = await svc.CreateTemplateAsync(new OaPrintTemplateCreateRequest
        {
            SignFormTypeCode = "basic", TemplateCode = "v2", TemplateName = "新版", ContentHtml = "<html/>"
        });
        result.Success.Should().BeTrue();
    }

    [TestMethod]
    public async Task DeleteTemplateAsync_正常_删除成功()
    {
        _tplRepo.Setup(r => r.DeleteAsync(5)).ReturnsAsync(true);
        var svc = CreateService();
        var result = await svc.DeleteTemplateAsync(5);
        result.Success.Should().BeTrue();
    }

    [TestMethod]
    public async Task GetPrintLogsAsync_正常_返回列表()
    {
        _logRepo.Setup(r => r.GetBySignFormIdAsync(1)).ReturnsAsync(new List<OaPrintLog>
        {
            new() { Id = 1, PrintedByName = "甲", PrintedAt = DateTime.UtcNow }
        });
        var svc = CreateService();
        var result = await svc.GetPrintLogsAsync(1);
        result.Should().HaveCount(1);
    }
}