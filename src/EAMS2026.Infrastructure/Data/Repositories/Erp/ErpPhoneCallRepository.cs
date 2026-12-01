using Dapper;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;
using System.Data;
using System.Data.Common;
using System.Text;

// CS0618: System.Data.SqlClient 已过时，但 Windows 上兼容 SQL Server 2005 仍需使用
#pragma warning disable CS0618

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 来电聚合 U8 只读查询仓储（Dapper + SQL Server 2005 兼容写法）
/// </summary>
public class ErpPhoneCallRepository : IPhoneCallRepository
{
    private readonly ErpConnectionFactory _erpConn;
    private readonly ILogger<ErpPhoneCallRepository> _logger;

    public ErpPhoneCallRepository(ErpConnectionFactory erpConn, ILogger<ErpPhoneCallRepository> logger)
    {
        _erpConn = erpConn;
        _logger = logger;
    }

    private async Task<T?> SafeQueryAsync<T>(Func<IDbConnection, Task<T>> query, string operation, T? fallback = default)
    {
        try
        {
            using var conn = _erpConn.CreateConnection();
            return await query(conn);
        }
        catch (DbException ex)
        {
            _logger.LogWarning(ex, "ERP SQL Server 查询失败 [{Operation}]: {Message}", operation, ex.Message);
            return fallback;
        }
        catch (InvalidOperationException ex)
        {
            _logger.LogWarning(ex, "ERP 数据源配置错误 [{Operation}]: {Message}", operation, ex.Message);
            return fallback;
        }
    }

    /// <summary>尾号匹配：全量拉档案 cCusPhone/cCusHand，C# 侧"数字串包含"匹配（兼容多号码、任意分隔符、号码+姓名后缀等混合格式）</summary>
    public async Task<List<PhoneCustomerDto>> FindCustomersByPhoneAsync(string phone)
    {
        // 号码已由服务层归一化（纯数字、≤8 位）；短号码（<8 位）用全号
        var tail = phone.Length >= 8 ? phone[^8..] : phone;
        if (tail.Length == 0) return new List<PhoneCustomerDto>();

        // 真实数据一个字段混合格式存多个号码（, / 空格 / 全角 / 分号 / 斜杠分隔、
        // 号码+姓名后缀如 87312036韩静静、手机分组空格如 186 6080 9759 等）——SQL 里
        // 逐个处理分隔符必然漏配或误配；全量拉取（客户档案数千行量级）后提取数字，
        // 用"字段数字串包含来电尾 8 位"统一语义（任一号码尾号命中即命中）。
        // 列名必须显式 AS 成属性名：Dapper 按列名精确匹配（忽略大小写），cCusCode ≠ CusCode 会映射为空
        var rows = await SafeQueryAsync(async conn =>
        {
            var sql = """
                SELECT cCusCode AS CusCode, cCusName AS CusName, cCusAbbName AS CusAbbName,
                       cCusPhone AS CusPhone, cCusHand AS CusHand, cCusPerson AS CusPerson,
                       cCusAddress AS CusAddress, cCusPPerson AS CusPPerson
                FROM Customer
                ORDER BY cCusCode
                """;
            return (await conn.QueryAsync<PhoneCustomerRow>(sql)).ToList();
        }, "FindCustomersByPhone", new List<PhoneCustomerRow>()) ?? new List<PhoneCustomerRow>();

        var hits = rows
            .Where(r => FieldHasTail(r.CusPhone, tail) || FieldHasTail(r.CusHand, tail))
            .Take(10)
            .ToList();
        if (hits.Count == 0) return new List<PhoneCustomerDto>();

        // 业务员名批量取（命中客户的 cCusPPerson 去重后 IN 查询）
        var personCodes = hits
            .Where(h => !string.IsNullOrWhiteSpace(h.CusPPerson))
            .Select(h => h.CusPPerson!.Trim())
            .Distinct()
            .ToList();
        var persons = personCodes.Count > 0
            ? await SafeQueryAsync(async conn =>
            {
                var sql = "SELECT cPersonCode AS Code, cPersonName AS Name FROM Person WHERE cPersonCode IN @Codes";
                return (await conn.QueryAsync<PersonNameRow>(sql, new { Codes = personCodes })).ToList();
            }, "FindCustomersByPhonePersons", new List<PersonNameRow>()) ?? new List<PersonNameRow>()
            : new List<PersonNameRow>();
        var personMap = persons.Where(p => p.Name != null).ToDictionary(p => p.Code, p => p.Name!);

        return hits.Select(h => new PhoneCustomerDto
        {
            CusCode = h.CusCode,
            CusName = h.CusName ?? string.Empty,
            CusAbbName = h.CusAbbName,
            CusPhone = h.CusPhone,
            CusHand = h.CusHand,
            CusPerson = h.CusPerson,
            CusAddress = h.CusAddress,
            SalesPerson = personMap.TryGetValue(h.CusPPerson?.Trim() ?? string.Empty, out var pn) ? pn : null
        }).ToList();
    }

