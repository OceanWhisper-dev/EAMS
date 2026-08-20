using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.Erp;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 税票数据权限测试（推翻 Q11A，管理员可配置，走 DataPermissionContext，模块标识 tax_invoice）：
/// ALL → 全部（含未核销）；非 ALL → 强制已核销 + 目标（部门/员工/销售员）→ 业务员姓名集合过滤
/// </summary>
[TestClass]
public class TaxInvoiceServiceTests
{
    private readonly Mock<ITaxInvoiceRepository> _taxRepo = new();
    private readonly Mock<ITaxErpRepository> _erpRepo = new();
    private readonly Mock<ITaxExcelImportService> _excelService = new();
    private readonly Mock<IDataPermissionContext> _dpContext = new();
    private readonly Mock<ISalespersonInfoProvider> _spProvider = new();
    private readonly Mock<ILogger<TaxInvoiceService>> _logger = new();

    private TaxInvoiceService CreateService() =>
        new(_taxRepo.Object, _erpRepo.Object, _excelService.Object,
            _dpContext.Object, _spProvider.Object, _logger.Object);

    private static DataPermissionResult Result(DataScope scope, long[]? deptIds = null, long[]? empIds = null, string[]? salespersonCodes = null)
        => new DataPermissionResult
        {
            Scope = scope,
            DepartmentIds = deptIds?.ToList(),
            EmployeeIds = empIds?.ToList(),
            SalespersonCodes = salespersonCodes?.ToList()
        };

    /// <summary>设置 QueryInvoicesAsync 桩返回空结果并捕获最终 param</summary>
    private Func<TaxQueryParam> CaptureQueryParam()
    {
        TaxQueryParam? captured = null;
        _taxRepo.Setup(r => r.QueryInvoicesAsync(It.IsAny<TaxQueryParam>()))
            .ReturnsAsync((TaxQueryParam p) =>
            {
                captured = p;
                return new PagedResult<TaxInvoiceViewRow>(new List<TaxInvoiceViewRow>(), 0, p.Page, p.PageSize);
            });
        return () => captured!;
    }

