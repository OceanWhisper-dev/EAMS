using Dapper;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;
using System.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 税票模块 ERP 侧仓储实现（U8 SQL Server）
/// 复用 ErpConnectionFactory 连接 U8，读取发货单/客户/商品数据并回写税票号
/// </summary>
public class TaxErpRepository : ITaxErpRepository
{
    private readonly ErpConnectionFactory _erpConn;
    private readonly ILogger<TaxErpRepository> _logger;
    /// <summary>勾选明细中间表名（开发=ufdata_008.dbo.tax_CheckingLog；生产=本库 dbo.tax_CheckingLog）</summary>
    private readonly string _checkingLogTable;
    /// <summary>基准表名（定时修复取数源，EAMS 保存/导入时 upsert 同步）</summary>
    private readonly string _goodsBaselineTable;
    private readonly string _customerBaselineTable;

    public TaxErpRepository(ErpConnectionFactory erpConn, ILogger<TaxErpRepository> logger, string checkingLogTable,
        string? goodsBaselineTable = null, string? customerBaselineTable = null)
    {
        _erpConn = erpConn;
        _logger = logger;
        _checkingLogTable = string.IsNullOrWhiteSpace(checkingLogTable)
            ? "ufdata_008.dbo.tax_CheckingLog"   // 默认开发阶段
            : checkingLogTable;
        // 基准表默认在辅助库 ufdata_{账套}（由 DI 传入；辅助库原表即基准，见 scripts/tax-repair-u8-sqlserver2005.sql）
        _goodsBaselineTable = NormalizeBaselineTable(goodsBaselineTable, "dbo.tax_GoodsTaxCode");
        _customerBaselineTable = NormalizeBaselineTable(customerBaselineTable, "dbo.tax_CustomerInfo");
        // 安全校验：表名仅允许字母/数字/下划线/点号（表名会拼接进 SQL，防止配置被外部注入）
        // 注：必须用 global:: 限定，避免与同级命名空间 Repositories.System 冲突
        if (!global::System.Text.RegularExpressions.Regex.IsMatch(_checkingLogTable, @"^[A-Za-z0-9_.]+$"))
            throw new InvalidOperationException($"非法的勾选明细表名配置: {_checkingLogTable}");
    }

    private static string NormalizeBaselineTable(string? configured, string defaultValue)
    {
        var name = string.IsNullOrWhiteSpace(configured) ? defaultValue : configured.Trim();
        if (!global::System.Text.RegularExpressions.Regex.IsMatch(name, @"^[A-Za-z0-9_.]+$"))
            throw new InvalidOperationException($"非法的基准表名配置: {name}");
        return name;
    }

    /// <summary>安全执行ERP查询，不可达时返回默认值</summary>
    private async Task<T?> SafeErpQueryAsync<T>(Func<global::System.Data.IDbConnection, Task<T>> query, string operation, T? fallback = default)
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

