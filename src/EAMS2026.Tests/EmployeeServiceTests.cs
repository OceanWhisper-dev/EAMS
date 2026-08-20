using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 员工服务测试：工号唯一性、操作人写入、删除保护
/// </summary>
[TestClass]
public class EmployeeServiceTests
{
    private readonly Mock<IEmployeeRepository> _empRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<ILogger<EmployeeService>> _logger = new();

    private EmployeeService CreateService() =>
        new(_empRepo.Object, _logRepo.Object, _logger.Object);

    [TestMethod]
    public async Task CreateAsync_工号已存在_返回失败()
    {
        // IsEmployeeNoExistsAsync 的 excludeId 是可选参数，表达式树需显式传参（否则 CS0854）
        _empRepo.Setup(r => r.IsEmployeeNoExistsAsync("E001", It.IsAny<long?>())).ReturnsAsync(true);
        var svc = CreateService();
        var (success, message) = await svc.CreateAsync(new Employee { EmployeeNo = "E001" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("工号");
    }

    [TestMethod]
    public async Task CreateAsync_成功_写入操作人()
    {
        _empRepo.Setup(r => r.IsEmployeeNoExistsAsync("E002", It.IsAny<long?>())).ReturnsAsync(false);
        var svc = CreateService();
        var emp = new Employee { EmployeeNo = "E002", Name = "李四" };
        var (success, _) = await svc.CreateAsync(emp, operatorId: 4);
        success.Should().BeTrue();
        emp.CreatedBy.Should().Be(4);
        emp.UpdatedBy.Should().Be(4);
    }

    [TestMethod]
    public async Task UpdateAsync_员工不存在_返回失败()
    {
        _empRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Employee?)null);
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(new Employee { Id = 99, EmployeeNo = "x" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task UpdateAsync_工号冲突排除自身_通过()
    {
        _empRepo.Setup(r => r.GetByIdAsync(3)).ReturnsAsync(new Employee { Id = 3, EmployeeNo = "old" });
        _empRepo.Setup(r => r.IsEmployeeNoExistsAsync("new", 3)).ReturnsAsync(false);
        var svc = CreateService();
        var (success, _) = await svc.UpdateAsync(new Employee { Id = 3, EmployeeNo = "new" }, 1);
        success.Should().BeTrue();
    }

    [TestMethod]
    public async Task DeleteAsync_员工不存在_返回失败()
    {
        _empRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Employee?)null);
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(99, 1);
        success.Should().BeFalse();
    }

    [TestMethod]
    public async Task DeleteAsync_存在_软删除()
    {
        _empRepo.Setup(r => r.GetByIdAsync(3)).ReturnsAsync(new Employee { Id = 3, EmployeeNo = "E003" });
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(3, 1);
        success.Should().BeTrue();
        _empRepo.Verify(r => r.SoftDeleteAsync(3), Times.Once);
    }
}
