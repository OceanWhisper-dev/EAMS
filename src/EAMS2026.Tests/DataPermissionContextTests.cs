using EAMS2026.Application.Services.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 数据权限统一解析服务测试（Q8 决策核心）：
/// 多角色并集、ALL 优先、无规则默认 SELF、部门树归并、CUSTOM 目标合并、部门差异化规则
/// </summary>
[TestClass]
public class DataPermissionContextTests
{
    private readonly Mock<IDataPermissionRepository> _ruleRepo = new();
    private readonly Mock<IUserRepository> _userRepo = new();
    private readonly Mock<IEmployeeRepository> _empRepo = new();
    private readonly Mock<IDepartmentRepository> _deptRepo = new();

    private DataPermissionContext CreateContext() =>
        new(_ruleRepo.Object, _userRepo.Object, _empRepo.Object, _deptRepo.Object);

    private static User BuildUser(long employeeId = 5, params long[] roleIds)
    {
        return new User
        {
            Id = 1,
            EmployeeId = employeeId,
            Roles = roleIds.Select(id => new Role { Id = id }).ToList()
        };
    }

    private static DataPermissionRule Rule(DataScope scope, string? targetType = null, List<string>? targetIds = null)
    {
        return new DataPermissionRule { DataScope = scope, TargetType = targetType, TargetIds = targetIds?.ToArray() };
    }

    /// <summary>设置角色规则桩（新方法：返回适用规则数组，含全局与部门规则）</summary>
    private void SetupRules(long roleId, string module, params DataPermissionRule[] rules)
    {
        _ruleRepo.Setup(r => r.GetByRoleModuleAndDeptAsync(roleId, module, It.IsAny<long?>()))
            .ReturnsAsync(rules);
    }

