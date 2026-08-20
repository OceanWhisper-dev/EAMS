using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 认证服务测试：登录验证、强制改密、改密码、错误密码拒绝
/// </summary>
[TestClass]
public class AuthServiceTests
{
    private readonly Mock<IUserRepository> _userRepo = new();
    private readonly Mock<IRoleRepository> _roleRepo = new();
    private readonly Mock<IPermissionRepository> _permRepo = new();
    private readonly Mock<IEmployeeRepository> _empRepo = new();
    private readonly Mock<IOperationLogRepository> _logRepo = new();
    private readonly Mock<IJwtService> _jwt = new();
    private readonly Mock<ILogger<AuthService>> _logger = new();
    private readonly Mock<IHttpContextAccessor> _httpContext = new();

    private AuthService CreateService() =>
        new(_userRepo.Object, _roleRepo.Object, _permRepo.Object, _empRepo.Object, _logRepo.Object, _jwt.Object, _httpContext.Object, _logger.Object);

    [TestMethod]
    public async Task LoginAsync_用户不存在_返回null()
    {
        _userRepo.Setup(r => r.GetByUsernameAsync("nobody")).ReturnsAsync((User?)null);
        var svc = CreateService();
        var result = await svc.LoginAsync(new LoginRequest { Username = "nobody", Password = "x" });
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task LoginAsync_用户被禁用_返回null()
    {
        _userRepo.Setup(r => r.GetByUsernameAsync("off")).ReturnsAsync(new User { Username = "off", Status = false });
        var svc = CreateService();
        var result = await svc.LoginAsync(new LoginRequest { Username = "off", Password = "x" });
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task LoginAsync_密码错误_返回null()
    {
        _userRepo.Setup(r => r.GetByUsernameAsync("ok")).ReturnsAsync(new User
        {
            Username = "ok", Status = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("right-password")
        });
        var svc = CreateService();
        var result = await svc.LoginAsync(new LoginRequest { Username = "ok", Password = "wrong" });
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task LoginAsync_密码正确_返回Token与权限()
    {
        _userRepo.Setup(r => r.GetByUsernameAsync("ok")).ReturnsAsync(new User
        {
            Id = 10, Username = "ok", Status = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("right-password"),
            EmployeeId = 3
        });
        _userRepo.Setup(r => r.GetUserRolesAsync(10)).ReturnsAsync(new[] { new Role { Code = "user" } });
        _permRepo.Setup(r => r.GetByUserIdAsync(10)).ReturnsAsync(new[] { new Permission { Code = "user:create" } });
        _empRepo.Setup(r => r.GetByIdAsync(3)).ReturnsAsync(new Employee { Id = 3, Name = "张三" });
        _jwt.Setup(j => j.GenerateToken(10, "ok", "张三", It.IsAny<IEnumerable<string>>(), It.IsAny<IEnumerable<string>>()))
            .Returns("fake-token");

        var svc = CreateService();
        var result = await svc.LoginAsync(new LoginRequest { Username = "ok", Password = "right-password" });

        result.Should().NotBeNull();
        result!.Token.Should().Be("fake-token");
        result.Username.Should().Be("ok");
        result.EmployeeName.Should().Be("张三");
        result.Roles.Should().Contain("user");
        result.Permissions.Should().Contain("user:create");
    }

    [TestMethod]
    public async Task LoginAsync_强制改密_必须用临时密码登录_否则拒绝()
    {
        // CR-6 修复：强制改密状态不再跳过密码校验——必须用管理员重置的随机临时密码登录
        var tempPwd = "Tmp1";  // 与 GenerateTempPassword 的 4 位长度约定一致
        _userRepo.Setup(r => r.GetByUsernameAsync("must")).ReturnsAsync(new User
        {
            Id = 11, Username = "must", Status = true, ForceChangePassword = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(tempPwd)
        });
        var svc = CreateService();

        var empty = await svc.LoginAsync(new LoginRequest { Username = "must", Password = "" });
        empty.Should().BeNull();

        // 任意非空密码不再放行（原漏洞：任意非空密码即可登录接管账号）
        var wrong = await svc.LoginAsync(new LoginRequest { Username = "must", Password = "any-non-empty" });
        wrong.Should().BeNull();

        _jwt.Setup(j => j.GenerateToken(11, "must", It.IsAny<string?>(), It.IsAny<IEnumerable<string>>(), It.IsAny<IEnumerable<string>>()))
            .Returns("t");
        _userRepo.Setup(r => r.GetUserRolesAsync(11)).ReturnsAsync(Array.Empty<Role>());
        _permRepo.Setup(r => r.GetByUserIdAsync(11)).ReturnsAsync(Array.Empty<Permission>());

        // 只有临时密码能登录
        var ok = await svc.LoginAsync(new LoginRequest { Username = "must", Password = tempPwd });
        ok.Should().NotBeNull();
        ok!.ForceChangePassword.Should().BeTrue();
    }

    [TestMethod]
    public async Task LoginAsync_密码哈希为空_禁止登录()
    {
        // S2 安全加固：PasswordHash 为空时不允许任意密码登录，
        // 需管理员通过「重置密码」设置初始密码后再登录。
        _userRepo.Setup(r => r.GetByUsernameAsync("nohash")).ReturnsAsync(new User
        {
            Id = 12, Username = "nohash", Status = true, PasswordHash = ""
        });
        var svc = CreateService();

        var result = await svc.LoginAsync(new LoginRequest { Username = "nohash", Password = "anything" });

        result.Should().BeNull();
        // 不得自动更新用户（旧逻辑会写 ForceChangePassword 标志）
        _userRepo.Verify(r => r.UpdateAsync(It.IsAny<User>()), Times.Never);
    }

    [TestMethod]
    public async Task LoginAsync_连续失败达到阈值_锁定拒绝登录()
    {
        // S3 安全加固：同一用户名连续失败 5 次后锁定，锁定期内即使密码正确也拒绝（防暴力破解）。
        _userRepo.Setup(r => r.GetByUsernameAsync("locked")).ReturnsAsync(new User
        {
            Id = 13, Username = "locked", Status = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("right-password")
        });
        var svc = CreateService();

        // 连续 5 次错误密码 → 均拒绝
        for (var i = 0; i < 5; i++)
        {
            var fail = await svc.LoginAsync(new LoginRequest { Username = "locked", Password = "wrong" });
            fail.Should().BeNull();
        }

        // 达到阈值后即使密码正确也拒绝（锁定中，验证限速不是简单失败重试）
        var lockedOk = await svc.LoginAsync(new LoginRequest { Username = "locked", Password = "right-password" });
        lockedOk.Should().BeNull();
    }

    [TestMethod]
    public async Task LoginAsync_失败后成功登录_清除失败计数()
    {
        // S3 配套：成功登录应清除失败计数，避免成功用户被历史失败"拖累"锁定。
        _userRepo.Setup(r => r.GetByUsernameAsync("reset")).ReturnsAsync(new User
        {
            Id = 14, Username = "reset", Status = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("right-password")
        });
        _jwt.Setup(j => j.GenerateToken(14, "reset", It.IsAny<string?>(), It.IsAny<IEnumerable<string>>(), It.IsAny<IEnumerable<string>>()))
            .Returns("t");
        _userRepo.Setup(r => r.GetUserRolesAsync(14)).ReturnsAsync(Array.Empty<Role>());
        _permRepo.Setup(r => r.GetByUserIdAsync(14)).ReturnsAsync(Array.Empty<Permission>());
        var svc = CreateService();

        // 2 次失败
        for (var i = 0; i < 2; i++)
        {
            var fail = await svc.LoginAsync(new LoginRequest { Username = "reset", Password = "wrong" });
            fail.Should().BeNull();
        }

        // 成功登录（应清除计数）
        var ok = await svc.LoginAsync(new LoginRequest { Username = "reset", Password = "right-password" });
        ok.Should().NotBeNull();
    }

    [TestMethod]
    public async Task LoginAsync_跨实例计数保持_锁定不因新请求重置()
    {
        // S3-回归修复：AuthService 为 Scoped（每请求新实例），限速计数必须 static 跨实例共享。
        // 本测试用两个不同实例模拟"两次 HTTP 请求"，验证第一个实例累计的失败计数
        // 在第二个实例（新请求）上依然生效——若计数为实例字段则此处会误放行（曾因此失效）。
        // 注意：static 计数跨用例共享，必须使用唯一用户名避免污染其它用例。
        _userRepo.Setup(r => r.GetByUsernameAsync("cross-req")).ReturnsAsync(new User
        {
            Id = 15, Username = "cross-req", Status = true,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword("right-password")
        });
        _jwt.Setup(j => j.GenerateToken(15, "cross-req", It.IsAny<string?>(), It.IsAny<IEnumerable<string>>(), It.IsAny<IEnumerable<string>>()))
            .Returns("t");
        _userRepo.Setup(r => r.GetUserRolesAsync(15)).ReturnsAsync(Array.Empty<Role>());
        _permRepo.Setup(r => r.GetByUserIdAsync(15)).ReturnsAsync(Array.Empty<Permission>());

        // 请求 1：同一实例连续失败 5 次达到阈值 → 锁定
        var svc1 = CreateService();
        for (var i = 0; i < 5; i++)
        {
            var fail = await svc1.LoginAsync(new LoginRequest { Username = "cross-req", Password = "wrong" });
            fail.Should().BeNull();
        }

        // 请求 2：全新实例（模拟 Scoped 新请求），即使密码正确也应被锁定拒绝
        var svc2 = CreateService();
        var lockedOk = await svc2.LoginAsync(new LoginRequest { Username = "cross-req", Password = "right-password" });
        lockedOk.Should().BeNull();
    }

    [TestMethod]
    public async Task ChangePasswordAsync_原密码错误_返回失败()
    {
        _userRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new User
        {
            Id = 1, PasswordHash = BCrypt.Net.BCrypt.HashPassword("old"),
            ForceChangePassword = false
        });
        var svc = CreateService();
        var (success, message) = await svc.ChangePasswordAsync(1, "wrong-old", "newpass123");
        success.Should().BeFalse();
        message.Should().Contain("原密码错误");
    }

    [TestMethod]
    public async Task ChangePasswordAsync_新密码强度不足_返回失败()
    {
        // S5 安全加固：新密码必须 ≥8 位且同时含字母与数字
        _userRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new User
        {
            Id = 1, PasswordHash = BCrypt.Net.BCrypt.HashPassword("old"),
            ForceChangePassword = false
        });
        var svc = CreateService();

        var (s1, m1) = await svc.ChangePasswordAsync(1, "old", "short");
        s1.Should().BeFalse();
        m1.Should().Contain("8位");

        var (s2, m2) = await svc.ChangePasswordAsync(1, "old", "onlyletters");
        s2.Should().BeFalse();
        m2.Should().Contain("字母和数字");
    }

    [TestMethod]
    public async Task ChangePasswordAsync_正确_更新哈希并清除强制改密标志()
    {
        _userRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new User
        {
            Id = 1, PasswordHash = BCrypt.Net.BCrypt.HashPassword("old"),
            ForceChangePassword = false
        });
        var svc = CreateService();
        var (success, _) = await svc.ChangePasswordAsync(1, "old", "brandnew2026");
        success.Should().BeTrue();
        _userRepo.Verify(r => r.UpdateAsync(It.Is<User>(u =>
            u.ForceChangePassword == false &&
            u.PasswordHash.StartsWith("$2a$") && u.PasswordHash != "brandnew2026")), Times.Once);
    }
}