    public async Task<List<PhoneOrderDto>> GetRecentOrdersAsync(IEnumerable<string> cusCodes)
    {
        var codes = cusCodes?.Distinct().ToList() ?? new List<string>();
        if (codes.Count == 0) return new List<PhoneOrderDto>();
        var monthStart = new DateTime(DateTime.Now.Year, DateTime.Now.Month, 1);
        var rows = await SafeQueryAsync(async conn =>
        {
            // 本月全量；本月不足 10 张时按日期降序补足至 10 张
            // （等价写法：本月全量 ∪ 全量日期前 10——本月日期必然最新，前 10 中非本月部分即补足部分）
            var sql = """
                ;WITH R AS (
                    SELECT m.id AS Soid, m.cSOCode AS SoCode, m.dDate AS SoDate, m.cCusName AS SoCusName,
                           p.cPersonName AS PersonName, m.cVerifier AS Verifier,
                           ROW_NUMBER() OVER (ORDER BY m.dDate DESC, m.id DESC) AS Rn
                    FROM SO_SOMain m
                    LEFT JOIN Person p ON p.cPersonCode = m.cPersonCode
                    WHERE m.cCusCode IN @Codes
                )
                SELECT TOP 500 R.Soid, R.SoCode, R.SoDate, R.SoCusName, R.PersonName,
                       s.cInvCode AS InvCode, s.cInvName AS InvName, s.iQuantity AS Quantity,
                       R.Verifier
                FROM R
                JOIN SO_SODetails s ON s.id = R.Soid
                WHERE R.SoDate >= @MonthStart OR R.Rn <= 10
                ORDER BY R.SoDate DESC, R.Soid DESC
                """;
            return (await conn.QueryAsync<PhoneOrderDto>(sql, new { Codes = codes, MonthStart = monthStart })).ToList();
        }, "GetRecentOrders", new List<PhoneOrderDto>());
        return rows ?? new List<PhoneOrderDto>();
    }

    public async Task<List<PhoneDispatchDto>> GetRecentDispatchesAsync(IEnumerable<string> cusCodes)
    {
        var codes = cusCodes?.Distinct().ToList() ?? new List<string>();
        if (codes.Count == 0) return new List<PhoneDispatchDto>();
        var monthStart = new DateTime(DateTime.Now.Year, DateTime.Now.Month, 1);
        var rows = await SafeQueryAsync(async conn =>
        {
            // 本月全量；本月不足 10 张时按日期降序补足至 10 张（行级=每存货一行，Rn 按单计）
            // 业务员=表头 cPersonCode（与订单同口径）；金税票号=表头 cDefine12（整单一张，行级重复显示）
            var sql = """
                ;WITH R AS (
                    SELECT d.DLID AS Dlid, d.cDLCode AS DlCode, d.dDate AS DlDate, d.cCusName AS DlCusName,
                           p.cPersonName AS PersonName, d.cDefine12 AS TaxInvoiceNo, d.cVerifier AS Verifier,
                           ROW_NUMBER() OVER (ORDER BY d.dDate DESC, d.DLID DESC) AS Rn
                    FROM DispatchList d
                    LEFT JOIN Person p ON p.cPersonCode = d.cPersonCode
                    WHERE d.cCusCode IN @Codes
                )
                SELECT TOP 500 R.Dlid, R.DlCode, R.DlDate, R.DlCusName, R.PersonName,
                       ds.cInvCode AS InvCode, ds.cInvName AS InvName, ds.iQuantity AS Quantity,
                       R.TaxInvoiceNo, R.Verifier
                FROM R
                JOIN DispatchLists ds ON ds.DLID = R.Dlid
                WHERE R.DlDate >= @MonthStart OR R.Rn <= 10
                ORDER BY R.DlDate DESC, R.Dlid DESC
                """;
            return (await conn.QueryAsync<PhoneDispatchDto>(sql, new { Codes = codes, MonthStart = monthStart })).ToList();
        }, "GetRecentDispatches", new List<PhoneDispatchDto>());
        return rows ?? new List<PhoneDispatchDto>();
    }

