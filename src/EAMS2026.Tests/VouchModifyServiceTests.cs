using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.Entities.Erp;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

[TestClass]
public class VouchModifyServiceTests
{
    private readonly Mock<IVouchModifyRepository> _vouchRepo = new();
    private readonly Mock<IVouchModifyLogRepository> _logRepo = new();
    private readonly Mock<IDataPermissionContext> _dpContext = new();
    private readonly Mock<ISalespersonInfoProvider> _spProvider = new();
    private readonly Mock<ILogger<VouchModifyService>> _logger = new();

    private VouchModifyService CreateService() =>
        new(_vouchRepo.Object, _logRepo.Object, _dpContext.Object, _spProvider.Object, _logger.Object);

    private static DataPermissionResult Result(DataScope scope, long[]? deptIds = null, long[]? empIds = null, string[]? codes = null)
        => new()
        {
            Scope = scope,
            DepartmentIds = deptIds?.ToList(),
            EmployeeIds = empIds?.ToList(),
            SalespersonCodes = codes?.ToList()
        };

    [TestMethod]
    public async Task GetDispatchByCodeAsync_找到_返回单据()
    {
        _vouchRepo.Setup(r => r.GetDispatchByCodeAsync("DL2026-001"))
            .ReturnsAsync(new DispatchDto { Dlid = 1, CDLCode = "DL2026-001", DlCusName = "测试客户" });

        var svc = CreateService();
        var result = await svc.GetDispatchByCodeAsync("DL2026-001");
        result.Should().NotBeNull();
        result!.CDLCode.Should().Be("DL2026-001");
    }

    [TestMethod]
    public async Task GetDispatchByCodeAsync_未找到_返回null()
    {
        _vouchRepo.Setup(r => r.GetDispatchByCodeAsync("NOPE")).ReturnsAsync((DispatchDto?)null);
        var svc = CreateService();
        var result = await svc.GetDispatchByCodeAsync("NOPE");
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task HasVerifiedDispatchesAsync_有已验证_返回true()
    {
        _vouchRepo.Setup(r => r.HasVerifiedDispatchesAsync(5)).ReturnsAsync(true);
        var svc = CreateService();
        var result = await svc.HasVerifiedDispatchesAsync(5);
        result.Should().BeTrue();
    }
}