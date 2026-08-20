using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using Microsoft.Extensions.Logging;
using OfficeOpenXml;

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>
/// 批量开票 Excel 辅助服务（EPPlus）：
/// - 上传模板解析：读表头 + 按字段字典自动映射
/// - 按模板列映射导出开票 xlsx（多 sheet）
/// - 基础数据导入解析（商品税收编码 / 客户开票信息）
/// </summary>
public class TaxBatchExcelService : ITaxBatchExcelService
{
    private readonly ILogger<TaxBatchExcelService> _logger;

    public TaxBatchExcelService(ILogger<TaxBatchExcelService> logger)
    {
        _logger = logger;
        ExcelPackage.License.SetNonCommercialOrganization("EAMS2026");
    }

    public Task<TaxTemplateDto> ParseTemplateAsync(byte[] fileBytes, string fileName)
    {
        using var stream = new MemoryStream(fileBytes);
        using var package = new ExcelPackage(stream);
        var dto = new TaxTemplateDto
        {
            // 模板名/文件名截断防护（name/file_name 列为 VARCHAR(255)）
            Name = Truncate(System.IO.Path.GetFileNameWithoutExtension(fileName), 255),
            VersionNo = DateTime.Now.ToString("yyyyMMddHHmmss"),
            FileName = Truncate(fileName, 255),
            Active = true
        };
        // 模板含多个 sheet：业务数据表（第3行第1列=发票流水号）+ 下拉字典表（sfzjlx/gjhdq/xzqhjdxz 等）
        // 只解析业务 sheet；SheetNames 按出现顺序记录原名，SheetIndex 用业务序号（1..N）与之对齐
        var businessSeq = 0;
        foreach (var sheet in package.Workbook.Worksheets)
        {
            if (sheet.Dimension == null) continue;
            var isBusiness = string.Equals(sheet.Cells[3, 1].Text?.Trim(), "发票流水号", StringComparison.OrdinalIgnoreCase);
            if (!isBusiness) continue; // 跳过下拉字典/配置 sheet

            businessSeq++;
            dto.SheetNames.Add(sheet.Name);
            dto.SheetCount = businessSeq;
            // 模板结构：第1行操作说明、第2行是否必填、第3行列名、第4行起数据
            for (int col = 1; col <= sheet.Dimension.Columns; col++)
            {
                var header = sheet.Cells[3, col].Text?.Trim();
                if (string.IsNullOrEmpty(header)) continue;
                dto.ColumnMaps.Add(new TaxTemplateColumnMapDto
                {
                    SheetIndex = businessSeq,
                    TemplateCol = header,
                    TemplateColIdx = col,
                    MapStatus = "AUTO"
                });
            }
        }
        return Task.FromResult(dto);
    }

    /// <summary>超长文本截断（DB 列宽防护）</summary>
    private static string Truncate(string? value, int maxLen)
    {
        if (string.IsNullOrEmpty(value)) return string.Empty;
        return value.Length <= maxLen ? value : value[..maxLen];
    }

    public Task<byte[]> ExportBatchAsync(TaxTemplateDto template, List<TaxBatchResultSetDto> resultSets)
    {
        if (template.FileBytes == null || template.FileBytes.Length == 0)
            throw new ArgumentException("模板文件缺失，请重新上传该模板版本后再导出");

        // 以模板为底填充：保留下拉字典 sheet（sfzjlx/gjhdq/xzqhjdxz 等）、样式、数据验证、列宽
        using var stream = new MemoryStream(template.FileBytes);
        using var package = new ExcelPackage(stream);

        // 业务 sheet 识别与解析一致：第3行第1列=发票流水号；按出现顺序 = ColumnMaps.SheetIndex
        var businessSeq = 0;
        foreach (var ws in package.Workbook.Worksheets)
        {
            if (ws.Dimension == null) continue;
            var isBusiness = string.Equals(ws.Cells[3, 1].Text?.Trim(), "发票流水号", StringComparison.OrdinalIgnoreCase);
            if (!isBusiness) continue; // 跳过下拉字典/配置 sheet

            businessSeq++;
            var maps = template.ColumnMaps.Where(m => m.SheetIndex == businessSeq).OrderBy(m => m.TemplateColIdx).ToList();
            if (maps.Count == 0) continue;

            // 清空模板自带示例数据（第4行起），保留行格式/列宽（不删行，避免破坏数据验证）
            var end = ws.Dimension.End;
            if (end.Row >= 4)
                ws.Cells[4, 1, end.Row, end.Column].Value = null;

            // 取该 sheet 映射对应的结果集行：以第一个已映射 result_set 为基准取数
            var rsIdx = maps.FirstOrDefault(m => m.ResultSet.HasValue)?.ResultSet ?? 1;
            var rows = resultSets.FirstOrDefault(r => r.ResultSet == rsIdx)?.Rows ?? new List<Dictionary<string, object?>>();

            int rowIdx = 4;
            foreach (var row in rows)
            {
                for (int i = 0; i < maps.Count; i++)
                {
                    var m = maps[i];
                    object? val = null;
                    if (m.ResultSet.HasValue && !string.IsNullOrEmpty(m.SourceField))
                    {
                        var rs = resultSets.FirstOrDefault(r => r.ResultSet == m.ResultSet.Value);
                        // 同一 sheet 内若映射到不同结果集，按行号对齐取数
                        var targetRow = rs?.Rows.ElementAtOrDefault(rowIdx - 4);
                        if (targetRow != null && targetRow.TryGetValue(m.SourceField, out var v))
                            val = v;
                    }
                    ws.Cells[rowIdx, m.TemplateColIdx].Value = val;
                }
                rowIdx++;
            }
        }
        return Task.FromResult(package.GetAsByteArray());
    }

