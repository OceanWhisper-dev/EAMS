using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.Oa;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 签呈服务测试：模板校验、草稿状态保护、审批状态流转
/// </summary>
[TestClass]
public class SignFormServiceTests
{
    private readonly Mock<ISignFormRepository> _formRepo = new();
    private readonly Mock<ISignFormTemplateRepository> _templateRepo = new();
    private readonly Mock<ISignFormFlowRepository> _flowRepo = new();
    private readonly Mock<ISignFormErpLinkRepository> _erpLinkRepo = new();
    private readonly Mock<IUserRepository> _userRepo = new();
    private readonly Mock<IEmployeeRepository> _employeeRepo = new();
    private readonly Mock<IDataPermissionContext> _dpContext = new();
    private readonly Mock<ISalespersonInfoProvider> _spProvider = new();
    private readonly Mock<ILogger<SignFormService>> _logger = new();

    private SignFormService CreateService() =>
        new(_formRepo.Object, _templateRepo.Object, _flowRepo.Object, _erpLinkRepo.Object,
            _userRepo.Object, _employeeRepo.Object, _dpContext.Object, _spProvider.Object, _logger.Object);

    // ===== CreateAsync：模板校验 =====

    [TestMethod]
    public async Task CreateAsync_模板不存在_返回失败()
    {
        _templateRepo.Setup(r => r.GetByTemplateCodeAsync("nope")).ReturnsAsync((SignFormTemplate?)null);
        var svc = CreateService();
        var (success, message, _) = await svc.CreateAsync(new SignFormCreateRequest { TemplateCode = "nope" }, 1, "甲");
        success.Should().BeFalse();
        message.Should().Contain("模板");
    }

    [TestMethod]
    public async Task CreateAsync_模板已禁用_返回失败()
    {
        _templateRepo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic", IsEnabled = false });
        var svc = CreateService();
        var (success, message, _) = await svc.CreateAsync(new SignFormCreateRequest { TemplateCode = "basic" }, 1, "甲");
        success.Should().BeFalse();
        message.Should().Contain("禁用");
    }

    [TestMethod]
    public async Task CreateAsync_成功_草稿状态且从contentData提取日期()
    {
        _templateRepo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic", IsEnabled = true });
        _formRepo.Setup(r => r.GenerateFormNoAsync()).ReturnsAsync("SDZC2026080001");
        _formRepo.Setup(r => r.GenerateCompanyCodeAsync(It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>()))
            .ReturnsAsync("COMP-001");
        _formRepo.Setup(r => r.AddAsync(It.IsAny<SignForm>())).ReturnsAsync(10L);
        // GetDetailAsync 会加载审批流与 ERP 关联，mock 返回空集合
        _flowRepo.Setup(r => r.GetBySignFormIdAsync(It.IsAny<long>())).ReturnsAsync(new List<SignFormFlow>());
        _erpLinkRepo.Setup(r => r.GetBySignFormIdAsync(It.IsAny<long>())).ReturnsAsync(new List<SignFormErpLink>());
        _formRepo.Setup(r => r.GetByIdAsync(10)).ReturnsAsync(new SignForm { Id = 10, Status = "Draft" });

        var svc = CreateService();
        var (success, _, data) = await svc.CreateAsync(new SignFormCreateRequest
        {
            TemplateCode = "basic",
            Title = "采购申请",
            ContentData = """{"customerRegion":"济南","date":"2026-08-14"}"""
        }, userId: 1, userName: "甲");

        success.Should().BeTrue();
        _formRepo.Verify(r => r.AddAsync(It.Is<SignForm>(f =>
            f.Status == "Draft" &&
            f.FormNo == "SDZC2026080001" &&
            f.ProposerId == 1 &&
            f.FormDate == new DateOnly(2026, 8, 14))), Times.Once);
        data.Should().NotBeNull();
    }

