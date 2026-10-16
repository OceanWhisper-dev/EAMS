using Dapper;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using Npgsql;
using System.Data;
using System.Text.Json;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 批量开票仓储实现（eams2026 PostgreSQL 主库）
/// 表：erp_tax_batch / erp_tax_batch_detail / erp_tax_batch_result /
///     erp_tax_template / erp_tax_template_column_map / erp_tax_field_dict /
///     tax_goods_tax_code / tax_customer_info
/// </summary>
public class TaxBatchInvoiceRepository : ITaxBatchInvoiceRepository
{
    private readonly DbConnectionFactory _db;

    public TaxBatchInvoiceRepository(DbConnectionFactory db)
    {
        _db = db;
    }

    // ==================== 批次 ====================

    public async Task<long> CreateBatchAsync(TaxBatchDto batch)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<long>(
            @"INSERT INTO erp_tax_batch
                (check_time, batch_no, date_from, date_to, total_count, result_count, zk_warn_count, status, created_by)
              VALUES (@CheckTime, @BatchNo, @DateFrom, @DateTo, @TotalCount, @ResultCount, @ZkWarnCount, @Status, @CreatedBy)
              RETURNING id",
            new
            {
                batch.CheckTime, batch.BatchNo, batch.DateFrom, batch.DateTo,
                batch.TotalCount, batch.ResultCount, batch.ZkWarnCount, batch.Status, batch.CreatedBy
            });
    }

    public async Task SaveBatchDetailsAsync(long batchId, List<TaxBatchItemDto> items)
    {
        if (items == null || items.Count == 0) return;
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        foreach (var it in items)
        {
            await conn.ExecuteAsync(
                @"INSERT INTO erp_tax_batch_detail
                    (batch_id, idlsid, taxautoid, cdlcode, ddate, ccuscode, ccusname, cinvcode, cinvname, cinvstd,
                     quantity, unit_price, sum, tax_rate, cinvccode, is_zk, memo)
                  VALUES (@BatchId, @Idlsid, @TaxAutoid, @Cdlcode, @Ddate, @Ccuscode, @Ccusname, @Cinvcode, @Cinvname, @Cinvstd,
                     @Quantity, @UnitPrice, @Sum, @TaxRate, @Cinvccode, @IsZk, @Memo)",
                new
                {
                    BatchId = batchId,
                    it.Idlsid, it.TaxAutoid, it.Cdlcode, it.Ddate, it.Ccuscode, it.Ccusname,
                    it.Cinvcode, it.Cinvname, it.Cinvstd, it.Quantity, it.UnitPrice, it.Sum,
                    it.TaxRate, it.Cinvccode,
                    IsZk = it.Cinvccode == "0002" && it.Sum.HasValue && it.Sum.Value > 0,
                    Memo = it.Memo ?? string.Empty
                }, tx);
        }
        tx.Commit();
    }

    public async Task<TaxBatchDto?> GetBatchAsync(long batchId)
    {
        using var conn = _db.CreateConnection();
        var main = await conn.QueryFirstOrDefaultAsync<TaxBatchDto>(
            "SELECT id, check_time AS CheckTime, batch_no AS BatchNo, date_from AS DateFrom, date_to AS DateTo, " +
            "total_count AS TotalCount, result_count AS ResultCount, zk_warn_count AS ZkWarnCount, status, created_by AS CreatedBy, created_at AS CreatedAt " +
            "FROM erp_tax_batch WHERE id = @BatchId", new { BatchId = batchId });
        if (main == null) return null;

        main.Details = (await conn.QueryAsync<TaxBatchDetailDto>(
            @"SELECT id, batch_id AS BatchId, idlsid, taxautoid AS TaxAutoid, cdlcode, ddate, ccuscode, ccusname, cinvcode, cinvname, cinvstd,
                     quantity, unit_price AS UnitPrice, sum, tax_rate AS TaxRate, cinvccode, is_zk AS IsZk, memo
              FROM erp_tax_batch_detail WHERE batch_id = @BatchId ORDER BY id",
            new { BatchId = batchId })).ToList();
        main.ResultSets = await GetBatchResultsAsync(batchId);
        return main;
    }

    public async Task<PagedResult<TaxBatchDto>> ListBatchesAsync(int page, int pageSize)
    {
        using var conn = _db.CreateConnection();
        var total = await conn.ExecuteScalarAsync<int>("SELECT COUNT(1) FROM erp_tax_batch");
        var rows = await conn.QueryAsync<TaxBatchDto>(
            @"SELECT id, check_time AS CheckTime, batch_no AS BatchNo, date_from AS DateFrom, date_to AS DateTo,
                     total_count AS TotalCount, result_count AS ResultCount, zk_warn_count AS ZkWarnCount, status,
                     created_by AS CreatedBy, created_at AS CreatedAt
              FROM erp_tax_batch
              ORDER BY id DESC
              OFFSET @Offset LIMIT @PageSize",
            new { Offset = (page - 1) * pageSize, PageSize = pageSize });
        return new PagedResult<TaxBatchDto>(rows, total, page, pageSize);
    }

    public async Task UpdateBatchStatsAsync(long batchId, int resultCount, int zkWarnCount, string status)
    {
        using var conn = _db.CreateConnection();
        await conn.ExecuteAsync(
            @"UPDATE erp_tax_batch SET result_count = @ResultCount, zk_warn_count = @ZkWarnCount,
               status = @Status, updated_at = NOW() WHERE id = @BatchId",
            new { BatchId = batchId, ResultCount = resultCount, ZkWarnCount = zkWarnCount, Status = status });
    }

    /// <summary>
    /// 原子抢占生成锁（幂等防双击/并发）：
    /// 仅当批次 status='GENERATED'（可生成）时置为 'GENERATING'，返回 true；
    /// 否则（已在生成/已导出）返回 false，拒绝重复调用。
    /// </summary>
    public async Task<bool> TryBeginGenerateAsync(long batchId)
    {
        using var conn = _db.CreateConnection();
        var n = await conn.ExecuteAsync(
            @"UPDATE erp_tax_batch SET status = 'GENERATING', updated_at = NOW()
              WHERE id = @BatchId AND status = 'GENERATED'",
            new { BatchId = batchId });
        return n > 0;
    }

    /// <summary>释放生成锁：把 GENERATING 回退为 GENERATED（失败后允许重试）</summary>
    public async Task<bool> UnlockGenerateAsync(long batchId)
    {
        using var conn = _db.CreateConnection();
        var n = await conn.ExecuteAsync(
            @"UPDATE erp_tax_batch SET status = 'GENERATED', updated_at = NOW()
              WHERE id = @BatchId AND status = 'GENERATING'",
            new { BatchId = batchId });
        return n > 0;
    }

    public async Task<List<long>> GetGeneratedIdlsidsAsync(DateTime? dateFrom, DateTime? dateTo)
    {
        using var conn = _db.CreateConnection();
        // 结束日期含当天：在 C# 侧加一天；参数显式指定 DbType，避免 NULL 时 PostgreSQL 无法推断参数类型（42P08）
        var dp = new DynamicParameters();
        dp.Add("DateFrom", (object?)dateFrom ?? DBNull.Value, DbType.DateTime);
        dp.Add("DateTo", (object?)(dateTo?.AddDays(1)) ?? DBNull.Value, DbType.DateTime);
        var rows = await conn.QueryAsync<long>(
            @"SELECT DISTINCT d.idlsid
              FROM erp_tax_batch_detail d
              JOIN erp_tax_batch b ON b.id = d.batch_id
              WHERE (@DateFrom IS NULL OR b.check_time >= @DateFrom)
                AND (@DateTo IS NULL OR b.check_time < @DateTo)",
            dp);
        return rows.ToList();
    }

    // ==================== 生成结果 ====================

    public async Task SaveBatchResultsAsync(long batchId, List<TaxBatchResultSetDto> resultSets)
    {
        if (resultSets == null || resultSets.Count == 0) return;
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        foreach (var rs in resultSets)
        {
            var rowNo = 1;
            foreach (var row in rs.Rows)
            {
                var payloadJson = JsonSerializer.Serialize(row);
                await conn.ExecuteAsync(
                    @"INSERT INTO erp_tax_batch_result (batch_id, result_set, row_no, payload)
                      VALUES (@BatchId, @ResultSet, @RowNo, CAST(@Payload AS jsonb))",
                    new { BatchId = batchId, ResultSet = rs.ResultSet, RowNo = rowNo, Payload = payloadJson }, tx);
                rowNo++;
            }
        }
        tx.Commit();
    }

    public async Task<List<TaxBatchResultSetDto>> GetBatchResultsAsync(long batchId)
    {
        using var conn = _db.CreateConnection();
        // 强类型读取，避免 Dapper dynamic 行在 Npgsql 下的类型转换问题
        var rows = (await conn.QueryAsync<TaxBatchResultRowDto>(
            @"SELECT result_set AS ResultSet, row_no AS RowNo, payload AS Payload
              FROM erp_tax_batch_result
              WHERE batch_id = @BatchId ORDER BY result_set, row_no",
            new { BatchId = batchId })).ToList();
        var grouped = rows.GroupBy(r => r.ResultSet).OrderBy(g => g.Key);
        var result = new List<TaxBatchResultSetDto>();
        foreach (var g in grouped)
        {
            var rs = new TaxBatchResultSetDto { ResultSet = g.Key };
            foreach (var r in g)
            {
                var dict = !string.IsNullOrEmpty(r.Payload)
                    ? JsonSerializer.Deserialize<Dictionary<string, object?>>(r.Payload) ?? new()
                    : new Dictionary<string, object?>();
                // 导出修复（防回归：勿移除）——jsonb 反序列化后标量值为 JsonElement，
                // 直接赋给 EPPlus 单元格会抛异常/写错；统一转为基础类型（string/decimal/...）
                foreach (var k in dict.Keys.ToList())
                    dict[k] = NormalizeJsonValue(dict[k]);
                rs.Rows.Add(dict);
            }
            result.Add(rs);
        }
        return result;
    }

    /// <summary>
    /// 将 jsonb 反序列化得到的 JsonElement 统一转为基础类型，供 EPPlus 单元格写入。
    /// 防回归：勿移除——若不转换，导出时金额/字符串列会因类型不兼容而失败或乱码。
    /// </summary>
    private static object? NormalizeJsonValue(object? value)
    {
        if (value is not global::System.Text.Json.JsonElement el) return value;
        return el.ValueKind switch
        {
            global::System.Text.Json.JsonValueKind.String => el.GetString(),
            global::System.Text.Json.JsonValueKind.Number => el.TryGetDecimal(out var d) ? d : el.ToString(),
            global::System.Text.Json.JsonValueKind.True => true,
            global::System.Text.Json.JsonValueKind.False => false,
            global::System.Text.Json.JsonValueKind.Null or global::System.Text.Json.JsonValueKind.Undefined => null,
            // 嵌套对象/数组：JSON 文本展示（导出场景按文本处理）
            _ => el.GetRawText()
        };
    }

    // ==================== 模板 ====================

    public async Task<long> SaveTemplateAsync(TaxTemplateDto template)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        var sheetNamesJson = JsonSerializer.Serialize(template.SheetNames ?? new List<string>());
        var templateId = await conn.ExecuteScalarAsync<long>(
            @"INSERT INTO erp_tax_template (name, version_no, file_name, sheet_count, sheet_names, file_bytes, active, created_by)
              VALUES (@Name, @VersionNo, @FileName, @SheetCount, CAST(@SheetNamesJson AS jsonb), @FileBytes, @Active, @CreatedBy)
              RETURNING id",
            new { template.Name, template.VersionNo, template.FileName, template.SheetCount, SheetNamesJson = sheetNamesJson, template.FileBytes, template.Active, CreatedBy = 1L }, tx);

        if (template.ColumnMaps != null && template.ColumnMaps.Count > 0)
        {
            foreach (var m in template.ColumnMaps)
            {
                await conn.ExecuteAsync(
                    @"INSERT INTO erp_tax_template_column_map
                        (template_id, sheet_index, template_col, template_col_idx, result_set, source_field, map_status)
                      VALUES (@TemplateId, @SheetIndex, @TemplateCol, @TemplateColIdx, @ResultSet, @SourceField, @MapStatus)",
                    new
                    {
                        TemplateId = templateId, m.SheetIndex, m.TemplateCol, m.TemplateColIdx,
                        m.ResultSet, m.SourceField, m.MapStatus
                    }, tx);
            }
        }
        tx.Commit();
        return templateId;
    }

    public async Task<List<TaxTemplateDto>> ListTemplatesAsync()
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxTemplateDto>(
            @"SELECT id, name, version_no AS VersionNo, file_name AS FileName, sheet_count AS SheetCount,
                     sheet_names AS SheetNamesJson, active, created_at AS CreatedAt
              FROM erp_tax_template ORDER BY id DESC");
        var list = rows.Select(r => { r.SheetNames = ParseSheetNames(r.SheetNamesJson); return r; }).ToList();
        if (list.Count > 0)
        {
            // C5 修复：一次 IN 查询批量加载全部模板的列映射，替代逐模板 GetColumnMapsAsync（N+1，每项新开连接）
            var templateIds = list.Select(t => t.Id).ToArray();
            var maps = (await conn.QueryAsync<TaxTemplateColumnMapDto>(
                @"SELECT template_id AS TemplateId, sheet_index AS SheetIndex, template_col AS TemplateCol,
                         template_col_idx AS TemplateColIdx, result_set AS ResultSet, source_field AS SourceField, map_status AS MapStatus
                  FROM erp_tax_template_column_map
                  WHERE template_id = ANY(@TemplateIds)
                  ORDER BY sheet_index, template_col_idx",
                new { TemplateIds = templateIds })).ToList();
            foreach (var t in list)
                t.ColumnMaps = maps.Where(m => m.TemplateId == t.Id).ToList();
        }
        return list;
    }

    private async Task<List<TaxTemplateColumnMapDto>> GetColumnMapsAsync(long templateId)
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<TaxTemplateColumnMapDto>(
            @"SELECT template_id AS TemplateId, sheet_index AS SheetIndex, template_col AS TemplateCol,
                     template_col_idx AS TemplateColIdx, result_set AS ResultSet, source_field AS SourceField, map_status AS MapStatus
              FROM erp_tax_template_column_map WHERE template_id = @TemplateId ORDER BY sheet_index, template_col_idx",
            new { TemplateId = templateId })).ToList();
    }

    public async Task ActivateTemplateAsync(long templateId)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        var name = await conn.ExecuteScalarAsync<string>(
            "SELECT name FROM erp_tax_template WHERE id = @TemplateId", new { TemplateId = templateId }, tx);
        if (string.IsNullOrEmpty(name)) { tx.Rollback(); return; }
        await conn.ExecuteAsync(
            "UPDATE erp_tax_template SET active = FALSE WHERE name = @Name", new { Name = name }, tx);
        await conn.ExecuteAsync(
            "UPDATE erp_tax_template SET active = TRUE WHERE id = @TemplateId", new { TemplateId = templateId }, tx);
        tx.Commit();
    }

    public async Task<TaxTemplateDto?> GetTemplateAsync(long templateId)
    {
        using var conn = _db.CreateConnection();
        var t = await conn.QueryFirstOrDefaultAsync<TaxTemplateDto>(
            @"SELECT id, name, version_no AS VersionNo, file_name AS FileName, sheet_count AS SheetCount,
                     sheet_names AS SheetNamesJson, file_bytes AS FileBytes, active, created_at AS CreatedAt
              FROM erp_tax_template WHERE id = @TemplateId", new { TemplateId = templateId });
        if (t == null) return null;
        t.SheetNames = ParseSheetNames(t.SheetNamesJson);
        t.ColumnMaps = await GetColumnMapsAsync(templateId);
        return t;
    }

    public async Task<bool> DeleteTemplateAsync(long templateId)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        // 级联删除列映射（先删子表再删主表，避免依赖外键级联顺序问题）
        await conn.ExecuteAsync(
            "DELETE FROM erp_tax_template_column_map WHERE template_id = @TemplateId",
            new { TemplateId = templateId }, tx);
        var deleted = await conn.ExecuteAsync(
            "DELETE FROM erp_tax_template WHERE id = @TemplateId",
            new { TemplateId = templateId }, tx);
        tx.Commit();
        return deleted > 0;
    }

    public async Task<TaxTemplateDto?> GetActiveTemplateAsync()
    {
        using var conn = _db.CreateConnection();
        var t = await conn.QueryFirstOrDefaultAsync<TaxTemplateDto>(
            @"SELECT id, name, version_no AS VersionNo, file_name AS FileName, sheet_count AS SheetCount,
                     sheet_names AS SheetNamesJson, file_bytes AS FileBytes, active, created_at AS CreatedAt
              FROM erp_tax_template WHERE active = TRUE ORDER BY id DESC LIMIT 1");
        if (t == null) return null;
        t.SheetNames = ParseSheetNames(t.SheetNamesJson);
        t.ColumnMaps = await GetColumnMapsAsync(t.Id);
        return t;
    }

    /// <summary>解析 sheet_names JSONB 列 → 名称列表</summary>
    private static List<string> ParseSheetNames(string? json)
    {
        if (string.IsNullOrWhiteSpace(json)) return new List<string>();
        try { return JsonSerializer.Deserialize<List<string>>(json) ?? new List<string>(); }
        catch { return new List<string>(); }
    }

    public async Task UpdateTemplateMappingsAsync(long templateId, List<TaxTemplateColumnMapDto> mappings)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        await conn.ExecuteAsync(
            "DELETE FROM erp_tax_template_column_map WHERE template_id = @TemplateId", new { TemplateId = templateId }, tx);
        if (mappings != null)
        {
            foreach (var m in mappings)
            {
                await conn.ExecuteAsync(
                    @"INSERT INTO erp_tax_template_column_map
                        (template_id, sheet_index, template_col, template_col_idx, result_set, source_field, map_status)
                      VALUES (@TemplateId, @SheetIndex, @TemplateCol, @TemplateColIdx, @ResultSet, @SourceField, @MapStatus)",
                    new
                    {
                        TemplateId = templateId, m.SheetIndex, m.TemplateCol, m.TemplateColIdx,
                        m.ResultSet, m.SourceField, m.MapStatus
                    }, tx);
            }
        }
        tx.Commit();
    }

    public async Task<Dictionary<string, TaxGoodsTaxCodeDto>> GetGoodsTaxCodesByCinvccodesAsync(IEnumerable<string> cinvccodes)
    {
        var codes = cinvccodes?.Where(c => !string.IsNullOrWhiteSpace(c)).Distinct().ToList() ?? new List<string>();
        if (codes.Count == 0) return new Dictionary<string, TaxGoodsTaxCodeDto>();
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxGoodsTaxCodeDto>(
            @"SELECT cinvccode AS Cinvccode, cinvcname AS Cinvcname, goods_tax_code AS GoodsTaxCode
              FROM tax_goods_tax_code WHERE cinvccode = ANY(@Codes)",
            new { Codes = codes });
        return rows.ToDictionary(r => r.Cinvccode);
    }

    public async Task<List<TaxGoodsTaxCodeDto>> GetAllGoodsTaxCodesAsync()
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<TaxGoodsTaxCodeDto>(
            @"SELECT cinvccode AS Cinvccode, cinvcname AS Cinvcname, goods_tax_code AS GoodsTaxCode
              FROM tax_goods_tax_code")).ToList();
    }

    public async Task<Dictionary<string, TaxCustomerInfoDto>> GetCustomerInfosByNamesAsync(IEnumerable<string> customerNames)
    {
        var names = customerNames?.Where(n => !string.IsNullOrWhiteSpace(n)).Distinct().ToList() ?? new List<string>();
        if (names.Count == 0) return new Dictionary<string, TaxCustomerInfoDto>();
        using var conn = _db.CreateConnection();
        // 同一客户多行时优先取默认地址行（is_default_address 非空），否则取 autoid 最小
        var rows = await conn.QueryAsync<TaxCustomerInfoDto>(
            @"SELECT DISTINCT ON (customer_name)
                     autoid, customer_name AS CustomerName, taxpayer_id AS TaxpayerId, short_code AS ShortCode,
                     address, phone, bank_name AS BankName, bank_account_number AS BankAccountNumber,
                     email, is_default_address AS IsDefaultAddress, customer_category_name AS CustomerCategoryName
              FROM tax_customer_info
              WHERE customer_name = ANY(@Names)
              ORDER BY customer_name,
                       CASE WHEN is_default_address IS NOT NULL AND is_default_address <> '' THEN 0 ELSE 1 END,
                       autoid",
            new { Names = names });
        return rows.ToDictionary(r => r.CustomerName);
    }

    // ==================== 字段字典 ====================

    public async Task<List<TaxFieldDictDto>> ListFieldDictAsync()
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<TaxFieldDictDto>(
            @"SELECT result_set AS ResultSet, field_name AS FieldName, label
              FROM erp_tax_field_dict ORDER BY result_set, field_name")).ToList();
    }

    // ==================== 基础数据 ====================

    public async Task<PagedResult<TaxGoodsTaxCodeDto>> ListGoodsTaxCodesAsync(string? keyword, int page, int pageSize)
    {
        using var conn = _db.CreateConnection();
        var where = "WHERE (@Keyword IS NULL OR @Keyword = '' OR cinvccode ILIKE @Like OR cinvcname ILIKE @Like)";
        var total = await conn.ExecuteScalarAsync<int>(
            $"SELECT COUNT(1) FROM tax_goods_tax_code {where}",
            new { Keyword = keyword, Like = $"%{keyword}%" });
        var rows = await conn.QueryAsync<TaxGoodsTaxCodeDto>(
            $@"SELECT cinvccode AS Cinvccode, cinvcname AS Cinvcname, goods_tax_code AS GoodsTaxCode
               FROM tax_goods_tax_code {where}
               ORDER BY cinvccode LIMIT @PageSize OFFSET @Offset",
            new { Keyword = keyword, Like = $"%{keyword}%", PageSize = pageSize, Offset = (page - 1) * pageSize });
        return new PagedResult<TaxGoodsTaxCodeDto>(rows, total, page, pageSize);
    }

    public async Task<(int Inserted, int Updated)> UpsertGoodsTaxCodesAsync(List<TaxGoodsTaxCodeDto> items)
    {
        if (items == null || items.Count == 0) return (0, 0);
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        var inserted = 0;
        var updated = 0;
        foreach (var it in items)
        {
            // TD-IMPORT 修复：RETURNING (xmax = 0) 区分新增（xmax=0）与冲突更新（xmax≠0），
            // 使导入结果能报告"新增 N 条 / 已有 M 条"
            var row = await conn.QuerySingleOrDefaultAsync<int>(
                @"INSERT INTO tax_goods_tax_code (cinvccode, cinvcname, goods_tax_code)
                  VALUES (@Cinvccode, @Cinvcname, @GoodsTaxCode)
                  ON CONFLICT (cinvccode) DO UPDATE SET
                    cinvcname = EXCLUDED.cinvcname, goods_tax_code = EXCLUDED.goods_tax_code
                  RETURNING (xmax = 0)::int",
                new { it.Cinvccode, it.Cinvcname, it.GoodsTaxCode }, tx);
            if (row == 1) inserted++; else updated++;
        }
        tx.Commit();
        return (inserted, updated);
    }

    public async Task<bool> SaveGoodsTaxCodeAsync(TaxGoodsTaxCodeDto item)
    {
        using var conn = _db.CreateConnection();
        var r = await conn.ExecuteAsync(
            @"INSERT INTO tax_goods_tax_code (cinvccode, cinvcname, goods_tax_code)
              VALUES (@Cinvccode, @Cinvcname, @GoodsTaxCode)
              ON CONFLICT (cinvccode) DO UPDATE SET
                cinvcname = EXCLUDED.cinvcname, goods_tax_code = EXCLUDED.goods_tax_code",
            new { item.Cinvccode, item.Cinvcname, item.GoodsTaxCode });
        return r > 0;
    }

    public async Task<bool> DeleteGoodsTaxCodeAsync(string cinvccode)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "DELETE FROM tax_goods_tax_code WHERE cinvccode = @Cinvccode",
            new { Cinvccode = cinvccode }) > 0;
    }

    public async Task<int> ClearGoodsTaxCodesAsync()
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync("DELETE FROM tax_goods_tax_code");
    }

    public async Task<PagedResult<TaxCustomerInfoDto>> ListCustomerInfosAsync(string? keyword, int page, int pageSize)
    {
        using var conn = _db.CreateConnection();
        var where = "WHERE (@Keyword IS NULL OR @Keyword = '' OR customer_name ILIKE @Like OR taxpayer_id ILIKE @Like)";
        var total = await conn.ExecuteScalarAsync<int>(
            $"SELECT COUNT(1) FROM tax_customer_info {where}",
            new { Keyword = keyword, Like = $"%{keyword}%" });
        var rows = await conn.QueryAsync<TaxCustomerInfoDto>(
            $@"SELECT autoid, customer_name AS CustomerName, taxpayer_id AS TaxpayerId, short_code AS ShortCode,
                      address, phone, bank_name AS BankName, bank_account_number AS BankAccountNumber,
                      email, is_default_address AS IsDefaultAddress, customer_category_name AS CustomerCategoryName
               FROM tax_customer_info {where}
               ORDER BY autoid LIMIT @PageSize OFFSET @Offset",
            new { Keyword = keyword, Like = $"%{keyword}%", PageSize = pageSize, Offset = (page - 1) * pageSize });
        return new PagedResult<TaxCustomerInfoDto>(rows, total, page, pageSize);
    }

    public async Task<List<TaxCustomerInfoDto>> GetAllCustomerInfosAsync()
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<TaxCustomerInfoDto>(
            @"SELECT autoid, customer_name AS CustomerName, taxpayer_id AS TaxpayerId, short_code AS ShortCode,
                    address, phone, bank_name AS BankName, bank_account_number AS BankAccountNumber,
                    email, is_default_address AS IsDefaultAddress, customer_category_name AS CustomerCategoryName
              FROM tax_customer_info")).ToList();
    }

    public async Task<(int Inserted, int Updated)> UpsertCustomerInfosAsync(List<TaxCustomerInfoDto> items)
    {
        if (items == null || items.Count == 0) return (0, 0);
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();
        var inserted = 0;
        var updated = 0;
        foreach (var it in items)
        {
            if (string.IsNullOrWhiteSpace(it.CustomerName)) continue;
            // 唯一键 = 客户名称 + 纳税人识别号（历史表无唯一约束，不能依赖 ON CONFLICT）：
            // 已存在 → 更新该行（计已有 updated）；不存在 → 插入（计新增 inserted）。重复导入幂等。
            var affected = await conn.ExecuteAsync(
                @"UPDATE tax_customer_info SET
                    short_code = @ShortCode, address = @Address, phone = @Phone,
                    bank_name = @BankName, bank_account_number = @BankAccountNumber,
                    email = @Email, is_default_address = @IsDefaultAddress,
                    customer_category_name = @CustomerCategoryName
                  WHERE customer_name = @CustomerName AND taxpayer_id = @TaxpayerId",
                new
                {
                    it.CustomerName, it.TaxpayerId, it.ShortCode, it.Address, it.Phone, it.BankName,
                    it.BankAccountNumber, it.Email, it.IsDefaultAddress, it.CustomerCategoryName
                }, tx);
            if (affected > 0)
            {
                updated++;
                continue;
            }
            inserted += await conn.ExecuteAsync(
                @"INSERT INTO tax_customer_info
                    (customer_name, taxpayer_id, short_code, address, phone, bank_name, bank_account_number, email, is_default_address, customer_category_name)
                  VALUES (@CustomerName, @TaxpayerId, @ShortCode, @Address, @Phone, @BankName, @BankAccountNumber, @Email, @IsDefaultAddress, @CustomerCategoryName)",
                new
                {
                    it.CustomerName, it.TaxpayerId, it.ShortCode, it.Address, it.Phone, it.BankName,
                    it.BankAccountNumber, it.Email, it.IsDefaultAddress, it.CustomerCategoryName
                }, tx);
        }
        tx.Commit();
        return (inserted, updated);
    }

    public async Task<bool> SaveCustomerInfoAsync(TaxCustomerInfoDto item)
    {
        using var conn = _db.CreateConnection();
        int r;
        if (item.Autoid > 0)
        {
            // 更新既有记录
            r = await conn.ExecuteAsync(
                @"UPDATE tax_customer_info SET
                    customer_name = @CustomerName, taxpayer_id = @TaxpayerId, short_code = @ShortCode,
                    address = @Address, phone = @Phone, bank_name = @BankName,
                    bank_account_number = @BankAccountNumber, email = @Email,
                    is_default_address = @IsDefaultAddress, customer_category_name = @CustomerCategoryName
                  WHERE autoid = @Autoid",
                new
                {
                    item.Autoid, item.CustomerName, item.TaxpayerId, item.ShortCode, item.Address,
                    item.Phone, item.BankName, item.BankAccountNumber, item.Email,
                    item.IsDefaultAddress, item.CustomerCategoryName
                });
        }
        else
        {
            // 新增
            r = await conn.ExecuteAsync(
                @"INSERT INTO tax_customer_info
                    (customer_name, taxpayer_id, short_code, address, phone, bank_name, bank_account_number, email, is_default_address, customer_category_name)
                  VALUES (@CustomerName, @TaxpayerId, @ShortCode, @Address, @Phone, @BankName, @BankAccountNumber, @Email, @IsDefaultAddress, @CustomerCategoryName)",
                new
                {
                    item.CustomerName, item.TaxpayerId, item.ShortCode, item.Address, item.Phone,
                    item.BankName, item.BankAccountNumber, item.Email, item.IsDefaultAddress,
                    item.CustomerCategoryName
                });
        }
        return r > 0;
    }

    public async Task<bool> DeleteCustomerInfoAsync(int autoid)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "DELETE FROM tax_customer_info WHERE autoid = @Autoid",
            new { Autoid = autoid }) > 0;
    }

    public async Task<int> ClearCustomerInfosAsync()
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync("DELETE FROM tax_customer_info");
    }
}
