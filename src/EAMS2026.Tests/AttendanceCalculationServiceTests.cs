using EAMS2026.Application.Services.Attendance;
using EAMS2026.Domain.Entities.Attendance;
using EAMS2026.Domain.Interfaces.Repositories.Attendance;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 考勤计算服务测试：排班周期重置、加班费区间计算、考勤记录保存/合并
/// </summary>
[TestClass]
public class AttendanceCalculationServiceTests
{
    private readonly Mock<IAttendanceRepository> _repo = new();
    private readonly Mock<ILogger<AttendanceCalculationService>> _logger = new();

    private AttendanceCalculationService CreateService() => new(_repo.Object, _logger.Object);

    // ===== ResetSchedulePeriodAsync：排班周期重置 =====

    [TestMethod]
    public async Task ResetSchedulePeriodAsync_正常计算_取模进位()
    {
        _repo.Setup(r => r.GetEmployeeActiveSchemeAsync(It.IsAny<long>(), It.IsAny<DateTime>()))
            .ReturnsAsync(new AttendanceEmployeeRefSchemeClass { ClassId = 1 });
        _repo.Setup(r => r.GetSchemeClassByIdAsync(1))
            .ReturnsAsync(new AttendanceSchemeClass { Periods = 4, ClassPeriods = 2 });

        var svc = CreateService();
        // period = (4 + (3 - 2)) % 4 = 5 % 4 = 1
        var result = await svc.ResetSchedulePeriodAsync(1, DateTime.Today, currentPeriod: 3);
        result.Should().Be(1);
    }

    [TestMethod]
    public async Task ResetSchedulePeriodAsync_模运算为零_回落到末周期()
    {
        _repo.Setup(r => r.GetEmployeeActiveSchemeAsync(It.IsAny<long>(), It.IsAny<DateTime>()))
            .ReturnsAsync(new AttendanceEmployeeRefSchemeClass { ClassId = 1 });
        _repo.Setup(r => r.GetSchemeClassByIdAsync(1))
            .ReturnsAsync(new AttendanceSchemeClass { Periods = 4, ClassPeriods = 2 });

        var svc = CreateService();
        // period = (4 + (2 - 2)) % 4 = 0 → 回落为 4
        var result = await svc.ResetSchedulePeriodAsync(1, DateTime.Today, currentPeriod: 2);
        result.Should().Be(4);
    }

    [TestMethod]
    public async Task ResetSchedulePeriodAsync_无有效排班_返回原周期()
    {
        _repo.Setup(r => r.GetEmployeeActiveSchemeAsync(It.IsAny<long>(), It.IsAny<DateTime>()))
            .ReturnsAsync((AttendanceEmployeeRefSchemeClass?)null);
        var svc = CreateService();
        var result = await svc.ResetSchedulePeriodAsync(1, DateTime.Today, currentPeriod: 3);
        result.Should().Be(3);
    }

    // ===== ReCalculateOneDayAsync：加班费区间计算 =====

    [TestMethod]
    public async Task ReCalculateOneDayAsync_常规班次_计算上下班加班费()
    {
        var record = new AttendanceRecord
        {
            Id = 10,
            EmployeeId = 1,
            BAttTime = new TimeSpan(8, 30, 0),   // 实际打卡 8:30
            EAttTime = new TimeSpan(18, 30, 0),  // 实际打卡 18:30
            BTime = new TimeSpan(9, 0, 0),       // 排班 9:00
            ETime = new TimeSpan(17, 30, 0),     // 排班 17:30
            DayTypeId = 1,
            PlanId = 5                           // 常规班次（非 7/8/12）
        };
        _repo.Setup(r => r.GetRecordByIdAsync(10)).ReturnsAsync(record);
        _repo.Setup(r => r.GetFeeCalculatorsAsync(1)).ReturnsAsync(new[]
        {
            new AttendanceFeeCalculator { RangeA = 0, RangeB = 30, RangePrice = 10m },
            new AttendanceFeeCalculator { RangeA = 30, RangeB = 60, RangePrice = 20m }
        });

        var svc = CreateService();
        await svc.ReCalculateOneDayAsync(1, DateTime.Today, existingRecordId: 10);

        // 上班加班 = 9:00 - 8:30 = 30 分钟 → 落在 (0,30] 区间 → 10 元
        record.BOffset.Should().Be(30);
        record.BOffsetFee.Should().Be(10m);
        // 下班加班 = 18:30 - 17:30 = 60 分钟 → (30,60] 区间 → 20 元
        record.EOffset.Should().Be(60);
        record.EOffsetFee.Should().Be(20m);
        _repo.Verify(r => r.UpdateRecordAsync(record), Times.Once);
        _repo.Verify(r => r.UpdateEventFeeByRecordIdAsync(10, true, 10m), Times.Once);
        _repo.Verify(r => r.UpdateEventFeeByRecordIdAsync(10, false, 20m), Times.Once);
    }

