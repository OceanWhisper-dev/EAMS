using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 字典服务测试：编码唯一性校验、删除保护、操作人写入
/// </summary>
[TestClass]
public class DictServiceTests
{
    private readonly Mock<IDictTypeRepository> _typeRepo = new();
    private readonly Mock<IDictItemRepository> _itemRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<ILogger<DictService>> _logger = new();

    private DictService CreateService() =>
        new(_typeRepo.Object, _itemRepo.Object, _logRepo.Object, _logger.Object);

    [TestMethod]
    public async Task CreateTypeAsync_编码已存在_返回失败()
    {
        // IsCodeExistsAsync 的 excludeId 是可选参数，表达式树需显式传参（否则 CS0854）
        _typeRepo.Setup(r => r.IsCodeExistsAsync("dup", It.IsAny<long?>())).ReturnsAsync(true);
        var svc = CreateService();
        var (success, message) = await svc.CreateTypeAsync(new DictType { Code = "dup" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("已存在");
        _typeRepo.Verify(r => r.AddAsync(It.IsAny<DictType>()), Times.Never);
    }

    [TestMethod]
    public async Task CreateTypeAsync_编码唯一_写入操作人()
    {
        _typeRepo.Setup(r => r.IsCodeExistsAsync("ok", It.IsAny<long?>())).ReturnsAsync(false);
        var svc = CreateService();
        var type = new DictType { Code = "ok", Name = "测试" };
        var (success, _) = await svc.CreateTypeAsync(type, operatorId: 7);
        success.Should().BeTrue();
        type.CreatedBy.Should().Be(7);
        type.UpdatedBy.Should().Be(7);
        _typeRepo.Verify(r => r.AddAsync(type), Times.Once);
    }

    [TestMethod]
    public async Task UpdateTypeAsync_类型不存在_返回失败()
    {
        _typeRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((DictType?)null);
        var svc = CreateService();
        var (success, message) = await svc.UpdateTypeAsync(new DictType { Id = 99, Code = "x" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task UpdateTypeAsync_编码冲突排除自身_通过()
    {
        _typeRepo.Setup(r => r.GetByIdAsync(3)).ReturnsAsync(new DictType { Id = 3, Code = "old" });
        _typeRepo.Setup(r => r.IsCodeExistsAsync("new", 3)).ReturnsAsync(false);
        var svc = CreateService();
        var (success, _) = await svc.UpdateTypeAsync(new DictType { Id = 3, Code = "new" }, 1);
        success.Should().BeTrue();
        _typeRepo.Verify(r => r.UpdateAsync(It.IsAny<DictType>()), Times.Once);
    }

    [TestMethod]
    public async Task DeleteTypeAsync_类型不存在_返回失败()
    {
        _typeRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((DictType?)null);
        var svc = CreateService();
        var (success, _) = await svc.DeleteTypeAsync(99, 1);
        success.Should().BeFalse();
    }

    [TestMethod]
    public async Task DeleteTypeAsync_存在_软删除()
    {
        _typeRepo.Setup(r => r.GetByIdAsync(3)).ReturnsAsync(new DictType { Id = 3, Code = "x" });
        var svc = CreateService();
        var (success, _) = await svc.DeleteTypeAsync(3, 1);
        success.Should().BeTrue();
        _typeRepo.Verify(r => r.SoftDeleteAsync(3), Times.Once);
    }

    [TestMethod]
    public async Task CreateItemAsync_写入操作人()
    {
        var svc = CreateService();
        var item = new DictItem { DictTypeId = 1, Label = "a", Value = "b" };
        var (success, _) = await svc.CreateItemAsync(item, operatorId: 8);
        success.Should().BeTrue();
        item.CreatedBy.Should().Be(8);
        item.UpdatedBy.Should().Be(8);
        _itemRepo.Verify(r => r.AddAsync(item), Times.Once);
    }
}
