using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using EAMS2026.Infrastructure.Data;
using EAMS2026.Infrastructure.Services;
using FluentAssertions;
using Microsoft.Extensions.Options;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// JWT 生成/验证测试：claims 完整性、角色权限编码、过期时间
/// </summary>
[TestClass]
public class JwtServiceTests
{
    private static JwtService CreateService()
    {
        var settings = Options.Create(new JwtSettings
        {
            SecretKey = "0123456789abcdef0123456789abcdef", // 32 字符满足强度要求
            Issuer = "EAMS2026",
            Audience = "EAMS2026",
            ExpirationMinutes = 60
        });
        return new JwtService(settings);
    }

    [TestMethod]
    public void GenerateToken_包含身份与角色权限Claims()
    {
        var svc = CreateService();
        var token = svc.GenerateToken(42, "tester", "测试员",
            new[] { "super_admin", "erp_tax" }, new[] { "erp_tax:batch-invoice", "user" });

        var handler = new JwtSecurityTokenHandler();
        var jwt = handler.ReadJwtToken(token);

        jwt.Claims.First(c => c.Type == ClaimTypes.NameIdentifier).Value.Should().Be("42");
        jwt.Claims.First(c => c.Type == ClaimTypes.Name).Value.Should().Be("tester");
        jwt.Claims.First(c => c.Type == "employee_name").Value.Should().Be("测试员");
        jwt.Claims.Where(c => c.Type == ClaimTypes.Role).Select(c => c.Value)
            .Should().BeEquivalentTo(new[] { "super_admin", "erp_tax" });
        jwt.Claims.Where(c => c.Type == "permission").Select(c => c.Value)
            .Should().Contain(new[] { "erp_tax:batch-invoice", "user" });
    }

    [TestMethod]
    public void GenerateToken_过期时间与配置一致()
    {
        var svc = CreateService();
        var token = svc.GenerateToken(1, "u", null, Array.Empty<string>(), Array.Empty<string>());

        var handler = new JwtSecurityTokenHandler();
        var jwt = handler.ReadJwtToken(token);

        var expectedExp = DateTimeOffset.UtcNow.AddMinutes(60);
        jwt.ValidTo.Should().BeCloseTo(expectedExp.UtcDateTime, TimeSpan.FromSeconds(30));
    }

    [TestMethod]
    public void GenerateToken_SecretKey过短_抛异常()
    {
        var settings = Options.Create(new JwtSettings { SecretKey = "short" });
        var act = () => new JwtService(settings);
        act.Should().Throw<InvalidOperationException>().WithMessage("*32*");
    }

    [TestMethod]
    public void ValidateToken_合法Token_返回Principal()
    {
        var svc = CreateService();
        var token = svc.GenerateToken(7, "valid", null, new[] { "user" }, new[] { "user:create" });

        var principal = svc.ValidateToken(token);
        principal.Should().NotBeNull();
        principal!.FindFirst(ClaimTypes.NameIdentifier)!.Value.Should().Be("7");
    }

    [TestMethod]
    public void ValidateToken_伪造Token_返回null()
    {
        var svc = CreateService();
        var principal = svc.ValidateToken("not-a-real-token");
        principal.Should().BeNull();
    }
}
