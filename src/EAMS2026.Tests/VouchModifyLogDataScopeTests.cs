using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.Erp;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.Entities.Erp;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 单据修改日志数据权限回归测试：
/// employee 角色的 vouch_log 规则（SELF）经 DataPermissionContext 解析后返回的是
/// Scope=CUSTOM + EmployeeIds=[本人]，而非 Scope=SELF（086 泄露其它操作员日志的根因）。
/// 服务层必须对"非 ALL"一律强制 operatorId=userId，仅查询本人日志。
/// </summary>
[TestClass]
public class VouchModifyLogDataScopeTests
{
    private readonly Mock<IVouchModifyRepository> _vouchRepo = new();
    private readonly Mock<IVouchModifyLogRepository> _logRepo = new();
    private readonly Mock<IDataPermissionContext> _dpContext = new();
    private readonly Mock<ISalespersonInfoProvider> _spProvider = new();
    private readonly Mock<ILogger<VouchModifyService>> _logger = new();

    private VouchModifyService CreateService() =>
        new(_vouchRepo.Object, _logRepo.Object, _dpContext.Object, _spProvider.Object, _logger.Object);

    /// <summary>模拟 employee 角色命中 SELF 规则后的真实解析结果（CUSTOM + 本人 EmployeeIds）</summary>
    private static DataPermissionResult SelfRuleAsCustom(long userId) => new()
    {
        Scope = DataScope.CUSTOM,
        UserEmployeeId = userId,
        EmployeeIds = new List<long> { userId }
    };

    [TestMethod]
    public async Task QueryLogsAsync_受限范围CUSTOM_强制仅查询本人日志()
    {
        // 086（userId=21）命中 employee 角色 SELF 规则 → Context 返回 CUSTOM + EmployeeIds=[21]
        _dpContext.Setup(c => c.ResolveAsync(21, "vouch_log")).ReturnsAsync(SelfRuleAsCustom(21));
        _logRepo.Setup(r => r.QueryAsync(It.IsAny<string?>(), It.IsAny<long?>(), It.IsAny<DateTime?>(), It.IsAny<DateTime?>(),
                It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()))
            .ReturnsAsync(new PagedResult<VouchModifyLog>(Array.Empty<VouchModifyLog>(), 0, 1, 20));

        var svc = CreateService();
        await svc.QueryLogsAsync(null, null, null, null, null, null, null, null, 1, 20, userId: 21);

        // 即使前端未传 operatorId（或传了别人的），也必须被强制为本人的 userId
        _logRepo.Verify(r => r.QueryAsync(It.IsAny<string?>(), 21,
            It.IsAny<DateTime?>(), It.IsAny<DateTime?>(), It.IsAny<string?>(), It.IsAny<string?>(),
            It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()), Times.Once);
    }

    [TestMethod]
    public async Task QueryLogsAsync_受限范围CUSTOM_前端传他人操作人ID也被覆盖()
    {
        // 用户尝试用"操作人"筛选其它操作员（如 23），仍应只看本人日志
        _dpContext.Setup(c => c.ResolveAsync(21, "vouch_log")).ReturnsAsync(SelfRuleAsCustom(21));
        _logRepo.Setup(r => r.QueryAsync(It.IsAny<string?>(), It.IsAny<long?>(), It.IsAny<DateTime?>(), It.IsAny<DateTime?>(),
                It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()))
            .ReturnsAsync(new PagedResult<VouchModifyLog>(Array.Empty<VouchModifyLog>(), 0, 1, 20));

        var svc = CreateService();
        await svc.QueryLogsAsync(null, operatorId: 23, null, null, null, null, null, null, 1, 20, userId: 21);

        _logRepo.Verify(r => r.QueryAsync(It.IsAny<string?>(), 21,
            It.IsAny<DateTime?>(), It.IsAny<DateTime?>(), It.IsAny<string?>(), It.IsAny<string?>(),
            It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()), Times.Once);
    }

    [TestMethod]
    public async Task QueryLogsAsync_ALL范围_透传前端操作人筛选()
    {
        // 商务主管（CommercialManager）→ ALL，可按操作人筛选查看全部日志
        _dpContext.Setup(c => c.ResolveAsync(15, "vouch_log"))
            .ReturnsAsync(new DataPermissionResult { Scope = DataScope.ALL });
        _logRepo.Setup(r => r.QueryAsync(It.IsAny<string?>(), It.IsAny<long?>(), It.IsAny<DateTime?>(), It.IsAny<DateTime?>(),
                It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()))
            .ReturnsAsync(new PagedResult<VouchModifyLog>(Array.Empty<VouchModifyLog>(), 0, 1, 20));

        var svc = CreateService();
        await svc.QueryLogsAsync(null, operatorId: 23, null, null, null, null, null, null, 1, 20, userId: 15);

        // ALL 不强制覆盖，前端筛选的操作人透传
        _logRepo.Verify(r => r.QueryAsync(It.IsAny<string?>(), 23,
            It.IsAny<DateTime?>(), It.IsAny<DateTime?>(), It.IsAny<string?>(), It.IsAny<string?>(),
            It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()), Times.Once);
    }

    [TestMethod]
    public async Task QueryLogsAsync_DENY范围_返回空结果且不查库()
    {
        // 其它部门员工无规则 → Context 白名单默认 DENY → 空结果，且不应触发任何日志查询
        _dpContext.Setup(c => c.ResolveAsync(99, "vouch_log"))
            .ReturnsAsync(new DataPermissionResult { Scope = DataScope.DENY });

        var svc = CreateService();
        var result = await svc.QueryLogsAsync(null, null, null, null, null, null, null, null, 1, 20, userId: 99);

        result.Items.Should().BeEmpty();
        result.Total.Should().Be(0);
        _logRepo.Verify(r => r.QueryAsync(It.IsAny<string?>(), It.IsAny<long?>(), It.IsAny<DateTime?>(), It.IsAny<DateTime?>(),
            It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<string?>(), It.IsAny<int>(), It.IsAny<int>()),
            Times.Never);
    }
}
