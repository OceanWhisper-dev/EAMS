using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;
using Microsoft.Extensions.Logging;
using OfficeOpenXml;

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>
/// 数电票平台导出 xlsx 导入服务
/// 解析"发票基础信息"（主表）与"信息汇总表"（明细）两个 sheet，按数电票号码关联
/// 列结构对齐原税票查询系统 BLLExcel.GetInvoices
/// </summary>
public class TaxExcelImportService : ITaxExcelImportService
{
    private readonly ILogger<TaxExcelImportService> _logger;

    public TaxExcelImportService(ILogger<TaxExcelImportService> logger)
    {
        _logger = logger;
        ExcelPackage.License.SetNonCommercialOrganization("EAMS2026");
    }

    /// <summary>解析数电票平台导出的 xlsx，返回税票聚合列表（按开票日期升序）</summary>
    public List<TaxInvoiceDto> GetInvoices(byte[] fileBytes)
    {
        // 魔数预检 + 损坏友好报错（防回归：勿移除）——xlsx 为 ZIP 容器（PK\x03\x04）；
        // 伪 .xlsx/损坏/加密文件在此显式报错，避免 500 或 zip 炸弹相关异常堆栈抛给前端。
        if (fileBytes == null || fileBytes.Length < 4)
            throw new ArgumentException("导入文件为空或不是有效的 xlsx 文件");
        if (fileBytes[0] != 0x50 || fileBytes[1] != 0x4B || fileBytes[2] != 0x03 || fileBytes[3] != 0x04)
            throw new ArgumentException("文件格式不是有效的 xlsx（缺少 ZIP 魔数），请确认导出自数电票平台");

        using var stream = new MemoryStream(fileBytes);
        ExcelPackage package;
        try
        {
            package = new ExcelPackage(stream);
        }
        catch (InvalidDataException ex)
        {
            _logger.LogWarning(ex, "[TaxExcelImport] xlsx 解析失败（损坏或加密）");
            throw new ArgumentException("xlsx 文件损坏或已加密，无法解析，请重新导出", ex);
        }
        using (package)
        {
            var mains = ParseMainSheet(package);
            var details = ParseDetailSheet(package);

            var result = mains.Select(main => new TaxInvoiceDto
            {
                Main = main,
                Details = details.Where(d => d.Sdphm == main.Sdphm).ToList()
            }).OrderBy(o => o.Main.Kprq).ToList();

            _logger.LogInformation("[TaxExcelImport] 解析完成: 主表 {MainCount} 张, 明细 {DetailCount} 行",
                result.Count, details.Count);
            return result;
        }
    }

    /// <summary>发票基础信息 sheet → 税票主表</summary>
    private List<TaxBillMain> ParseMainSheet(ExcelPackage package)
    {
        var list = new List<TaxBillMain>();
        var sheet = package.Workbook.Worksheets["发票基础信息"];
        if (sheet == null || sheet.Dimension == null)
        {
            _logger.LogWarning("[TaxExcelImport] 未找到工作表 '发票基础信息'");
            return list;
        }

        for (int row = 2; row <= sheet.Dimension.Rows; row++)
        {
            /* 列索引（EPPlus 从1开始）:
             * 1序号 2发票代码 3发票号码 4数电票号码 5销方识别号 6销方名称 7购方识别号 8购买方名称
             * 9开票日期 10金额 11税额 12价税合计 13发票来源 14发票票种 15发票状态 16是否正数发票
             * 17发票风险等级 18开票人 19备注 */
            var main = new TaxBillMain
            {
                Lbdm = GetString(sheet, row, 2),
                Fphm = GetString(sheet, row, 3),
                Sdphm = GetString(sheet, row, 4),
                Xfsh = GetString(sheet, row, 5),
                Xfmc = GetString(sheet, row, 6),
                Gfsh = GetString(sheet, row, 7),
                Gfmc = GetString(sheet, row, 8),
                Kprq = GetDateTime(sheet, row, 9),
                Hjje = GetDecimal(sheet, row, 10),
                Hjse = GetDecimal(sheet, row, 11),
                Jshj = GetDecimal(sheet, row, 12),
                Fply = GetString(sheet, row, 13),
                Fpzl = GetString(sheet, row, 14),
                Fpzt = GetString(sheet, row, 15),
                Zsfp = GetString(sheet, row, 16) == "是",
                Fpfxdj = GetString(sheet, row, 17),
                Kpr = GetString(sheet, row, 18),
                Bz = GetString(sheet, row, 19)
            };
            if (string.IsNullOrEmpty(main.Xfsh)) continue; // 销方税号为空则跳过（对齐原逻辑）
            list.Add(main);
        }
        return list;
    }

