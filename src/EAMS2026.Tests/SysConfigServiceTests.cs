using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 系统配置服务测试：更新不存在的配置项返回失败、存在时 upsert
/// </summary>
[TestClass]
public class SysConfigServiceTests
{
    private readonly Mock<ISysConfigRepository> _repo = new();

    private SysConfigService CreateService() => new(_repo.Object);

    [TestMethod]
    public async Task UpdateAsync_配置项不存在_返回失败()
    {
        _repo.Setup(r => r.GetByKeyAsync("no-such-key")).ReturnsAsync((Domain.Entities.System.SysConfig?)null);
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync("no-such-key", "v", 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
        _repo.Verify(r => r.UpsertAsync(It.IsAny<string>(), It.IsAny<string>(), It.IsAny<long>()), Times.Never);
    }

    [TestMethod]
    public async Task UpdateAsync_配置项存在_upsert()
    {
        _repo.Setup(r => r.GetByKeyAsync("sign_default_fax"))
            .ReturnsAsync(new Domain.Entities.System.SysConfig { ConfigKey = "sign_default_fax", ConfigValue = "old" });
        var svc = CreateService();
        var (success, _) = await svc.UpdateAsync("sign_default_fax", "new-value", 2);
        success.Should().BeTrue();
        _repo.Verify(r => r.UpsertAsync("sign_default_fax", "new-value", 2), Times.Once);
    }
}
