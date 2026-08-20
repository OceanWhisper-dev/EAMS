using Dapper;
using EAMS2026.Application.Common.Contracts;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Services.Erp;

/// <summary>
/// ERP 参照服务实现 — 读取U8 ERP数据(商品/客户/订单/价格)，实现共享契约 IErpReferenceService
/// </summary>
public class SignFormErpService : IErpReferenceService
{
    private readonly ErpConnectionFactory _erpConn;
    private readonly ILogger<SignFormErpService> _logger;

    public SignFormErpService(ErpConnectionFactory erpConn, ILogger<SignFormErpService> logger)
    {
        _erpConn = erpConn;
        _logger = logger;
    }

    /// <summary>安全执行ERP查询，不可达时返回默认值</summary>
    private async Task<T?> SafeErpQueryAsync<T>(Func<System.Data.IDbConnection, Task<T>> query, string operation, T? fallback = default)
    {
        try
        {
            using var conn = _erpConn.CreateConnection();
            return await query(conn);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "ERP查询失败 [{Operation}]: {Message}", operation, ex.Message);
            return fallback;
        }
    }

    public async Task<List<ErpProductDto>> QueryProductsAsync(string keyword, int page = 1, int pageSize = 20)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            var dp = new DynamicParameters();
            var where = "";
            if (!string.IsNullOrEmpty(keyword))
            {
                where = "WHERE (i.cInvCode LIKE @Keyword OR i.cInvName LIKE @Keyword OR i.cInvStd LIKE @Keyword)";
                dp.Add("Keyword", $"%{keyword}%");
            }
            dp.Add("Offset", (page - 1) * pageSize);
            dp.Add("Limit", pageSize);

            var sql = $@"SELECT cInvCode as InvCode, cInvName as InvName, cInvStd as InvStd, ccomunitname as ComUnitName
                         FROM (
                             SELECT i.cInvCode, i.cInvName, i.cInvStd, cu.ccomunitname,
                                    ROW_NUMBER() OVER (ORDER BY i.cInvCode) AS rn
                             FROM Inventory i
                             LEFT JOIN ComputationUnit as cu ON i.cComUnitCode = cu.cComUnitCode
                             {where}
                         ) t
                         WHERE rn BETWEEN @Offset + 1 AND @Offset + @Limit
                         ORDER BY t.cInvCode";
            var rows = await conn.QueryAsync<ErpProductDto>(sql, dp);
            return rows.ToList();
        }, "QueryProducts") ?? new List<ErpProductDto>();
    }

    public async Task<ErpProductDto?> GetProductByCodeAsync(string invCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpProductDto>(
                @"SELECT cInvCode as InvCode, cInvName as InvName, cInvStd as InvStd, cComUnitName as ComUnitName
                  FROM Inventory WHERE cInvCode = @InvCode",
                new { InvCode = invCode });
        }, "GetProductByCode");
    }

    public async Task<List<ErpCustomerDto>> QueryCustomersAsync(string keyword)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            var dp = new DynamicParameters();
            var where = "";
            if (!string.IsNullOrEmpty(keyword))
            {
                where = "WHERE (cCusCode LIKE @Keyword OR cCusName LIKE @Keyword)";
                dp.Add("Keyword", $"%{keyword}%");
            }
            var sql = $@"SELECT cCusCode as CusCode, cCusName as CusName, cCusAbbName as CusAbbreviation, DistrictClass.cDCName as CusRegion
                         FROM Customer LEFT JOIN DistrictClass ON DistrictClass.cDCCode=Customer.cDCCode
                         {where} ORDER BY cCusCode";
            var rows = await conn.QueryAsync<ErpCustomerDto>(sql, dp);
            return rows.ToList();
        }, "QueryCustomers") ?? new List<ErpCustomerDto>();
    }

    public async Task<ErpCustomerDto?> GetCustomerByCodeAsync(string cusCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpCustomerDto>(
                @"SELECT cCusCode as CusCode, cCusName as CusName, cCusAbbName as CusAbbreviation
                  FROM Customer WHERE cCusCode = @CusCode",
                new { CusCode = cusCode });
        }, "GetCustomerByCode");
    }

    public async Task<ErpOrderDto?> GetOrderByCodeAsync(string orderCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpOrderDto>(
                @"SELECT m.cSOCode as Code, m.cCusCode as CusCode, m.cCusName as CusName,
                         m.dDate as Date, m.iMoney as TotalAmount
                  FROM SO_SOMain m WHERE m.cSOCode = @OrderCode",
                new { OrderCode = orderCode });
        }, "GetOrderByCode");
    }

    public async Task<ErpOrderQuotaDto?> GetOrderQuotaAsync(string orderCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpOrderQuotaDto>(
                @"SELECT @OrderCode as OrderCode,
                         SUM(d.iQuantity) as TotalQuota,
                         SUM(d.iQuantity - d.iDisount) as UsedQuota
                  FROM SO_SODetails d
                  JOIN SO_SOMain m ON m.id = d.id
                  WHERE m.cSOCode = @OrderCode",
                new { OrderCode = orderCode });
        }, "GetOrderQuota");
    }

    public async Task<ErpPricePolicyDto?> GetProductPolicyPriceAsync(string invCode, string? cusCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            // 查询最新销售价格作为价格参考
            var sql = @"SELECT TOP 1
                         i.cInvCode as InvCode, i.cInvName as InvName,
                         sd.iPrice as PolicyPrice, sd.iUnitPrice as LatestPrice,
                         m.cCusCode as CusCode, m.dDate as PriceDate
                       FROM SO_SODetails sd
                       JOIN SO_SOMain m ON m.id = sd.id
                       JOIN Inventory i ON i.cInvCode = sd.cInvCode
                       WHERE sd.cInvCode = @InvCode
                       ORDER BY m.dDate DESC";
            return await conn.QueryFirstOrDefaultAsync<ErpPricePolicyDto>(sql,
                new { InvCode = invCode });
        }, "GetProductPolicyPrice");
    }
}