    public Task<(List<TaxGoodsTaxCodeDto> Goods, List<TaxCustomerInfoDto> Customers, List<string> Errors)>
        ParseBaseDataAsync(byte[] fileBytes, string type)
    {
        var errors = new List<string>();
        // TX-IMPORT 修复：xlsx 魔数预检（OOXML = ZIP 头 PK\x03\x04）。
        // 原直接 new ExcelPackage(stream)，非 .xlsx（.xls 旧格式/加密/损坏/伪 xlsx）抛
        // InvalidDataException 导致 500；这里提前给出友好中文提示。
        if (fileBytes == null || fileBytes.Length < 4
            || fileBytes[0] != 0x50 || fileBytes[1] != 0x4B
            || fileBytes[2] != 0x03 || fileBytes[3] != 0x04)
        {
            errors.Add("文件格式无效：请使用未加密的 .xlsx 文件（不支持 .xls 旧格式、加密或损坏文件）");
            return Task.FromResult((new List<TaxGoodsTaxCodeDto>(), new List<TaxCustomerInfoDto>(), errors));
        }

        using var stream = new MemoryStream(fileBytes);
        // TX-IMPORT 修复：ZIP 头正确但加密/损坏/结构异常时由辅助方法捕获，转友好提示而非 500
        using var package = CreatePackageSafe(stream, errors);
        if (package == null)
            return Task.FromResult((new List<TaxGoodsTaxCodeDto>(), new List<TaxCustomerInfoDto>(), errors));
        var sheet = package.Workbook.Worksheets[0];
        if (sheet == null || sheet.Dimension == null)
        {
            errors.Add("Excel 无有效数据");
            return Task.FromResult((new List<TaxGoodsTaxCodeDto>(), new List<TaxCustomerInfoDto>(), errors));
        }

        if (type == "goods")
        {
            var goods = new List<TaxGoodsTaxCodeDto>();
            // 表头：存货分类编码 | 存货分类名称 | 税收分类编码
            for (int row = 2; row <= sheet.Dimension.Rows; row++)
            {
                var code = sheet.Cells[row, 1].Text?.Trim() ?? "";
                if (string.IsNullOrEmpty(code)) continue;
                goods.Add(new TaxGoodsTaxCodeDto
                {
                    Cinvccode = code,
                    Cinvcname = sheet.Cells[row, 2].Text?.Trim() ?? "",
                    GoodsTaxCode = sheet.Cells[row, 3].Text?.Trim() ?? ""
                });
            }
            return Task.FromResult((goods, new List<TaxCustomerInfoDto>(), errors));
        }
        else if (type == "customer")
        {
            var customers = new List<TaxCustomerInfoDto>();
            // 表头：客户名称|纳税人识别号|简码|地址|电话|开户银行|银行账号|邮箱|是否默认地址|客户分类
            for (int row = 2; row <= sheet.Dimension.Rows; row++)
            {
                var name = sheet.Cells[row, 1].Text?.Trim() ?? "";
                if (string.IsNullOrEmpty(name)) continue;
                customers.Add(new TaxCustomerInfoDto
                {
                    CustomerName = name,
                    TaxpayerId = sheet.Cells[row, 2].Text?.Trim() ?? "",
                    ShortCode = int.TryParse(sheet.Cells[row, 3].Text?.Trim(), out var sc) ? sc : null,
                    Address = sheet.Cells[row, 4].Text?.Trim() ?? "",
                    Phone = sheet.Cells[row, 5].Text?.Trim() ?? "",
                    BankName = sheet.Cells[row, 6].Text?.Trim() ?? "",
                    BankAccountNumber = sheet.Cells[row, 7].Text?.Trim() ?? "",
                    Email = sheet.Cells[row, 8].Text?.Trim() ?? "",
                    IsDefaultAddress = sheet.Cells[row, 9].Text?.Trim() ?? "",
                    CustomerCategoryName = sheet.Cells[row, 10].Text?.Trim() ?? ""
                });
            }
            return Task.FromResult((new List<TaxGoodsTaxCodeDto>(), customers, errors));
        }
        errors.Add($"不支持的基础数据类型: {type}");
        return Task.FromResult((new List<TaxGoodsTaxCodeDto>(), new List<TaxCustomerInfoDto>(), errors));
    }

    /// <summary>
    /// TX-IMPORT 修复：安全创建 ExcelPackage——ZIP 头正确但文件加密/损坏/结构异常时，
    /// 捕获 InvalidDataException 并写入友好提示，返回 null（调用方提前返回，避免 500）。
    /// </summary>
    private ExcelPackage? CreatePackageSafe(MemoryStream stream, List<string> errors)
    {
        try
        {
            return new ExcelPackage(stream);
        }
        catch (InvalidDataException ex)
        {
            _logger.LogWarning(ex, "[ParseBaseDataAsync] Excel 解析失败（加密或损坏）");
            errors.Add("Excel 解析失败：文件已损坏或已加密，请重新导出未加密的 .xlsx 文件");
            return null;
        }
    }
}