    [TestMethod]
    public async Task ResolveAsync_无任何规则_默认SELF()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1, 2));
        SetupRules(1, "attendance");
        SetupRules(2, "attendance");
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 10 });

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.Scope.Should().Be(DataScope.SELF);
        result.IsAll.Should().BeFalse();
        result.UserEmployeeId.Should().Be(5);
        result.UserDepartmentId.Should().Be(10);
        result.EmployeeIds.Should().Contain(5);
    }

    [TestMethod]
    public async Task ResolveAsync_任一角色ALL_立即返回ALL()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1, 2));
        SetupRules(1, "attendance", Rule(DataScope.DEPARTMENT));
        SetupRules(2, "attendance", Rule(DataScope.ALL));

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.Scope.Should().Be(DataScope.ALL);
        result.IsAll.Should().BeTrue();
        result.DepartmentIds.Should().BeNull();
    }

    [TestMethod]
    public async Task ResolveAsync_含super_admin角色_直接放行ALL()
    {
        // Q-DENY 修复回归测试：super_admin 在数据权限层直接放行 ALL，
        // 即使该角色在模块（如 vouch_modify 白名单模块）无任何规则——
        // 曾导致 super_admin（028，部门为空）被解析为 DENY → 哨兵过滤 → 查询 0 条。
        // 构造角色：1=super_admin、2=无规则角色
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(new User
        {
            Id = 1,
            EmployeeId = 5,
            Roles = new[]
            {
                new Role { Id = 1, Code = "super_admin" },
                new Role { Id = 2 }
            }
        });
        // super_admin 分支短路，不查询任何规则；此处不 Setup 规则桩以验证确实未走规则解析
        var result = await CreateContext().ResolveAsync(1, "vouch_modify");

        result.Scope.Should().Be(DataScope.ALL);
        result.IsAll.Should().BeTrue();
        result.UserEmployeeId.Should().Be(5);
        // 不触发规则仓储调用（短路）
        _ruleRepo.Verify(r => r.GetByRoleModuleAndDeptAsync(It.IsAny<long>(), It.IsAny<string>(), It.IsAny<long?>()), Times.Never);
    }

    [TestMethod]
    public async Task ResolveAsync_DEPARTMENT_按用户部门过滤()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "attendance", Rule(DataScope.DEPARTMENT));
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 10 });

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.Scope.Should().Be(DataScope.DEPARTMENT);
        result.DepartmentIds.Should().Equal(10);
    }

    [TestMethod]
    public async Task ResolveAsync_DEPT_AND_CHILDREN_递归归并子部门()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "attendance", Rule(DataScope.DEPT_AND_CHILDREN));
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 10 });
        _deptRepo.Setup(r => r.GetChildrenAsync(10)).ReturnsAsync(new[]
        {
            new Department { Id = 11 },
            new Department { Id = 12 }
        });
        _deptRepo.Setup(r => r.GetChildrenAsync(11)).ReturnsAsync(new[] { new Department { Id = 111 } });
        _deptRepo.Setup(r => r.GetChildrenAsync(12)).ReturnsAsync(Array.Empty<Department>());
        _deptRepo.Setup(r => r.GetChildrenAsync(111)).ReturnsAsync(Array.Empty<Department>());

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.DepartmentIds.Should().BeEquivalentTo(new long[] { 10, 11, 12, 111 });
    }

    [TestMethod]
    public async Task ResolveAsync_CUSTOM部门_合并目标()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "attendance",
            Rule(DataScope.CUSTOM, "department", new List<string> { "20", "30" }));

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.Scope.Should().Be(DataScope.DEPARTMENT); // 并集后按部门集合过滤
        result.DepartmentIds.Should().BeEquivalentTo(new long[] { 20, 30 });
    }

    [TestMethod]
    public async Task ResolveAsync_CUSTOM销售员_合并编码()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "erp_report",
            Rule(DataScope.CUSTOM, "salesperson", new List<string> { "SP001", "SP002" }));

        var result = await CreateContext().ResolveAsync(1, "erp_report");

        result.Scope.Should().Be(DataScope.CUSTOM);
        result.SalespersonCodes.Should().BeEquivalentTo(new[] { "SP001", "SP002" });
    }

    [TestMethod]
    public async Task ResolveAsync_多角色部门并集_合并去重()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1, 2));
        SetupRules(1, "attendance",
            Rule(DataScope.CUSTOM, "department", new List<string> { "20" }));
        SetupRules(2, "attendance",
            Rule(DataScope.CUSTOM, "department", new List<string> { "20", "30" }));
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 10 });

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.DepartmentIds.Should().BeEquivalentTo(new long[] { 20, 30 });
    }

    [TestMethod]
    public async Task ResolveAsync_同角色全局与部门规则_取并集()
    {
        // 部门差异化（方案 B）：employee 全局=ALL（其它部门员工）+ 销售部(6)=SELF（业务员）
        // 销售部用户命中部门规则 SELF；非销售部用户命中全局规则 ALL
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        // 仓储按用户部门过滤返回适用规则（生产 SQL 行为：全局 OR 用户部门）
        _ruleRepo.Setup(r => r.GetByRoleModuleAndDeptAsync(1, "signform", 6))
            .ReturnsAsync(new[] { new DataPermissionRule { DataScope = DataScope.SELF, DepartmentId = 6 } });
        _ruleRepo.Setup(r => r.GetByRoleModuleAndDeptAsync(1, "signform", 4))
            .ReturnsAsync(new[] { Rule(DataScope.ALL) });

        // 销售部(6)用户 → 命中部门 SELF
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 6 });
        var salesResult = await CreateContext().ResolveAsync(1, "signform");
        salesResult.IsAll.Should().BeFalse();
        salesResult.EmployeeIds.Should().Contain(5);

        // 非销售部(4)用户 → 命中全局 ALL
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 4 });
        var otherResult = await CreateContext().ResolveAsync(1, "signform");
        otherResult.IsAll.Should().BeTrue();
    }

    [TestMethod]
    public async Task ResolveAsync_用户不存在_默认SELF()
    {
        _userRepo.Setup(r => r.GetWithRolesAsync(99)).ReturnsAsync((User?)null);
        var result = await CreateContext().ResolveAsync(99, "attendance");
        result.Scope.Should().Be(DataScope.SELF);
        result.IsAll.Should().BeFalse();
    }

    [TestMethod]
    public async Task ResolveAsync_白名单模块无规则_默认DENY()
    {
        // Q7A：vouch_modify 无规则 → DENY（其它部门员工不能查看/操作单据）
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "vouch_modify");
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 4 });

        var result = await CreateContext().ResolveAsync(1, "vouch_modify");

        result.Scope.Should().Be(DataScope.DENY);
        result.IsDenied.Should().BeTrue();
        result.IsAll.Should().BeFalse();
    }

    [TestMethod]
    public async Task ResolveAsync_白名单模块命中部门规则_不触发DENY()
    {
        // 商务部(5)用户命中 vouch_modify ALL 规则 → 正常 ALL，不走 DENY
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        _ruleRepo.Setup(r => r.GetByRoleModuleAndDeptAsync(1, "vouch_modify", 5))
            .ReturnsAsync(new[] { Rule(DataScope.ALL) });
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 5 });

        var result = await CreateContext().ResolveAsync(1, "vouch_modify");

        result.IsAll.Should().BeTrue();
        result.IsDenied.Should().BeFalse();
    }

    [TestMethod]
    public async Task ResolveAsync_非白名单模块无规则_仍默认SELF()
    {
        // 回归：考勤等其它模块无规则 → 仍 SELF（不受 DENY 白名单影响）
        _userRepo.Setup(r => r.GetWithRolesAsync(1)).ReturnsAsync(BuildUser(5, 1));
        SetupRules(1, "attendance");
        _empRepo.Setup(r => r.GetByIdAsync(5)).ReturnsAsync(new Employee { Id = 5, DepartmentId = 4 });

        var result = await CreateContext().ResolveAsync(1, "attendance");

        result.Scope.Should().Be(DataScope.SELF);
        result.IsDenied.Should().BeFalse();
    }
}
