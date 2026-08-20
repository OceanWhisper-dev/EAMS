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
/// 角色服务测试：编码唯一性、超管角色保护、操作日志
/// </summary>
[TestClass]
public class RoleServiceTests
{
    private readonly Mock<IRoleRepository> _roleRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<ILogger<RoleService>> _logger = new();

    private RoleService CreateService() =>
        new(_roleRepo.Object, _logRepo.Object, _logger.Object);

    [TestMethod]
    public async Task CreateAsync_编码已存在_返回失败()
    {
        // IsCodeExistsAsync 的 excludeId 是可选参数，表达式树需显式传参（否则 CS0854）
        _roleRepo.Setup(r => r.IsCodeExistsAsync("dup", It.IsAny<long?>())).ReturnsAsync(true);
        var svc = CreateService();
        var (success, message) = await svc.CreateAsync(new RoleCreateRequest { Code = "dup" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("已存在");
    }

    [TestMethod]
    public async Task CreateAsync_成功_写入操作人与日志()
    {
        _roleRepo.Setup(r => r.IsCodeExistsAsync("audit", It.IsAny<long?>())).ReturnsAsync(false);
        _roleRepo.Setup(r => r.AddAsync(It.IsAny<Role>())).ReturnsAsync(3L);
        var svc = CreateService();
        var (success, _) = await svc.CreateAsync(new RoleCreateRequest { Code = "audit", Name = "审计员" }, operatorId: 5);
        success.Should().BeTrue();
        _logRepo.Verify(r => r.AddAsync(It.Is<OperationLog>(l =>
            l.OperationType == "Create" && l.Module == "Role" && (l.Description ?? "").Contains("审计员"))), Times.Once);
    }

    [TestMethod]
    public async Task UpdateAsync_角色不存在_返回失败()
    {
        _roleRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Role?)null);
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(new RoleUpdateRequest { Id = 99, Code = "x" }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }

    [TestMethod]
    public async Task UpdateAsync_禁用超管角色_拒绝()
    {
        _roleRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new Role { Id = 1, Code = "super_admin", Status = true });
        _roleRepo.Setup(r => r.IsCodeExistsAsync(It.IsAny<string>(), 1)).ReturnsAsync(false);
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(new RoleUpdateRequest { Id = 1, Code = "super_admin", Status = false }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不能禁用");
    }

    [TestMethod]
    public async Task DeleteAsync_删除超管角色_拒绝()
    {
        _roleRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new Role { Id = 1, Code = "super_admin" });
        var svc = CreateService();
        var (success, message) = await svc.DeleteAsync(1, 1);
        success.Should().BeFalse();
        message.Should().Contain("不能删除");
    }

    [TestMethod]
    public async Task DeleteAsync_普通角色_软删除()
    {
        _roleRepo.Setup(r => r.GetByIdAsync(2)).ReturnsAsync(new Role { Id = 2, Code = "user" });
        var svc = CreateService();
        var (success, _) = await svc.DeleteAsync(2, 1);
        success.Should().BeTrue();
        _roleRepo.Verify(r => r.SoftDeleteAsync(2), Times.Once);
    }

    [TestMethod]
    public async Task AssignPermissionsAsync_角色不存在_返回失败()
    {
        _roleRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((Role?)null);
        var svc = CreateService();
        var (success, message) = await svc.AssignPermissionsAsync(99, new[] { 1L }, 1);
        success.Should().BeFalse();
        message.Should().Contain("不存在");
    }
}
