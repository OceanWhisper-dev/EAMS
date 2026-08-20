using EAMS2026.Infrastructure.Services.Erp;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

[TestClass]
public class TaxExcelImportServiceTests
{
    private readonly Mock<ILogger<TaxExcelImportService>> _logger = new();

    private TaxExcelImportService CreateService() => new(_logger.Object);

    [TestMethod]
    public void GetInvoices_Null数组_抛异常()
    {
        var svc = CreateService();
        var act = () => svc.GetInvoices(null!);
        act.Should().Throw<ArgumentException>().WithMessage("*不是有效的 xlsx*");
    }

    [TestMethod]
    public void GetInvoices_空数组_抛异常()
    {
        var svc = CreateService();
        var act = () => svc.GetInvoices(Array.Empty<byte>());
        act.Should().Throw<ArgumentException>().WithMessage("*不是有效的 xlsx*");
    }

    [TestMethod]
    public void GetInvoices_非ZIP魔数_抛异常()
    {
        // 非 ZIP 魔数（PK\x03\x04）：开头 4 字节全零
        var svc = CreateService();
        var act = () => svc.GetInvoices(new byte[] { 0x00, 0x00, 0x00, 0x00, 0x01, 0x02 });
        act.Should().Throw<ArgumentException>().WithMessage("*不是有效的 xlsx*");
    }

    [TestMethod]
    public void GetInvoices_长度小于4_抛异常()
    {
        var svc = CreateService();
        var act = () => svc.GetInvoices(new byte[] { 0x50 });
        act.Should().Throw<ArgumentException>().WithMessage("*不是有效的 xlsx*");
    }
}