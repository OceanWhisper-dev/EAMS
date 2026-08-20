using EAMS2026.Application.Services.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 签呈模板服务测试：编码唯一性、版本递增、系统模板删除保护
/// </summary>
[TestClass]
public class SignFormTemplateServiceTests
{
    private readonly Mock<ISignFormTemplateRepository> _repo = new();

    private SignFormTemplateService CreateService() => new(_repo.Object);

    [TestMethod]
    public async Task CreateTemplateAsync_编码已存在_返回失败()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic" });
        var svc = CreateService();
        var (success, message, _) = await svc.CreateTemplateAsync(new SignFormTemplateCreateRequest
        { TemplateCode = "basic", TemplateName = "x" });
        success.Should().BeFalse();
        message.Should().Contain("已存在");
    }

    [TestMethod]
    public async Task CreateTemplateAsync_成功_初始版本1且启用()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("new")).ReturnsAsync((SignFormTemplate?)null);
        var svc = CreateService();
        var (success, _, data) = await svc.CreateTemplateAsync(new SignFormTemplateCreateRequest
        { TemplateCode = "new", TemplateName = "新模板" });
        success.Should().BeTrue();
        data!.Version.Should().Be(1);
        data.IsEnabled.Should().BeTrue();
        data.IsSystem.Should().BeFalse();
        _repo.Verify(r => r.AddAsync(It.IsAny<SignFormTemplate>()), Times.Once);
    }

    [TestMethod]
    public async Task UpdateTemplateAsync_模板不存在_返回失败()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("x")).ReturnsAsync((SignFormTemplate?)null);
        var svc = CreateService();
        var (success, message, _) = await svc.UpdateTemplateAsync("x", new SignFormTemplateUpdateRequest());
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task UpdateTemplateAsync_成功_版本递增()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic", Version = 3 });
        var svc = CreateService();
        var (success, _, data) = await svc.UpdateTemplateAsync("basic", new SignFormTemplateUpdateRequest
        { TemplateName = "新名", IsEnabled = false });
        success.Should().BeTrue();
        data!.Version.Should().Be(4);
        data.TemplateName.Should().Be("新名");
        data.IsEnabled.Should().BeFalse();
    }

    [TestMethod]
    public async Task DeleteTemplateAsync_模板不存在_返回失败()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("x")).ReturnsAsync((SignFormTemplate?)null);
        var svc = CreateService();
        var (success, _) = await svc.DeleteTemplateAsync("x");
        success.Should().BeFalse();
    }

    [TestMethod]
    public async Task DeleteTemplateAsync_系统模板_拒绝删除()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic", IsSystem = true });
        var svc = CreateService();
        var (success, message) = await svc.DeleteTemplateAsync("basic");
        success.Should().BeFalse();
        message.Should().Contain("系统");
    }

    [TestMethod]
    public async Task DeleteTemplateAsync_普通模板_可删除()
    {
        _repo.Setup(r => r.GetByTemplateCodeAsync("custom"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "custom", IsSystem = false });
        var svc = CreateService();
        var (success, _) = await svc.DeleteTemplateAsync("custom");
        success.Should().BeTrue();
        _repo.Verify(r => r.DeleteAsync("custom"), Times.Once);
    }
}