    [TestMethod]
    public async Task CreateAsync_无attender_默认未知()
    {
        _templateRepo.Setup(r => r.GetByTemplateCodeAsync("basic"))
            .ReturnsAsync(new SignFormTemplate { TemplateCode = "basic", IsEnabled = true });
        _formRepo.Setup(r => r.AddAsync(It.IsAny<SignForm>())).ReturnsAsync(1L);
        _flowRepo.Setup(r => r.GetBySignFormIdAsync(It.IsAny<long>())).ReturnsAsync(new List<SignFormFlow>());
        _erpLinkRepo.Setup(r => r.GetBySignFormIdAsync(It.IsAny<long>())).ReturnsAsync(new List<SignFormErpLink>());
        _formRepo.Setup(r => r.GetByIdAsync(1)).ReturnsAsync(new SignForm { Id = 1 });

        var svc = CreateService();
        var (_, _, _) = await svc.CreateAsync(new SignFormCreateRequest { TemplateCode = "basic" }, 1, "甲");

        _formRepo.Verify(r => r.AddAsync(It.Is<SignForm>(f => f.Attender == "未知")), Times.Once);
    }

    // ===== UpdateAsync/DeleteAsync：草稿状态保护 =====

    [TestMethod]
    public async Task UpdateAsync_非草稿_拒绝编辑()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Pending" });
        var svc = CreateService();
        var (success, message) = await svc.UpdateAsync(5, new SignFormUpdateRequest(), 1, "甲");
        success.Should().BeFalse();
        message.Should().Contain("草稿");
    }

    [TestMethod]
    public async Task UpdateAsync_草稿_允许编辑()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Draft", CreatedBy = 1 });
        _userRepo.Setup(r => r.GetUserRolesAsync(1)).ReturnsAsync(new List<Role>());
        var svc = CreateService();
        var (success, _) = await svc.UpdateAsync(5, new SignFormUpdateRequest { Title = "新标题" }, 1, "甲");
        success.Should().BeTrue();
        _formRepo.Verify(r => r.UpdateAsync(It.Is<SignForm>(f => f.Title == "新标题")), Times.Once);
    }

    [TestMethod]
    public async Task DeleteAsync_非草稿_拒绝删除()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Approved" });
        var svc = CreateService();
        var (success, message) = await svc.DeleteAsync(5, 100);
        success.Should().BeFalse();
        message.Should().Contain("草稿");
    }

    // ===== 审批流：状态流转 =====

    [TestMethod]
    public async Task SubmitAsync_非草稿_拒绝提交()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Pending" });
        var svc = CreateService();
        var (success, message) = await svc.SubmitAsync(5, 1, "甲");
        success.Should().BeFalse();
        message.Should().Contain("草稿");
    }

    [TestMethod]
    public async Task SubmitAsync_草稿_置为待审批并记录流程()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Draft", CreatedBy = 1 });
        _userRepo.Setup(r => r.GetUserRolesAsync(1)).ReturnsAsync(new List<Role>());
        var svc = CreateService();
        var (success, _) = await svc.SubmitAsync(5, 1, "甲");
        success.Should().BeTrue();
        _formRepo.Verify(r => r.UpdateAsync(It.Is<SignForm>(f => f.Status == "Pending")), Times.Once);
        _flowRepo.Verify(r => r.AddAsync(It.Is<SignFormFlow>(f =>
            f.SignFormId == 5 && f.Action == "submit" && f.RoleType == "proposer")), Times.Once);
    }

    [TestMethod]
    public async Task ApproveAsync_非待审批_拒绝审批()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Draft" });
        var svc = CreateService();
        var (success, message) = await svc.ApproveAsync(5, new SignFormApproveRequest(), 2, "乙");
        success.Should().BeFalse();
        message.Should().Contain("待审批");
    }

    [TestMethod]
    public async Task ApproveAsync_待审批_置为已审批并记录审批人()
    {
        _formRepo.Setup(r => r.GetByIdAsync(5))
            .ReturnsAsync(new SignForm { Id = 5, Status = "Pending" });
        var svc = CreateService();
        var (success, _) = await svc.ApproveAsync(5, new SignFormApproveRequest { Signatory = "王五" }, 2, "乙");
        success.Should().BeTrue();
        _formRepo.Verify(r => r.UpdateAsync(It.Is<SignForm>(f =>
            f.Status == "Approved" && f.ApprovedBy == "王五" && f.ApprovedAt.HasValue)), Times.Once);
    }

    // ===== 数据权限（管理员可配置，走 DataPermissionContext；目标 → attender 姓名集合） =====

    /// <summary>设置 QueryAsync 桩返回空结果；通过 Invocations 捕获 attenderNames（避免 ReturnsAsync 16 参数 Func 重载限制）</summary>
    private Func<string[]?> CaptureAttenderNames()
    {
        _formRepo.Setup(r => r.QueryAsync(
                It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<long?>(),
                It.IsAny<string?>(), It.IsAny<DateTime?>(), It.IsAny<DateTime?>(),
                It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(),
                It.IsAny<int>(), It.IsAny<int>(), It.IsAny<string?>(), It.IsAny<string[]?>()))
            .ReturnsAsync(new PagedResult<SignForm>(new List<SignForm>(), 0, 1, 10));
        return () =>
        {
            var invocation = _formRepo.Invocations.LastOrDefault(i => i.Method.Name == "QueryAsync");
            return invocation?.Arguments[15] as string[];
        };
    }

    private static DataPermissionResult Result(DataScope scope, long[]? deptIds = null, long[]? empIds = null)
        => new DataPermissionResult
        {
            Scope = scope,
            DepartmentIds = deptIds?.ToList(),
            EmployeeIds = empIds?.ToList()
        };

    [TestMethod]
    public async Task QueryListAsync_SELF档_仅看本人Attender()
    {
        // SELF：Context 解析出 EmployeeIds 含本人 → attender 姓名集合 = 本人姓名
        _dpContext.Setup(c => c.ResolveAsync(1, "signform")).ReturnsAsync(Result(DataScope.SELF, empIds: new[] { 5L }));
        _employeeRepo.Setup(r => r.GetAllAsync()).ReturnsAsync(new[]
        {
            new Employee { Id = 5, Name = "张三", DepartmentId = 6 }
        });
        var getCaptured = CaptureAttenderNames();

        var svc = CreateService();
        await svc.QueryListAsync(new SignFormListQuery { Page = 1, PageSize = 10 }, userId: 1);

        getCaptured().Should().BeEquivalentTo(new[] { "张三" });
    }

    [TestMethod]
    public async Task QueryListAsync_ALL档_不过滤()
    {
        _dpContext.Setup(c => c.ResolveAsync(1, "signform")).ReturnsAsync(Result(DataScope.ALL));
        var getCaptured = CaptureAttenderNames();

        var svc = CreateService();
        await svc.QueryListAsync(new SignFormListQuery { Page = 1, PageSize = 10 }, userId: 1);

        getCaptured().Should().BeNull();
    }

    [TestMethod]
    public async Task QueryListAsync_DEPARTMENT档_按部门员工姓名过滤()
    {
        _dpContext.Setup(c => c.ResolveAsync(1, "signform")).ReturnsAsync(Result(DataScope.DEPARTMENT, deptIds: new[] { 6L }));
        // 实现采用 C1 修复口径：一次 GetAllAsync 后内存按部门过滤（替代逐部门 GetByDepartmentIdAsync）
        _employeeRepo.Setup(r => r.GetAllAsync()).ReturnsAsync(new[]
        {
            new Employee { Id = 5, Name = "张三", DepartmentId = 6 },
            new Employee { Id = 6, Name = "李四", DepartmentId = 6 },
            new Employee { Id = 7, Name = "王五", DepartmentId = 9 }
        });
        var getCaptured = CaptureAttenderNames();

        var svc = CreateService();
        await svc.QueryListAsync(new SignFormListQuery { Page = 1, PageSize = 10 }, userId: 1);

        getCaptured().Should().BeEquivalentTo(new[] { "张三", "李四" });
    }
}
