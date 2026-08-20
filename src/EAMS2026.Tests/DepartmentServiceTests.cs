using EAMS2026.Application.Services.System;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 部门服务测试：编码唯一性、根部门/子部门删除保护、操作人写入
/// </summary>
[TestClass]
public class DepartmentServiceTests
{
    private readonly Mock<IDepartmentRepository> _deptRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<ILogger<DepartmentService>> _logger = new();

    private DepartmentService CreateService() =>
        new(_deptRepo.Object, _logRepo.Object, _logger.Object);

    [TestMethod]
    public async Task CreateAsync_编码已存在_返回失败()
    {
        // IsCodeExistsAsync 的 excludeId 是可选参数，表达式树需显式传参（否则 CS0854）
        _deptRepo.Setup(r => r.IsCodeExistsAsync("dup", It.IsAny<long?>())).ReturnsAsync(true);
        var svc = CreateService();
        var (success, message) = await svc.CreateAsync(new Department { Code = "dup" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("已存在");
    }

    [TestMethod]
    public async Task CreateAsync_成功_写入操作人()
    {
        _deptRepo.Setup(r => r.IsCodeExistsAsync("ok", It.IsAny<long?>())).ReturnsAsync(false);
        _deptRepo.Setup(r => r.AddAsync(It.IsAny<Department>())).ReturnsAsync(5L);
        var svc = CreateService();
        var dept = new Department { Code = "ok", Name = "测试部" };
        var (success, _) = await svc.CreateAsync(dept, operatorId: 6);
        success.Should().BeTrue();
        dept.CreatedBy.Should().Be(6);
        dept.UpdatedBy.Should().Be(6);
    }

    [TestMethod]
    public async Task UpdateAsync_部门不存在_返回失败()
    {
        _deptRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Department?)null);
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(new Department { Id = 99, Code = "x" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task UpdateAsync_编码冲突排除自身_通过()
    {
        _deptRepo.Setup(r => r.GetByIdAsync(2)).ReturnsAsync(new Department { Id = 2, Code = "old" });
        _deptRepo.Setup(r => r.IsCodeExistsAsync("new", 2)).ReturnsAsync(false);
        var svc = CreateService();
        var (success, _) = await svc.UpdateAsync(new Department { Id = 2, Code = "new" }, 1);
        success.Should().BeTrue();
    }

    [TestMethod]
    public async Task DeleteAsync_根部门_拒绝()
    {
        _deptRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new Department { Id = 1, Code = "root" });
        var svc = CreateService();
        var (success, message) = await svc.DeleteAsync(1, 1);
        success.Should().BeFalse();
        message.Should().Contain("根部门");
    }

    [TestMethod]
    public async Task DeleteAsync_有子部门_拒绝()
    {
        _deptRepo.Setup(r => r.GetByIdAsync(2)).ReturnsAsync(new Department { Id = 2, Code = "d" });
        _deptRepo.Setup(r => r.HasChildrenAsync(2)).ReturnsAsync(true);
        var svc = CreateService();
        var (success, message) = await svc.DeleteAsync(2, 1);
        success.Should().BeFalse();
        message.Should().Contain("子部门");
    }

    [TestMethod]
    public async Task DeleteAsync_无子部门_软删除()
    {
        _deptRepo.Setup(r => r.GetByIdAsync(2)).ReturnsAsync(new Department { Id = 2, Code = "d" });
        _deptRepo.Setup(r => r.HasChildrenAsync(2)).ReturnsAsync(false);
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(2, 1);
        success.Should().BeTrue();
        _deptRepo.Verify(r => r.SoftDeleteAsync(2), Times.Once);
    }
}
