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
/// 用户服务测试：DTO 白名单（Update 不覆盖密码）、查询脱敏、密码 BCrypt 加密
/// </summary>
[TestClass]
public class UserServiceTests
{
    private readonly Mock<IUserRepository> _userRepo = new();
    private readonly Mock<IEmployeeRepository> _employeeRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<ILogger<UserService>> _logger = new();

    private UserService CreateService()
    {
        return new UserService(_userRepo.Object, _employeeRepo.Object, _logRepo.Object, _logger.Object);
    }

    [TestMethod]
    public async Task UpdateAsync_白名单DTO_不覆盖原密码哈希()
    {
        // 已存在用户：密码哈希为已知值
        var existing = new User
        {
            Id = 5,
            Username = "oldname",
            PasswordHash = "$2a$11$ORIGINALHASH",
            Status = false,
            EmployeeId = 3
        };
        _userRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(existing);
        _userRepo.Setup(r => r.IsUsernameExistsAsync(It.IsAny<string>(), It.IsAny<long?>())).ReturnsAsync(false);

        // 服务在写库后会清空实体哈希用于日志脱敏，须在仓储调用时刻捕获哈希值
        string? hashAtUpdate = null;
        _userRepo.Setup(r => r.UpdateAsync(It.IsAny<User>()))
            .Callback<User>(u => hashAtUpdate = u.PasswordHash)
            .ReturnsAsync(true);

        var svc = CreateService();
        var (success, _) = await svc.UpdateAsync(new UserUpdateRequest
        {
            Id = 5,
            Username = "newname",
            Status = true,
            EmployeeId = 9
        }, operatorId: 1);

        success.Should().BeTrue();
        // 白名单更新：调用仓储时原密码哈希必须保留（Update 接口不允许改密码）
        hashAtUpdate.Should().Be("$2a$11$ORIGINALHASH");
        existing.Username.Should().Be("newname");
        existing.Status.Should().BeTrue();
        existing.EmployeeId.Should().Be(9);
        _userRepo.Verify(r => r.UpdateAsync(existing), Times.Once);
    }

    [TestMethod]
    public async Task UpdateAsync_用户不存在_返回失败()
    {
        _userRepo.Setup(r => r.GetByIdAsync(99)).ReturnsAsync((User?)null);

        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(new UserUpdateRequest { Id = 99, Username = "x" }, 1);

        success.Should().BeFalse();
        message.Should().Contain("用户不存在");
        _userRepo.Verify(r => r.UpdateAsync(It.IsAny<User>()), Times.Never);
    }

    [TestMethod]
    public async Task CreateAsync_白名单DTO_密码BCrypt加密后入库()
    {
        // 注意：IsUsernameExistsAsync 的 excludeId 是可选参数，表达式树中必须显式传参（否则 CS0854）
        _userRepo.Setup(r => r.IsUsernameExistsAsync(It.IsAny<string>(), It.IsAny<long?>())).ReturnsAsync(false);
        // 服务在写库后会清空实体哈希用于日志脱敏，须在仓储调用时刻捕获哈希值
        string? hashAtAdd = null;
        _userRepo.Setup(r => r.AddAsync(It.IsAny<User>()))
            .Callback<User>(u => hashAtAdd = u.PasswordHash)
            .ReturnsAsync(10L);

        var svc = CreateService();
        var (success, _, id) = await svc.CreateAsync(new UserCreateRequest
        {
            Username = "newuser",
            PasswordHash = "plain-password-2026",
            Status = true
        }, operatorId: 1);

        success.Should().BeTrue();
        id.Should().Be(10);
        // 入库存的是 BCrypt 哈希而非明文
        hashAtAdd.Should().NotBeNull();
        hashAtAdd!.Should().StartWith("$2a$");
        hashAtAdd.Should().NotBe("plain-password-2026");
        _userRepo.Verify(r => r.AddAsync(It.Is<User>(u =>
            u.CreatedBy == 1 && u.UpdatedBy == 1)), Times.Once);
    }

    [TestMethod]
    public async Task GetAllAsync_返回前脱敏密码哈希()
    {
        _userRepo.Setup(r => r.GetAllWithRolesAsync()).ReturnsAsync(new[]
        {
            new User { Id = 1, Username = "a", PasswordHash = "$2a$11$SECRETHASH" },
            new User { Id = 2, Username = "b", PasswordHash = "$2a$11$SECRETHASH2" }
        });

        var svc = CreateService();
        var users = await svc.GetAllAsync();

        users.Should().OnlyContain(u => u.PasswordHash == string.Empty);
    }

    [TestMethod]
    public async Task GetByIdAsync_返回前脱敏密码哈希()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(
            new User { Id = 1, Username = "a", PasswordHash = "$2a$11$SECRETHASH" });

        var svc = CreateService();
        var user = await svc.GetByIdAsync(1);

        user.Should().NotBeNull();
        user!.PasswordHash.Should().Be(string.Empty);
    }
}
