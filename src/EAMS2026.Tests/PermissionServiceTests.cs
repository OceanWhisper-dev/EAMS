using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 权限服务测试：动态菜单过滤（超管全部 / 普通用户按权限码裁剪但保留祖先容器）
/// </summary>
[TestClass]
public class PermissionServiceTests
{
    private readonly Mock<IPermissionRepository> _permRepo = new();
    private readonly Mock<ILogger<PermissionService>> _logger = new();

    private PermissionService CreateService() => new(_permRepo.Object, _logger.Object);

    private static Permission BuildTree()
    {
        return new Permission
        {
            Id = 1, Code = "root", Type = PermissionType.Menu,
            Children =
            {
                new Permission { Id = 2, Code = "attendance", Type = PermissionType.Menu,
                    Children =
                    {
                        new Permission { Id = 3, Code = "attendance:report", Type = PermissionType.Menu },
                        new Permission { Id = 4, Code = "attendance:import", Type = PermissionType.Menu }
                    } },
                new Permission { Id = 5, Code = "erp", Type = PermissionType.Menu,
                    Children =
                    {
                        new Permission { Id = 6, Code = "erp:report", Type = PermissionType.Menu }
                    } }
            }
        };
    }

    [TestMethod]
    public async Task GetMyMenuAsync_超管_返回全部菜单()
    {
        _permRepo.Setup(r => r.GetTreeAsync()).ReturnsAsync(new[] { BuildTree() });
        var svc = CreateService();
        var menus = (await svc.GetMyMenuAsync(1, isAdmin: true)).ToList();

        menus.Should().HaveCount(1);
        menus[0].Children.Should().HaveCount(2); // attendance + erp 全保留
        menus[0].Children.SelectMany(c => c.Children).Should().HaveCount(3);
    }

    [TestMethod]
    public async Task GetMyMenuAsync_普通用户_仅保留有权限菜单及祖先链()
    {
        _permRepo.Setup(r => r.GetTreeAsync()).ReturnsAsync(new[] { BuildTree() });
        // 用户仅有 attendance:report 权限
        _permRepo.Setup(r => r.GetByUserIdAsync(5))
            .ReturnsAsync(new[] { new Permission { Code = "attendance:report" } });
        var svc = CreateService();
        var menus = (await svc.GetMyMenuAsync(5, isAdmin: false)).ToList();

        // root → attendance → attendance:report（erp 无权限且无可见子节点 → 剔除）
        menus.Should().HaveCount(1);
        var attendance = menus[0].Children.Single(c => c.Code == "attendance");
        attendance.Children.Should().ContainSingle(c => c.Code == "attendance:report");
        menus[0].Children.Should().NotContain(c => c.Code == "erp");
    }

    [TestMethod]
    public async Task GetMyMenuAsync_普通用户无任何权限_返回空()
    {
        _permRepo.Setup(r => r.GetTreeAsync()).ReturnsAsync(new[] { BuildTree() });
        _permRepo.Setup(r => r.GetByUserIdAsync(9)).ReturnsAsync(Array.Empty<Permission>());
        var svc = CreateService();
        var menus = await svc.GetMyMenuAsync(9, isAdmin: false);
        menus.Should().BeEmpty();
    }

    [TestMethod]
    public async Task GetMyMenuAsync_非菜单类型按钮_始终剔除()
    {
        var tree = new Permission
        {
            Id = 1, Code = "root", Type = PermissionType.Menu,
            Children =
            {
                new Permission { Id = 2, Code = "btn", Type = PermissionType.Button }
            }
        };
        _permRepo.Setup(r => r.GetTreeAsync()).ReturnsAsync(new[] { tree });
        var svc = CreateService();
        var menus = (await svc.GetMyMenuAsync(1, isAdmin: true)).ToList();
        // 超管也看不到按钮节点（仅菜单进菜单树）
        menus[0].Children.Should().BeEmpty();
    }
}