    /// <summary>
    /// 安全执行ERP写操作（CR-1 批修复，防回归：勿改为静默降级）——
    /// 写失败必须向上抛异常，由调用方（核销/批次）检测并补偿，避免"本地已核销/已生成而 ERP 未写"的静默不一致。
    /// </summary>
    private async Task<T> SafeErpWriteAsync<T>(Func<global::System.Data.IDbConnection, Task<T>> query, string operation)
    {
        try
        {
            using var conn = _erpConn.CreateConnection();
            return await query(conn);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "ERP写操作失败 [{Operation}]: {Message}", operation, ex.Message);
            throw new InvalidOperationException($"ERP 写操作失败 [{operation}]：{ex.Message}", ex);
        }
    }

    public async Task<List<ErpDispatchDto>> QueryDispatchByCodeAsync(string codeNum)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            // 1. 精确匹配优先：备注写完整单号时唯一命中，避免尾号误配
            var rows = await conn.QueryAsync<ErpDispatchDto>(
                @"SELECT dlid AS Dlid, cdlcode AS CDLCode, ccuscode AS CCusCode, ccusname AS CCusName,
                         ccusperson AS CCusPerson, ddate AS DDate, cdefine12 AS CDefine12
                  FROM DispatchList
                  WHERE cdlcode = @CodeNum",
                new { CodeNum = codeNum });
            var list = rows.ToList();

            // 2. 无精确匹配时退尾号匹配（U8 标准做法，可能有前缀不同但尾号相同的多条候选）
            if (list.Count == 0)
            {
                rows = await conn.QueryAsync<ErpDispatchDto>(
                    @"SELECT dlid AS Dlid, cdlcode AS CDLCode, ccuscode AS CCusCode, ccusname AS CCusName,
                             ccusperson AS CCusPerson, ddate AS DDate, cdefine12 AS CDefine12
                      FROM DispatchList
                      WHERE cdlcode LIKE '%' + @CodeNum",
                    new { CodeNum = codeNum });
                list = rows.ToList();
            }

            // 3. 按发货单号去重，避免同一单据重复进入候选
            list = list.GroupBy(d => d.CDLCode).Select(g => g.First()).ToList();
            if (list.Count == 0) return list;

            // 4. 批量查明细（一次 IN 查询替代逐单 N+1）；金额合计 = 明细 iSum 之和
            // ODBC(FreeTDS) 兼容：Dapper 列表参数 IN @Dlids 在 ODBC 下报 "Incorrect syntax near '@P1'"，
            // 改为内联 ID 字面量（dlid 为自增 BIGINT，非用户输入，无注入风险）
            var dlids = list.Select(d => d.Dlid).Distinct().ToList();
            var allDetails = await conn.QueryAsync<ErpDispatchDetailDto>(
                $@"SELECT d.AutoID AS IDLsID, d.DLID AS Dlid, d.cinvcode AS CInvCode, d.cinvname AS CInvName,
                         i.cinvstd AS CInvStd, d.iQuantity AS IQuantity, d.iSum AS ISum,
                         d.cdefine26 AS CDefine26, d.cdefine27 AS CDefine27
                  FROM DispatchLists d
                  LEFT JOIN Inventory i ON i.cinvcode = d.cinvcode
                  WHERE d.dlid IN ({BuildInList(dlids)})");
            var detailsByDlid = allDetails.GroupBy(d => d.Dlid).ToDictionary(g => g.Key, g => g.ToList());

            foreach (var d in list)
            {
                d.Details = detailsByDlid.TryGetValue(d.Dlid, out var dets) ? dets : new List<ErpDispatchDetailDto>();
                d.ErpJe = d.Details.Sum(x => x.ISum);
            }
            return list;
        }, "QueryDispatchByCode") ?? new List<ErpDispatchDto>();
    }

    public async Task<List<ErpDispatchDetailDto>> QueryDispatchDetailsByDlidAsync(long dlid)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            var rows = await conn.QueryAsync<ErpDispatchDetailDto>(
                @"SELECT d.AutoID AS IDLsID, d.DLID AS Dlid, d.cinvcode AS CInvCode, d.cinvname AS CInvName,
                         i.cinvstd AS CInvStd, d.iQuantity AS IQuantity, d.iSum AS ISum,
                         d.cdefine26 AS CDefine26, d.cdefine27 AS CDefine27
                  FROM DispatchLists d
                  LEFT JOIN Inventory i ON i.cinvcode = d.cinvcode
                  WHERE d.dlid = @Dlid", new { Dlid = dlid });
            return rows.ToList();
        }, "QueryDispatchDetailsByDlid") ?? new List<ErpDispatchDetailDto>();
    }

    public async Task<List<ErpDispatchDetailDto>> QueryDispatchDetailsByDlidsAsync(IEnumerable<long> dlids)
    {
        var idList = dlids?.Distinct().ToList() ?? new List<long>();
        if (idList.Count == 0) return new List<ErpDispatchDetailDto>();
        return await SafeErpQueryAsync(async conn =>
        {
            // ODBC(FreeTDS) 兼容：Dapper 列表参数 IN @Dlids 在 ODBC 下报 "Incorrect syntax near '@P1'"，
            // 改为内联 ID 字面量（dlid 为自增 BIGINT，非用户输入，无注入风险）
            var rows = await conn.QueryAsync<ErpDispatchDetailDto>(
                $@"SELECT d.AutoID AS IDLsID, d.DLID AS Dlid, d.cinvcode AS CInvCode, d.cinvname AS CInvName,
                         i.cinvstd AS CInvStd, d.iQuantity AS IQuantity, d.iSum AS ISum,
                         d.cdefine26 AS CDefine26, d.cdefine27 AS CDefine27
                  FROM DispatchLists d
                  LEFT JOIN Inventory i ON i.cinvcode = d.cinvcode
                  WHERE d.dlid IN ({BuildInList(idList)})");
            return rows.ToList();
        }, "QueryDispatchDetailsByDlids") ?? new List<ErpDispatchDetailDto>();
    }

    /// <summary>
    /// 将 BIGINT 主键列表内联为 SQL IN 字面量。
    /// FreeTDS/ODBC 下 Dapper 的列表参数展开（IN @Ids → @P1,@P2…）会报
    /// "Incorrect syntax near '@P1'"（开发端 SqlClient 正常），故改内联字面量绕过参数绑定。
    /// dlid 均为自增 BIGINT（非用户输入），无注入风险；空列表由调用方先行拦截。
    /// </summary>
    private static string BuildInList(IReadOnlyCollection<long> ids)
        => string.Join(", ", ids);

    public async Task<ErpDispatchDto?> QueryDispatchByDlidAsync(long dlid)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            var d = await conn.QueryFirstOrDefaultAsync<ErpDispatchDto>(
                @"SELECT dlid AS Dlid, cdlcode AS CDLCode, ccuscode AS CCusCode, ccusname AS CCusName,
                         ccusperson AS CCusPerson, ddate AS DDate, cdefine12 AS CDefine12
                  FROM DispatchList WHERE dlid = @Dlid", new { Dlid = dlid });
            if (d == null) return null;
            d.ErpJe = await conn.ExecuteScalarAsync<decimal?>(
                "SELECT SUM(iSum) FROM DispatchLists WHERE dlid = @Dlid", new { Dlid = dlid });
            return d;
        }, "QueryDispatchByDlid");
    }

    public async Task<(IEnumerable<TaxDispatchSearchRowDto> Rows, int Total)> QueryDispatchSearchAsync(TaxDispatchSearchParam param)
    {
        return await SafeErpQueryAsync<(IEnumerable<TaxDispatchSearchRowDto> Rows, int Total)?>(async conn =>
        {
            var where = new List<string>();
            var dp = new DynamicParameters();
            if (!string.IsNullOrWhiteSpace(param.CdlCode)) { where.Add("cdlcode LIKE @CdlCode"); dp.Add("CdlCode", $"%{param.CdlCode}%"); }
            if (!string.IsNullOrWhiteSpace(param.CusName)) { where.Add("(ccusname LIKE @CusName OR ccuscode LIKE @CusName)"); dp.Add("CusName", $"%{param.CusName}%"); }
            var whereClause = where.Count > 0 ? "WHERE " + string.Join(" AND ", where) : "";

            // C4 修复：count + rows 合并为单次查询（COUNT(*) OVER() 窗口函数取总数），
            // 原实现分别执行 COUNT(1) 与 ROW_NUMBER 查询，每页重复两次全表聚合子查询。
            // SQL Server 2005+ 支持窗口函数；单次查询避免重复扫描 DispatchLists 聚合。
            dp.Add("Offset", (param.Page - 1) * param.PageSize);
            dp.Add("PageSize", param.PageSize);
            // 旧版 SQL Server(U8)不支持 OFFSET/FETCH,用 ROW_NUMBER() 兼容分页
            var rows = await conn.QueryAsync<TaxDispatchSearchRowDto>(
                $@"SELECT * FROM (
                        SELECT dl.dlid AS Dlid, dl.cdlcode AS CDLCode, dl.ccuscode AS CCusCode,
                               dl.ccusname AS CCusName, dl.ddate AS DDate, dl.cdefine12 AS CDefine12,
                               dsum.erp_je AS ErpJe,
                               COUNT(*) OVER() AS TotalCount,
                               ROW_NUMBER() OVER (ORDER BY dl.ddate DESC, dl.cdlcode) AS rn
                        FROM DispatchList dl
                        LEFT JOIN (
                            SELECT dlid, SUM(iSum) AS erp_je FROM DispatchLists GROUP BY dlid
                        ) dsum ON dsum.dlid = dl.dlid
                        {whereClause}
                    ) t
                    WHERE rn BETWEEN @Offset + 1 AND @Offset + @PageSize", dp);

            var list = rows.ToList();
            // 窗口函数保证所有行 TotalCount 相同；无行时兜底为 0
            var total = list.Count > 0 ? (int)(list[0].TotalCount ?? 0) : 0;
            return (list, total);
        }, "QueryDispatchSearch") ?? (new List<TaxDispatchSearchRowDto>(), 0);
    }

    public async Task<List<long>> QueryDispatchIdsBySalespersonAsync(string salespersonCode)
    {
        return await SafeErpQueryAsync<List<long>>(async conn =>
        {
            var rows = await conn.QueryAsync<long>(
                @"SELECT dlid FROM DispatchList WHERE cpersoncode = @Code",
                new { Code = salespersonCode });
            return rows.ToList();
        }, "QueryDispatchIdsBySalesperson") ?? new List<long>();
    }

    public async Task<Dictionary<long, string>> QuerySalespersonNamesByDispatchIdsAsync(IEnumerable<long> dlids)
    {
        var idList = dlids.Distinct().ToList();
        if (idList.Count == 0)
            return new Dictionary<long, string>();

        var result = new Dictionary<long, string>();
        // 分批查询，避免 IN 列表过长（SQL Server 2005 参数上限兼容）
        const int batchSize = 500;
        for (int i = 0; i < idList.Count; i += batchSize)
        {
            var batch = idList.Skip(i).Take(batchSize).ToList();
            var rows = await SafeErpQueryAsync<List<(long Dlid, string? Name)>>(async conn =>
            {
                // ODBC(FreeTDS) 兼容：Dapper 列表参数 IN @Dlids 在 ODBC 下报 "Incorrect syntax near '@P1'"，
                // 改为内联 ID 字面量（dlid 为自增 BIGINT，非用户输入，无注入风险）
                var list = await conn.QueryAsync<(long Dlid, string? Name)>(
                    $@"SELECT dl.dlid AS Dlid, p.cPersonName AS Name
                      FROM DispatchList dl
                      LEFT JOIN Person p ON p.cPersonCode = dl.cPersonCode
                      WHERE dl.dlid IN ({BuildInList(batch)})");
                return list.ToList();
            }, "QuerySalespersonNamesByDispatchIds") ?? new List<(long, string?)>();

            foreach (var (dlid, name) in rows)
                result[dlid] = name ?? "";
        }
        return result;
    }

    public async Task<(IEnumerable<DispatchForTaxDto> Rows, int Total)> QueryDispatchForTaxAsync(TaxDispatchQueryParam param)
    {
        return await SafeErpQueryAsync<(IEnumerable<DispatchForTaxDto> Rows, int Total)?>(async conn =>
        {
            var where = new List<string>();
            var dp = new DynamicParameters();
            if (param.DateFrom.HasValue) { where.Add("ddate >= @DateFrom"); dp.Add("DateFrom", param.DateFrom.Value); }
            if (param.DateTo.HasValue) { where.Add("ddate <= @DateTo"); dp.Add("DateTo", param.DateTo.Value); }
            if (!string.IsNullOrWhiteSpace(param.CusName)) { where.Add("ccusname LIKE @CusName"); dp.Add("CusName", $"%{param.CusName}%"); }
            if (!string.IsNullOrWhiteSpace(param.CusContact)) { where.Add("ccusperson LIKE @CusContact"); dp.Add("CusContact", $"%{param.CusContact}%"); }
            // cdefine12: 税票号(varchar,可多个逗号分隔,5.1起税票号存此列); 非空=已开票
            where.Add(param.Taxed
                ? "(cdefine12 IS NOT NULL AND LTRIM(RTRIM(cdefine12)) <> '')"
                : "(cdefine12 IS NULL OR LTRIM(RTRIM(cdefine12)) = '')");

            var whereClause = "WHERE " + string.Join(" AND ", where);
            var total = await conn.ExecuteScalarAsync<int>(
                $"SELECT COUNT(1) FROM dflview_customReport_DispatchForTax {whereClause}", dp);

            dp.Add("Offset", (param.Page - 1) * param.PageSize);
            dp.Add("PageSize", param.PageSize);
            // 旧版 SQL Server(U8)不支持 OFFSET/FETCH,用 ROW_NUMBER() 兼容分页
            var rows = await conn.QueryAsync<DispatchForTaxDto>(
                $@"SELECT * FROM (
                        SELECT *, ROW_NUMBER() OVER (ORDER BY ddate DESC, cdlcode) AS rn
                        FROM dflview_customReport_DispatchForTax {whereClause}
                    ) t
                    WHERE rn BETWEEN @Offset + 1 AND @Offset + @PageSize", dp);

            return (rows.ToList(), total);
        }, "QueryDispatchForTax") ?? (new List<DispatchForTaxDto>(), 0);
    }

    public async Task<bool> UpdateDispatchTaxNoAsync(long dlid, string? taxNo)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            var r = await conn.ExecuteAsync(
                "UPDATE DispatchList SET cdefine12 = @TaxNo WHERE dlid = @Dlid",
                new { Dlid = dlid, TaxNo = taxNo });
            return r > 0;
        }, "UpdateDispatchTaxNo");
    }

    public async Task<bool> UpdateDispatchDetailVerificationAsync(long idlsid, decimal? verifyQuantity, decimal? verifyAmount)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            var r = await conn.ExecuteAsync(
                "UPDATE DispatchLists SET cdefine27 = @VerifyQuantity, cdefine26 = @VerifyAmount WHERE AutoID = @Idlsid",
                new { Idlsid = idlsid, VerifyQuantity = verifyQuantity, VerifyAmount = verifyAmount });
            return r > 0;
        }, "UpdateDispatchDetailVerification");
    }

    public async Task<ErpCustomerRefDto?> GetCustomerByCodeAsync(string cusCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpCustomerRefDto>(
                @"SELECT ccuscode AS CusCode, ccusname AS CusName, cCusRegCode AS CusRegCode
                  FROM dflview_taxCustomerInfo WHERE ccuscode = @CusCode",
                new { CusCode = cusCode });
        }, "GetCustomerByCode");
    }

    public async Task<ErpInventoryRefDto?> GetInventoryByCodeAsync(string invCode)
    {
        return await SafeErpQueryAsync(async conn =>
        {
            return await conn.QueryFirstOrDefaultAsync<ErpInventoryRefDto>(
                @"SELECT cinvcode AS InvCode, cinvname AS InvName, cinvstd AS InvStd,
                         cinvdefine6 AS TaxCode
                  FROM dflview_taxInventoryInfo WHERE cinvcode = @InvCode",
                new { InvCode = invCode });
        }, "GetInventoryByCode");
    }

    // ==================== 批量开票（TaxBatchInvoice） ====================

    public async Task<(IEnumerable<UninvoicedDispatchRowDto> Rows, int Total)> QueryDispatchForBatchAsync(TaxDispatchForBatchQueryParam param)
    {
        return await SafeErpQueryAsync<(IEnumerable<UninvoicedDispatchRowDto> Rows, int Total)?>(async conn =>
        {
            // 视图函数 dflfn_taxBeforeCheck_Dispatch(@dateFrom,@dateTo)：NULL=当月；cDefine12 is null 已在函数内过滤未开票
            var where = new List<string>();
            var dp = new DynamicParameters();
            dp.Add("DateFrom", param.DateFrom);
            dp.Add("DateTo", param.DateTo);
            if (!string.IsNullOrWhiteSpace(param.CusName)) { where.Add("ccusname LIKE @CusName"); dp.Add("CusName", $"%{param.CusName}%"); }
            if (!string.IsNullOrWhiteSpace(param.Cdlcode)) { where.Add("cdlcode LIKE @Cdlcode"); dp.Add("Cdlcode", $"%{param.Cdlcode}%"); }
            var whereClause = where.Count > 0 ? "WHERE " + string.Join(" AND ", where) : "";

            // 旧版 SQL Server(2005) 不支持 OFFSET/FETCH，用 ROW_NUMBER() 兼容分页
            var total = await conn.ExecuteScalarAsync<int>(
                $"SELECT COUNT(1) FROM dflfn_taxBeforeCheck_Dispatch(@DateFrom, @DateTo) t {whereClause}", dp);

            dp.Add("Offset", (param.Page - 1) * param.PageSize);
            dp.Add("PageSize", param.PageSize);
            var rows = await conn.QueryAsync<UninvoicedDispatchRowDto>(
                $@"SELECT * FROM (
                        SELECT t.*, ROW_NUMBER() OVER (ORDER BY t.ddate DESC, t.cdlcode) AS rn
                        FROM dflfn_taxBeforeCheck_Dispatch(@DateFrom, @DateTo) t {whereClause}
                    ) x
                    WHERE rn BETWEEN @Offset + 1 AND @Offset + @PageSize", dp);

            return (rows.ToList(), total);
        }, "QueryDispatchForBatch") ?? (new List<UninvoicedDispatchRowDto>(), 0);
    }

    public async Task<bool> WriteCheckingLogAsync(DateTime checkTime, List<TaxBatchItemDto> items)
    {
        return await SafeErpQueryAsync<bool>(async conn =>
        {
            if (items == null || items.Count == 0) return false;
            var sql = $"INSERT INTO {_checkingLogTable} (orderid, cdlcode, checkTime, generationTime, idlsid) " +
                      "VALUES (@OrderId, @Cdlcode, @CheckTime, GETDATE(), @Idlsid)";
            // orderid = 发票流水号（手工录入）：同一流水号的多行归并开具一张税票（与 SP 按 orderid 分组一致）
            // C2 修复：整批写入包在事务中——原实现循环逐条 INSERT 无事务，
            // 中途失败会残留部分数据，导致 SP 生成时勾选明细与本地不一致。
            // 防回归：BeginTransaction 不会自动打开连接（Dapper 的 Execute/Query 才会），
            // 必须先 Open()，否则 ODBC/SqlClient 均抛 "The connection is closed"，曾导致生成批次 500。
            conn.Open();
            using var tx = conn.BeginTransaction();
            foreach (var it in items)
            {
                await conn.ExecuteAsync(sql, new
                {
                    OrderId = it.TaxAutoid,
                    it.Cdlcode,
                    CheckTime = checkTime,
                    it.Idlsid
                }, tx);
            }
            tx.Commit();
            return true;
        }, "WriteCheckingLog", false);
    }

    public async Task<bool> DeleteCheckingLogAsync(DateTime checkTime)
    {
        return await SafeErpQueryAsync<bool>(async conn =>
        {
            var r = await conn.ExecuteAsync(
                $"DELETE FROM {_checkingLogTable} WHERE checkTime = @CheckTime",
                new { CheckTime = checkTime });
            return r > 0;
        }, "DeleteCheckingLog", false);
    }

    public async Task<List<TaxBatchResultSetDto>?> CallGenerateTaxInvoiceDataAsync(DateTime checkTime)
    {
        // SafeErpQueryAsync 失败返回 fallback(null)：调用方检测 null 报错，避免静默当作生成 0 行
        return await SafeErpQueryAsync(conn =>
        {
            // 手写 ExecuteReader 不触发 Dapper 的自动 Open，需显式打开连接
            conn.Open();
            var resultSets = new List<TaxBatchResultSetDto>();
            using var cmd = conn.CreateCommand();
            cmd.CommandText = "dflproc_taxGenerateTaxInvoiceData";
            cmd.CommandType = CommandType.StoredProcedure;
            var p = cmd.CreateParameter();
            p.ParameterName = "@checkTime";
            p.Value = checkTime;
            cmd.Parameters.Add(p);

            using var reader = cmd.ExecuteReader();
            var resultSetIdx = 1;
            do
            {
                var rs = new TaxBatchResultSetDto { ResultSet = resultSetIdx };
                var colNames = new List<string>();
                for (var i = 0; i < reader.FieldCount; i++)
                    colNames.Add(reader.GetName(i));

                while (reader.Read())
                {
                    var row = new Dictionary<string, object?>();
                    for (var i = 0; i < reader.FieldCount; i++)
                        row[colNames[i]] = reader.IsDBNull(i) ? null : reader.GetValue(i);
                    rs.Rows.Add(row);
                }
                resultSets.Add(rs);
                resultSetIdx++;
            } while (reader.NextResult());

            return Task.FromResult(resultSets);
        }, "CallGenerateTaxInvoiceData");
    }

    public async Task BackfillInventoryTaxCodeAsync(IReadOnlyCollection<(string Cinvccode, string GoodsTaxCode)> items)
    {
        // 空值跳过：税收分类编码为空不回填，避免把 U8 已有值清掉
        var valid = items.Where(i => !string.IsNullOrWhiteSpace(i.GoodsTaxCode)).ToList();
        if (valid.Count == 0) return;

        // SafeErpWriteAsync：ERP 写失败必须抛异常中止（防"本地已保存而 U8 未写"的静默不一致）
        await SafeErpWriteAsync(async conn =>
        {
            foreach (var it in valid)
            {
                var affected = await conn.ExecuteAsync(
                    "UPDATE inventory SET cinvdefine5 = @GoodsTaxCode WHERE cinvccode = @Cinvccode",
                    new { it.Cinvccode, it.GoodsTaxCode });
                if (affected == 0)
                    throw new InvalidOperationException($"U8 中未找到存货分类 {it.Cinvccode}，未回填税收分类编码");
            }
            return true;
        }, "BackfillInventoryTaxCode");
    }

    public async Task<TaxU8RepairResult> RepairInventoryTaxCodesAsync(IReadOnlyDictionary<string, string> cinvccodeToTaxCode)
    {
        var result = new TaxU8RepairResult();
        var valid = cinvccodeToTaxCode
            .Where(kv => !string.IsNullOrWhiteSpace(kv.Key) && !string.IsNullOrWhiteSpace(kv.Value))
            .ToList();
        if (valid.Count == 0) return result;

        // SafeErpWriteAsync：ERP 写失败必须抛异常中止（防"已统计成功但实际未写"的静默不一致）
        await SafeErpWriteAsync(async conn =>
        {
            foreach (var kv in valid)
            {
                // 0) 分类是否存在：U8 中查不到该存货分类 → 未修复（本地无法定位 U8 行）
                var exists = await conn.ExecuteScalarAsync<int>(
                    "SELECT COUNT(1) FROM inventory WHERE cinvccode = @Cinvccode",
                    new { Cinvccode = kv.Key });
                if (exists == 0)
                {
                    result.Mismatch++;
                    result.Unrepaired.Add(new TaxU8RepairItem
                    {
                        Key = kv.Key,
                        Expected = kv.Value,
                        U8Current = null,
                        ReasonText = "U8 中未找到该存货分类"
                    });
                    continue;
                }

                // 1) 覆盖写（以本地为准，有值也覆盖）：与保存/导入回写原则一致
                // （WHERE cinvccode 天然命中该分类下全部存货行）
                var repaired = await conn.ExecuteAsync(
                    @"UPDATE inventory SET cinvdefine5 = @GoodsTaxCode
                      WHERE cinvccode = @Cinvccode",
                    new { Cinvccode = kv.Key, GoodsTaxCode = kv.Value });
                if (repaired > 0)
                    result.Repaired += repaired;
                else
                {
                    result.Mismatch++;
                    result.Unrepaired.Add(new TaxU8RepairItem
                    {
                        Key = kv.Key,
                        Expected = kv.Value,
                        U8Current = null,
                        ReasonText = "U8 存货更新影响 0 行"
                    });
                }
            }
            return result;
        }, "RepairInventoryTaxCode");

        return result;
    }

    public async Task<List<string>> BackfillCustomerInfoAsync(IReadOnlyCollection<TaxCustomerInfoDto> items)
    {
        // 空客户名称跳过：无法定位 U8 客户行
        var valid = items.Where(i => !string.IsNullOrWhiteSpace(i.CustomerName)).ToList();
        var notFound = new List<string>();
        if (valid.Count == 0) return notFound;

        // SafeErpWriteAsync：ERP 写失败必须抛异常中止（防"本地已保存而 U8 未写"的静默不一致）
        await SafeErpWriteAsync(async conn =>
        {
            foreach (var it in valid)
            {
                // 匹配行数校验：0 行（客户不存在）跳过并记录，由调用方决定处理（导入跳过+统计 / 保存抛异常）；
                // 1 行或多行（同名）均执行覆盖更新（WHERE cCusName 天然命中全部同名客户行）
                var matchCount = await conn.ExecuteScalarAsync<int>(
                    "SELECT COUNT(1) FROM Customer WHERE cCusName = @CustomerName",
                    new { it.CustomerName });
                if (matchCount == 0)
                {
                    notFound.Add(it.CustomerName);
                    continue;
                }

                // 覆盖写（以本地为准，有值也覆盖）：taxpayer_id→cCusRegCode, address→cCusAddress,
                // phone→cCusBP, bank_name→cCusBank, bank_account_number→cCusAccount, email→cCusEmail
                var affected = await conn.ExecuteAsync(
                    @"UPDATE Customer SET
                        cCusRegCode = @TaxpayerId,
                        cCusAddress = @Address,
                        cCusBP = @Phone,
                        cCusBank = @BankName,
                        cCusAccount = @BankAccountNumber,
                        cCusEmail = @Email
                      WHERE cCusName = @CustomerName",
                    new { it.CustomerName, it.TaxpayerId, it.Address, it.Phone, it.BankName, it.BankAccountNumber, it.Email });
                if (affected == 0)
                    throw new InvalidOperationException($"U8 客户 {it.CustomerName} 更新影响 0 行，未回写客户开票信息");
            }
            return true;
        }, "BackfillCustomerInfo");

        return notFound;
    }

    public async Task<TaxU8RepairResult> RepairCustomerInfosAsync(IReadOnlyCollection<TaxCustomerInfoDto> items)
    {
        var result = new TaxU8RepairResult();
        var valid = items
            .Where(i => !string.IsNullOrWhiteSpace(i.CustomerName))
            .ToList();
        if (valid.Count == 0) return result;

        // SafeErpWriteAsync：ERP 写失败必须抛异常中止（防"已统计成功但实际未写"的静默不一致）
        await SafeErpWriteAsync(async conn =>
        {
            foreach (var it in valid)
            {
                // 匹配行数校验：0 行（U8 无此客户）计入 Mismatch（未覆盖，仅统计不报错）；
                // 1 行或多行（同名）均执行覆盖更新——WHERE cCusName 天然命中全部同名客户行
                var matchCount = await conn.ExecuteScalarAsync<int>(
                    "SELECT COUNT(1) FROM Customer WHERE cCusName = @CustomerName",
                    new { it.CustomerName });
                if (matchCount == 0)
                {
                    result.Mismatch++;
                    result.Unrepaired.Add(new TaxU8RepairItem
                    {
                        Key = it.CustomerName,
                        Expected = it.TaxpayerId,
                        U8Current = null,
                        ReasonText = "U8 中未找到该客户"
                    });
                    continue;
                }

                var repaired = await conn.ExecuteAsync(
                    @"UPDATE Customer SET
                        cCusRegCode = @TaxpayerId,
                        cCusAddress = @Address,
                        cCusBP = @Phone,
                        cCusBank = @BankName,
                        cCusAccount = @BankAccountNumber,
                        cCusEmail = @Email
                      WHERE cCusName = @CustomerName",
                    new { it.CustomerName, it.TaxpayerId, it.Address, it.Phone, it.BankName, it.BankAccountNumber, it.Email });
                if (repaired > 0)
                    result.Repaired += repaired;
                else
                {
                    result.Mismatch++;
                    result.Unrepaired.Add(new TaxU8RepairItem
                    {
                        Key = it.CustomerName,
                        Expected = it.TaxpayerId,
                        U8Current = null,
                        ReasonText = "U8 客户更新影响 0 行"
                    });
                }
            }
            return result;
        }, "RepairCustomerInfo");

        return result;
    }

    public async Task UpsertCustomerInfoBaselinesAsync(IReadOnlyCollection<TaxCustomerInfoDto> items)
    {
        // 空客户名称跳过：基准表主键 customerName，空名无法同步
        var valid = items
            .Where(i => !string.IsNullOrWhiteSpace(i.CustomerName))
            .ToList();
        if (valid.Count == 0) return;

        await SafeErpWriteAsync(async conn =>
        {
            foreach (var it in valid)
            {
                // 与保存/导入回写 U8 同批同步：基准表按 customerName upsert（UPDATE 未命中才 INSERT），
                // SQL Server 2005 无 MERGE，用 UPDATE + INSERT 两步实现
                var updated = await conn.ExecuteAsync(
                    $@"UPDATE {_customerBaselineTable}
                       SET customerCategoryName = @CustomerCategoryName,
                           taxpayerID = @TaxpayerId,
                           shortCode = @ShortCode,
                           address = @Address,
                           phone = @Phone,
                           bankName = @BankName,
                           bankAccountNumber = @BankAccountNumber,
                           email = @Email,
                           isDefaultAddress = @IsDefaultAddress
                       WHERE customerName = @CustomerName",
                    new
                    {
                        it.CustomerName,
                        it.CustomerCategoryName,
                        it.TaxpayerId,
                        it.ShortCode,
                        it.Address,
                        it.Phone,
                        it.BankName,
                        it.BankAccountNumber,
                        it.Email,
                        it.IsDefaultAddress
                    });
                if (updated == 0)
                    await conn.ExecuteAsync(
                        $@"INSERT INTO {_customerBaselineTable} (
                              customerName, customerCategoryName, taxpayerID, shortCode,
                              address, phone, bankName, bankAccountNumber, email, isDefaultAddress)
                        VALUES (
                              @CustomerName, @CustomerCategoryName, @TaxpayerId, @ShortCode,
                              @Address, @Phone, @BankName, @BankAccountNumber, @Email, @IsDefaultAddress)",
                        new
                        {
                            it.CustomerName,
                            it.CustomerCategoryName,
                            it.TaxpayerId,
                            it.ShortCode,
                            it.Address,
                            it.Phone,
                            it.BankName,
                            it.BankAccountNumber,
                            it.Email,
                            it.IsDefaultAddress
                        });
            }
            return true;
        }, "UpsertCustomerInfoBaseline");
    }

    public async Task UpsertGoodsTaxCodeBaselinesAsync(IReadOnlyCollection<(string Cinvccode, string Cinvcname, string GoodsTaxCode)> items)
    {
        // 空分类编码跳过：基准表主键 cInvCCode，空编码无法同步
        var valid = items
            .Where(i => !string.IsNullOrWhiteSpace(i.Cinvccode))
            .ToList();
        if (valid.Count == 0) return;

        await SafeErpWriteAsync(async conn =>
        {
            foreach (var it in valid)
            {
                var updated = await conn.ExecuteAsync(
                    $@"UPDATE {_goodsBaselineTable}
                       SET cInvCName = @Cinvcname, goodsTaxCode = @GoodsTaxCode
                       WHERE cInvCCode = @Cinvccode",
                    new { it.Cinvccode, it.Cinvcname, it.GoodsTaxCode });
                if (updated == 0)
                    await conn.ExecuteAsync(
                        $@"INSERT INTO {_goodsBaselineTable} (cInvCCode, cInvCName, goodsTaxCode)
                        VALUES (@Cinvccode, @Cinvcname, @GoodsTaxCode)",
                        new { it.Cinvccode, it.Cinvcname, it.GoodsTaxCode });
            }
            return true;
        }, "UpsertGoodsTaxCodeBaseline");
    }

    public Task ClearGoodsTaxCodeBaselinesAsync()
    {
        // 与 ClearBaseData(goods) 联动：先清基准再清本地 PG，
        // 防止定时修复（dflproc_taxRepairGoodsU8）在本地已清空后用旧基准回写 U8
        return SafeErpWriteAsync(async conn =>
        {
            await conn.ExecuteAsync($@"DELETE FROM {_goodsBaselineTable}");
            return true;
        }, "ClearGoodsTaxCodeBaseline");
    }

    public Task ClearCustomerInfoBaselinesAsync()
    {
        // 与 ClearBaseData(customer) 联动：同商品税收编码原则
        return SafeErpWriteAsync(async conn =>
        {
            await conn.ExecuteAsync($@"DELETE FROM {_customerBaselineTable}");
            return true;
        }, "ClearCustomerInfoBaseline");
    }
}