    [TestMethod]
    public async Task ReCalculateOneDayAsync_计划7类型_只算总时长加班()
    {
        var record = new AttendanceRecord
        {
            Id = 11,
            EmployeeId = 1,
            BAttTime = new TimeSpan(8, 0, 0),
            EAttTime = new TimeSpan(20, 0, 0),
            BTime = new TimeSpan(8, 0, 0),
            ETime = new TimeSpan(17, 0, 0),
            DayTypeId = 1,
            PlanId = 7   // 特殊类型：上班加班恒为 0，下班加班 = 总时长
        };
        _repo.Setup(r => r.GetRecordByIdAsync(11)).ReturnsAsync(record);
        _repo.Setup(r => r.GetFeeCalculatorsAsync(1)).ReturnsAsync(Array.Empty<AttendanceFeeCalculator>());

        var svc = CreateService();
        await svc.ReCalculateOneDayAsync(1, DateTime.Today, existingRecordId: 11);

        record.BOffset.Should().Be(0);
        record.EOffset.Should().Be(720); // 12 小时 = 720 分钟
    }

    [TestMethod]
    public async Task ReCalculateOneDayAsync_记录不存在_不执行更新()
    {
        _repo.Setup(r => r.GetRecordByIdAsync(99)).ReturnsAsync((AttendanceRecord?)null);
        var svc = CreateService();
        await svc.ReCalculateOneDayAsync(1, DateTime.Today, existingRecordId: 99);
        _repo.Verify(r => r.UpdateRecordAsync(It.IsAny<AttendanceRecord>()), Times.Never);
    }

    // ===== SaveAttendanceRecordAsync：保存/合并打卡时间 =====

    [TestMethod]
    public async Task SaveAttendanceRecordAsync_无记录_新建()
    {
        _repo.Setup(r => r.GetRecordByEmployeeAndDateAsync(It.IsAny<long>(), It.IsAny<DateTime>()))
            .ReturnsAsync((AttendanceRecord?)null);
        _repo.Setup(r => r.AddRecordAsync(It.IsAny<AttendanceRecord>())).ReturnsAsync(5L);

        var svc = CreateService();
        var id = await svc.SaveAttendanceRecordAsync(1, DateTime.Today, new TimeSpan(8, 30, 0), new TimeSpan(18, 0, 0), operatorId: 3);

        id.Should().Be(5);
        _repo.Verify(r => r.AddRecordAsync(It.Is<AttendanceRecord>(rec =>
            rec.SDate == DateOnly.FromDateTime(DateTime.Today) &&
            rec.BAttTime == new TimeSpan(8, 30, 0) &&
            rec.EAttTime == new TimeSpan(18, 0, 0) &&
            rec.CreatedBy == 3)), Times.Once);
    }

    [TestMethod]
    public async Task SaveAttendanceRecordAsync_已有记录_合并更早更晚打卡()
    {
        var existing = new AttendanceRecord
        {
            Id = 5,
            EmployeeId = 1,
            BAttTime = new TimeSpan(9, 0, 0),
            EAttTime = new TimeSpan(17, 0, 0)
        };
        _repo.Setup(r => r.GetRecordByEmployeeAndDateAsync(1, DateTime.Today)).ReturnsAsync(existing);

        var svc = CreateService();
        // 新打卡更早开始、更晚结束 → 合并更新
        var id = await svc.SaveAttendanceRecordAsync(1, DateTime.Today, new TimeSpan(8, 30, 0), new TimeSpan(18, 0, 0), operatorId: 3);

        id.Should().Be(5);
        existing.BAttTime.Should().Be(new TimeSpan(8, 30, 0));
        existing.EAttTime.Should().Be(new TimeSpan(18, 0, 0));
        _repo.Verify(r => r.UpdateRecordAsync(existing), Times.Once);
    }
}
