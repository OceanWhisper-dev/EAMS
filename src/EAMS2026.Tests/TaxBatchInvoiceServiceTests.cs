using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Services.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

[TestClass]
public class TaxBatchInvoiceServiceTests
{
    private readonly Mock<ITaxBatchInvoiceRepository> _repo = new();
    private readonly Mock<ITaxErpRepository> _erpRepo = new();
    private readonly Mock<ITaxBatchExcelService> _excel = new();
    private readonly Mock<ILogger<TaxBatchInvoiceService>> _logger = new();

    private TaxBatchInvoiceService CreateService() =>
        new(_repo.Object, _erpRepo.Object, _excel.Object, _logger.Object);

    private static TaxBatchDetailDto CreateDetail(string taxAutoid) => new()
    {
        TaxAutoid = taxAutoid, Idlsid = 1, Cdlcode = "DL001", Cinvcode = "IV001",
        Cinvname = "商品", Sum = 100, TaxRate = 13
    };

    [TestMethod]
    public async Task CreateBatchAsync_勾选行为空_抛异常()
    {
        var svc = CreateService();
        var act = () => svc.CreateBatchAsync(new TaxBatchCreateRequest { Items = new List<TaxBatchItemDto>() }, 1);
        await act.Should().ThrowAsync<ArgumentException>().WithMessage("*至少*流水号*");
    }

    [TestMethod]
    public async Task CreateBatchAsync_正常_返回批次ID()
    {
        _repo.Setup(r => r.CreateBatchAsync(It.IsAny<TaxBatchDto>())).ReturnsAsync(100L);
        _repo.Setup(r => r.SaveBatchDetailsAsync(100L, It.IsAny<List<TaxBatchItemDto>>())).Returns(Task.CompletedTask);

        var svc = CreateService();
        var result = await svc.CreateBatchAsync(new TaxBatchCreateRequest
        {
            Items = new List<TaxBatchItemDto> { new() { TaxAutoid = "TAX001", Idlsid = 1, Cdlcode = "DL001" } }
        }, 1);
        result.Should().Be(100L);
    }

    [TestMethod]
    public async Task GetBatchAsync_批次不存在_返回null()
    {
        _repo.Setup(r => r.GetBatchAsync(999)).ReturnsAsync((TaxBatchDto?)null);
        var svc = CreateService();
        var result = await svc.GetBatchAsync(999);
        result.Should().BeNull();
    }

    [TestMethod]
    public async Task GenerateAsync_批次不存在_抛异常()
    {
        _repo.Setup(r => r.GetBatchAsync(999)).ReturnsAsync((TaxBatchDto?)null);
        var svc = CreateService();
        var act = () => svc.GenerateAsync(999);
        await act.Should().ThrowAsync<ArgumentException>();
    }

    [TestMethod]
    public async Task GenerateAsync_批次无明细_抛异常()
    {
        _repo.Setup(r => r.GetBatchAsync(1)).ReturnsAsync(new TaxBatchDto { Details = new List<TaxBatchDetailDto>() });
        var svc = CreateService();
        var act = () => svc.GenerateAsync(1);
        await act.Should().ThrowAsync<ArgumentException>();
    }

    [TestMethod]
    public async Task GenerateAsync_抢占锁失败_抛异常()
    {
        _repo.Setup(r => r.GetBatchAsync(1)).ReturnsAsync(new TaxBatchDto
        {
            Id = 1, CheckTime = DateTime.Now,
            Details = new List<TaxBatchDetailDto> { CreateDetail("TAX001") }
        });
        _repo.Setup(r => r.TryBeginGenerateAsync(1)).ReturnsAsync(false);

        var svc = CreateService();
        var act = () => svc.GenerateAsync(1);
        await act.Should().ThrowAsync<InvalidOperationException>();
    }

    [TestMethod]
    public async Task GenerateAsync_正常_返回结果()
    {
        _repo.Setup(r => r.GetBatchAsync(1)).ReturnsAsync(new TaxBatchDto
        {
            Id = 1, CheckTime = DateTime.Now,
            Details = new List<TaxBatchDetailDto> { CreateDetail("TAX001") }
        });
        _repo.Setup(r => r.TryBeginGenerateAsync(1)).ReturnsAsync(true);
        _erpRepo.Setup(r => r.WriteCheckingLogAsync(It.IsAny<DateTime>(), It.IsAny<List<TaxBatchItemDto>>())).ReturnsAsync(true);
        _erpRepo.Setup(r => r.CallGenerateTaxInvoiceDataAsync(It.IsAny<DateTime>())).ReturnsAsync(new List<TaxBatchResultSetDto>
        {
            new() { ResultSet = 2, Rows = new List<Dictionary<string, object?>>
            { new() { ["field"] = "value" } } }
        });
        _repo.Setup(r => r.SaveBatchResultsAsync(1, It.IsAny<List<TaxBatchResultSetDto>>())).Returns(Task.CompletedTask);
        _repo.Setup(r => r.UpdateBatchStatsAsync(1, 1, 0, "GENERATED")).Returns(Task.CompletedTask);

        var svc = CreateService();
        var result = await svc.GenerateAsync(1);
        result.Should().NotBeNull();
        result.BatchId.Should().Be(1);
        result.ResultCount.Should().Be(1);
    }

    [TestMethod]
    public async Task ListBatchesAsync_正常_返回分页结果()
    {
        _repo.Setup(r => r.ListBatchesAsync(1, 10)).ReturnsAsync(new PagedResult<TaxBatchDto>(new List<TaxBatchDto>(), 0, 1, 10));
        var svc = CreateService();
        var result = await svc.ListBatchesAsync(1, 10);
        result.Should().NotBeNull();
    }
}