    /// <summary>信息汇总表 sheet → 税票明细</summary>
    private List<TaxBillDetail> ParseDetailSheet(ExcelPackage package)
    {
        var list = new List<TaxBillDetail>();
        var sheet = package.Workbook.Worksheets["信息汇总表"];
        if (sheet == null || sheet.Dimension == null)
        {
            _logger.LogWarning("[TaxExcelImport] 未找到工作表 '信息汇总表'");
            return list;
        }

        for (int row = 2; row <= sheet.Dimension.Rows; row++)
        {
            /* 列索引（EPPlus 从1开始）:
             * 1序号 2发票代码 3发票号码 4数电票号码 5销方识别号 6销方名称 7购方识别号 8购买方名称 9开票日期
             * 10税收分类编码 11特定业务类型 12货物或应税劳务名称 13规格型号 14单位 15数量 16单价 17金额
             * 18税率 19税额 20价税合计 21发票来源 22发票票种 23发票状态 24是否正数发票 25发票风险等级 26开票人 27备注 */
            var detail = new TaxBillDetail
            {
                Sdphm = GetString(sheet, row, 4),
                Spbm = GetString(sheet, row, 10),
                Tdywlx = GetString(sheet, row, 11),
                Spmc = GetString(sheet, row, 12),
                Ggxh = GetString(sheet, row, 13),
                Jldw = GetString(sheet, row, 14),
                Sl = GetDecimal(sheet, row, 15),
                Dj = GetDecimal(sheet, row, 16),
                Je = GetDecimal(sheet, row, 17),
                Slv = ParseRate(GetString(sheet, row, 18)),
                Se = GetDecimal(sheet, row, 19),
                Jshj = GetDecimal(sheet, row, 20)
            };
            list.Add(detail);
        }
        return list;
    }

    private static string GetString(ExcelWorksheet sheet, int row, int col)
    {
        var cell = sheet.Cells[row, col];
        if (cell.Value == null) return string.Empty;
        var text = cell.Text?.Trim() ?? string.Empty;
        return text;
    }

    private static DateTime? GetDateTime(ExcelWorksheet sheet, int row, int col)
    {
        var cell = sheet.Cells[row, col];
        if (cell.Value == null) return null;
        if (cell.Value is DateTime dt) return dt;
        if (DateTime.TryParse(cell.Text, out var parsed)) return parsed;
        return null;
    }

    private static decimal? GetDecimal(ExcelWorksheet sheet, int row, int col)
    {
        var cell = sheet.Cells[row, col];
        if (cell.Value == null) return null;
        if (cell.Value is decimal d) return d;
        if (cell.Value is double db) return (decimal)db;
        if (cell.Value is int i) return i;
        if (decimal.TryParse(cell.Text, out var parsed)) return parsed;
        return null;
    }

    /// <summary>解析税率（"13%" → 0.13）</summary>
    private static decimal? ParseRate(string text)
    {
        if (string.IsNullOrWhiteSpace(text)) return null;
        var cleaned = text.Trim().TrimEnd('%');
        if (decimal.TryParse(cleaned, out var value))
            return value / 100m;
        return null;
    }
}