    /// <summary>关联客户：与指定客户联系人（cCusPerson）相同的其他客户档案（联系人空不视为匹配）</summary>
    public async Task<List<PhoneCustomerDto>> GetCustomerGroupAsync(string cusCode, string cusPerson)
    {
        var rows = await SafeQueryAsync(async conn =>
        {
            var sql = """
                SELECT TOP 20 cCusCode AS CusCode, cCusName AS CusName, cCusAbbName AS CusAbbName,
                       cCusPhone AS CusPhone, cCusHand AS CusHand, cCusPerson AS CusPerson,
                       cCusAddress AS CusAddress, p.cPersonName AS SalesPerson
                FROM Customer c
                LEFT JOIN Person p ON p.cPersonCode = c.cCusPPerson
                WHERE cCusPerson = @Person AND cCusCode <> @Code
                ORDER BY cCusCode
                """;
            return (await conn.QueryAsync<PhoneCustomerDto>(sql, new { Person = cusPerson, Code = cusCode })).ToList();
        }, "GetCustomerGroup", new List<PhoneCustomerDto>());
        return rows ?? new List<PhoneCustomerDto>();
    }

    /// <summary>客户搜索（号码簿绑定用：编码/名称/简称匹配）</summary>
    public async Task<List<PhoneCustomerDto>> SearchCustomersAsync(string keyword)
    {
        var rows = await SafeQueryAsync(async conn =>
        {
            var sql = """
                SELECT TOP 20 cCusCode AS CusCode, cCusName AS CusName, cCusAbbName AS CusAbbName,
                       cCusPhone AS CusPhone, cCusHand AS CusHand, cCusPerson AS CusPerson,
                       cCusAddress AS CusAddress, p.cPersonName AS SalesPerson
                FROM Customer c
                LEFT JOIN Person p ON p.cPersonCode = c.cCusPPerson
                WHERE cCusCode LIKE @Kw OR cCusName LIKE @Kw OR ISNULL(cCusAbbName,'') LIKE @Kw
                ORDER BY cCusCode
                """;
            return (await conn.QueryAsync<PhoneCustomerDto>(sql, new { Kw = "%" + keyword + "%" })).ToList();
        }, "SearchCustomers", new List<PhoneCustomerDto>());
        return rows ?? new List<PhoneCustomerDto>();
    }

    /// <summary>字段（可能含任意格式/多号码/姓名后缀）是否包含尾号为 tail 的号码</summary>
    private static bool FieldHasTail(string? field, string tail)
    {
        if (string.IsNullOrEmpty(field) || tail.Length == 0) return false;
        var digits = new StringBuilder(field.Length);
        foreach (var ch in field)
            if (ch >= '0' && ch <= '9') digits.Append(ch);
        return digits.ToString().Contains(tail);
    }
}

/// <summary>来电号码匹配的客户档案行（全量拉取，电话字段 C# 侧匹配）</summary>
internal sealed class PhoneCustomerRow
{
    public string CusCode { get; set; } = string.Empty;
    public string? CusName { get; set; }
    public string? CusAbbName { get; set; }
    public string? CusPhone { get; set; }
    public string? CusHand { get; set; }
    public string? CusPerson { get; set; }
    public string? CusAddress { get; set; }
    public string? CusPPerson { get; set; }
}

/// <summary>员工姓名行（来电号码匹配业务员名批量取用）</summary>
internal sealed class PersonNameRow
{
    public string Code { get; set; } = string.Empty;
    public string? Name { get; set; }
}