    [TestMethod]
    public async Task QueryInvoicesAsync_ALL档_不加限制()
    {
        // ALL：全部税票（含未核销），Verified 保持用户传入值、无业务员限制
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.ALL));
        var getParam = CaptureQueryParam();

        var svc = CreateService();
        await svc.QueryInvoicesAsync(new TaxQueryParam { Page = 1, PageSize = 10 }, userId: 1);

        getParam().Verified.Should().BeNull();
        getParam().SalespersonNames.Should().BeNull();
    }

    [TestMethod]
    public async Task QueryInvoicesAsync_SELF档_强制已核销且限本人销售员()
    {
        // SELF：EmployeeIds 含本人 → 映射销售员姓名 → 过滤
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.SELF, empIds: new[] { 5L }));
        _spProvider.Setup(p => p.GetSalespersonNamesByEmployeeIdsAsync(new[] { 5L }))
            .ReturnsAsync(new Dictionary<long, string> { [5L] = "张三" });
        var getParam = CaptureQueryParam();

        var svc = CreateService();
        await svc.QueryInvoicesAsync(new TaxQueryParam { Page = 1, PageSize = 10 }, userId: 1);

        getParam().Verified.Should().BeTrue();
        getParam().SalespersonNames.Should().BeEquivalentTo(new[] { "张三" });
    }

    [TestMethod]
    public async Task QueryInvoicesAsync_DEPARTMENT档_按部门销售员姓名过滤()
    {
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.DEPARTMENT, deptIds: new[] { 6L }));
        _spProvider.Setup(p => p.GetSalespersonNamesByDepartmentIdsAsync(new[] { 6L }))
            .ReturnsAsync(new List<string> { "张三", "李四" });
        var getParam = CaptureQueryParam();

        var svc = CreateService();
        await svc.QueryInvoicesAsync(new TaxQueryParam { Page = 1, PageSize = 10 }, userId: 1);

        getParam().Verified.Should().BeTrue();
        getParam().SalespersonNames.Should().BeEquivalentTo(new[] { "张三", "李四" });
    }

    [TestMethod]
    public async Task QueryInvoicesAsync_CUSTOM销售员档_按销售员姓名过滤()
    {
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice"))
            .ReturnsAsync(Result(DataScope.CUSTOM, salespersonCodes: new[] { "SP001" }));
        _spProvider.Setup(p => p.GetSalespersonNamesByCodesAsync(new[] { "SP001" }))
            .ReturnsAsync(new Dictionary<string, string> { ["SP001"] = "张三" });
        var getParam = CaptureQueryParam();

        var svc = CreateService();
        await svc.QueryInvoicesAsync(new TaxQueryParam { Page = 1, PageSize = 10 }, userId: 1);

        getParam().Verified.Should().BeTrue();
        getParam().SalespersonNames.Should().BeEquivalentTo(new[] { "张三" });
    }

    [TestMethod]
    public async Task QueryInvoicesAsync_无可视业务员_空结果哨兵()
    {
        // SELF 但员工未映射销售员 → 姓名集合为空 → 哨兵值保证空结果
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.SELF, empIds: new[] { 5L }));
        _spProvider.Setup(p => p.GetSalespersonNamesByEmployeeIdsAsync(new[] { 5L }))
            .ReturnsAsync(new Dictionary<long, string>());
        var getParam = CaptureQueryParam();

        var svc = CreateService();
        await svc.QueryInvoicesAsync(new TaxQueryParam { Page = 1, PageSize = 10 }, userId: 1);

        getParam().Verified.Should().BeTrue();
        getParam().SalespersonNames.Should().BeEquivalentTo(new[] { "__NO_SALESPERSON__" });
    }

    // ===== CR-10：按 id 查询同样受数据权限约束 =====

    [TestMethod]
    public async Task GetTaxInvoiceAsync_ALL档_放行()
    {
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.ALL));
        _taxRepo.Setup(r => r.GetMainAsync(7)).ReturnsAsync(new TaxBillMain());
        _taxRepo.Setup(r => r.GetDetailsAsync(7)).ReturnsAsync(new List<TaxBillDetail>());
        _taxRepo.Setup(r => r.GetTaxRefErpsAsync(7)).ReturnsAsync(new List<TaxRefErp>());

        var svc = CreateService();
        var detail = await svc.GetTaxInvoiceAsync(7, userId: 1);
        detail.Should().NotBeNull();
    }

    [TestMethod]
    public async Task GetTaxInvoiceAsync_SELF档_本人业务员放行()
    {
        // SELF：该税票关联业务员"张销售"在可见集合内 → 放行
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.SELF, empIds: new[] { 9L }));
        _spProvider.Setup(p => p.GetSalespersonNamesByEmployeeIdsAsync(new[] { 9L }))
            .ReturnsAsync(new Dictionary<long, string> { [9L] = "张销售" });
        _taxRepo.Setup(r => r.GetRefErpSalespersonNamesAsync(7))
            .ReturnsAsync(new HashSet<string> { "张销售" });
        _taxRepo.Setup(r => r.GetMainAsync(7)).ReturnsAsync(new TaxBillMain());
        _taxRepo.Setup(r => r.GetDetailsAsync(7)).ReturnsAsync(new List<TaxBillDetail>());
        _taxRepo.Setup(r => r.GetTaxRefErpsAsync(7)).ReturnsAsync(new List<TaxRefErp>());

        var svc = CreateService();
        var detail = await svc.GetTaxInvoiceAsync(7, userId: 1);
        detail.Should().NotBeNull();
    }

    [TestMethod]
    public async Task GetTaxInvoiceAsync_SELF档_他人业务员拒绝()
    {
        // SELF：该税票关联业务员"李销售"不在可见集合内 → 拒绝
        _dpContext.Setup(c => c.ResolveAsync(1, "tax_invoice")).ReturnsAsync(Result(DataScope.SELF, empIds: new[] { 9L }));
        _spProvider.Setup(p => p.GetSalespersonNamesByEmployeeIdsAsync(new[] { 9L }))
            .ReturnsAsync(new Dictionary<long, string> { [9L] = "张销售" });
        _taxRepo.Setup(r => r.GetRefErpSalespersonNamesAsync(7))
            .ReturnsAsync(new HashSet<string> { "李销售" });

        var svc = CreateService();
        Func<Task> act = () => svc.GetTaxInvoiceAsync(7, userId: 1);
        await act.Should().ThrowAsync<UnauthorizedAccessException>();
    }
}
