using Dapper;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using System.Transactions;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// U8 EAI 数据交换仓储实现（PostgreSQL：eai_filter / eai_replace / eai_log）
/// 迁移自 WinForms 工具 EAIExchange_0.3 的 exchange.DAL（Dos.ORM → Dapper）
/// 配置表隔离键 acc_id + vouch_name（代替原 accId+vouchId，Vouch 表不迁移）
/// </summary>
public class EaiExchangeRepository : IEaiExchangeRepository
{
    private readonly DbConnectionFactory _db;

    public EaiExchangeRepository(DbConnectionFactory db)
    {
        _db = db;
    }

    // ==================== 查询条件（eai_filter） ====================

    public async Task<List<EaiFilterDto>> GetFiltersAsync(string accId, string vouchName)
    {
        using var conn = _db.CreateConnection();
        const string sql = @"
            SELECT id, acc_id, vouch_name, filter_field, filter_comp, filter_value,
                   filter_link, filter_where_script, filter_display
              FROM eai_filter
             WHERE acc_id = @AccId AND vouch_name = @VouchName
               AND is_deleted = FALSE AND filter_where_script IS NULL
             ORDER BY id";
        return (await conn.QueryAsync<EaiFilterDto>(sql, new { AccId = accId, VouchName = vouchName })).ToList();
    }

    public async Task<EaiFilterDto?> GetWhereScriptAsync(string accId, string vouchName)
    {
        using var conn = _db.CreateConnection();
        const string sql = @"
            SELECT id, acc_id, vouch_name, filter_field, filter_comp, filter_value,
                   filter_link, filter_where_script, filter_display
              FROM eai_filter
             WHERE acc_id = @AccId AND vouch_name = @VouchName
               AND is_deleted = FALSE AND filter_where_script IS NOT NULL
             ORDER BY id LIMIT 1";
        return await conn.QueryFirstOrDefaultAsync<EaiFilterDto>(sql, new { AccId = accId, VouchName = vouchName });
    }

    public async Task SaveFiltersAsync(EaiFilterSaveRequest request, long userId)
    {
        using var conn = _db.CreateConnection();
        using var scope = new TransactionScope(TransactionScopeAsyncFlowOption.Enabled);

        var keepIds = new List<int>();

        foreach (var f in request.Filters)
        {
            if (f.Id > 0)
            {
                await conn.ExecuteAsync(@"
                    UPDATE eai_filter
                       SET filter_field = @FilterField, filter_comp = @FilterComp, filter_value = @FilterValue,
                           filter_link = @FilterLink, filter_where_script = @FilterWhereScript,
                           filter_display = @FilterDisplay, updated_at = NOW(), updated_by = @UserId
                     WHERE id = @Id AND acc_id = @AccId AND vouch_name = @VouchName",
                    new
                    {
                        f.FilterField, f.FilterComp, f.FilterValue, f.FilterLink, f.FilterWhereScript,
                        f.FilterDisplay, f.Id, request.AccId, request.VouchName, UserId = userId
                    });
                keepIds.Add(f.Id);
            }
            else
            {
                var newId = await conn.ExecuteScalarAsync<int>(@"
                    INSERT INTO eai_filter
                           (acc_id, vouch_name, filter_field, filter_comp, filter_value,
                            filter_link, filter_where_script, filter_display, created_by, updated_by)
                    VALUES (@AccId, @VouchName, @FilterField, @FilterComp, @FilterValue,
                            @FilterLink, @FilterWhereScript, @FilterDisplay, @UserId, @UserId)
                    RETURNING id",
                    new
                    {
                        request.AccId, request.VouchName, f.FilterField, f.FilterComp, f.FilterValue,
                        f.FilterLink, f.FilterWhereScript, f.FilterDisplay, UserId = userId
                    });
                keepIds.Add(newId);
            }
        }

        // 整表替换：库中未提交的行软删除（仅逐条条件行；脚本行由 SaveWhereScriptAsync 单独管理）
        if (keepIds.Count == 0)
        {
            await conn.ExecuteAsync(@"
                UPDATE eai_filter SET is_deleted = TRUE, updated_at = NOW(), updated_by = @UserId
                 WHERE acc_id = @AccId AND vouch_name = @VouchName
                   AND is_deleted = FALSE AND filter_where_script IS NULL",
                new { request.AccId, request.VouchName, UserId = userId });
        }
        else
        {
            await conn.ExecuteAsync(@"
                UPDATE eai_filter SET is_deleted = TRUE, updated_at = NOW(), updated_by = @UserId
                 WHERE acc_id = @AccId AND vouch_name = @VouchName
                   AND is_deleted = FALSE AND filter_where_script IS NULL
                   AND id <> ALL(@KeepIds)",
                new { request.AccId, request.VouchName, UserId = userId, KeepIds = keepIds });
        }

        scope.Complete();
    }

    /// <summary>保存 SQL 脚本条件（换行折叠为空格；空脚本=软删脚本行；与逐条条件互不干扰，对齐旧 btnSaveWhereScript）</summary>
    public async Task SaveWhereScriptAsync(string accId, string vouchName, string? script, long userId)
    {
        // 对齐旧逻辑：换行折叠为空格
        var normalized = string.IsNullOrEmpty(script) ? null : script.Replace("\r\n", " ").Replace("\n", " ").Replace("\r", " ").Trim();

        using var conn = _db.CreateConnection();
        if (string.IsNullOrEmpty(normalized))
        {
            // 空脚本 = 清除脚本行
            await conn.ExecuteAsync(@"
                UPDATE eai_filter SET is_deleted = TRUE, updated_at = NOW(), updated_by = @UserId
                 WHERE acc_id = @AccId AND vouch_name = @VouchName
                   AND is_deleted = FALSE AND filter_where_script IS NOT NULL",
                new { AccId = accId, VouchName = vouchName, UserId = userId });
            return;
        }

        var existing = await GetWhereScriptAsync(accId, vouchName);
        if (existing != null)
        {
            await conn.ExecuteAsync(@"
                UPDATE eai_filter
                   SET filter_where_script = @Script, updated_at = NOW(), updated_by = @UserId
                 WHERE id = @Id",
                new { Script = normalized, existing.Id, UserId = userId });
        }
        else
        {
            await conn.ExecuteAsync(@"
                INSERT INTO eai_filter (acc_id, vouch_name, filter_where_script, created_by, updated_by)
                VALUES (@AccId, @VouchName, @Script, @UserId, @UserId)",
                new { AccId = accId, VouchName = vouchName, Script = normalized, UserId = userId });
        }
    }

    // ==================== 值替换规则（eai_replace） ====================

    public async Task<List<EaiReplaceDto>> GetReplacesAsync(string accId, string vouchName)
    {
        using var conn = _db.CreateConnection();
        const string sql = @"
            SELECT id, acc_id, vouch_name, repl_node, repl_src, repl_des,
                   repl_is_regex, repl_from_node, repl_index
              FROM eai_replace
             WHERE acc_id = @AccId AND vouch_name = @VouchName AND is_deleted = FALSE
             ORDER BY repl_index NULLS LAST, id";
        return (await conn.QueryAsync<EaiReplaceDto>(sql, new { AccId = accId, VouchName = vouchName })).ToList();
    }

    public async Task SaveReplacesAsync(EaiReplaceSaveRequest request, long userId)
    {
        using var conn = _db.CreateConnection();
        using var scope = new TransactionScope(TransactionScopeAsyncFlowOption.Enabled);

        var keepIds = new List<int>();

        foreach (var r in request.Replaces)
        {
            if (r.Id > 0)
            {
                await conn.ExecuteAsync(@"
                    UPDATE eai_replace
                       SET repl_node = @ReplNode, repl_src = @ReplSrc, repl_des = @ReplDes,
                           repl_is_regex = @ReplIsRegex, repl_from_node = @ReplFromNode, repl_index = @ReplIndex,
                           updated_at = NOW(), updated_by = @UserId
                     WHERE id = @Id AND acc_id = @AccId AND vouch_name = @VouchName",
                    new
                    {
                        r.ReplNode, r.ReplSrc, r.ReplDes, r.ReplIsRegex, r.ReplFromNode, r.ReplIndex,
                        r.Id, request.AccId, request.VouchName, UserId = userId
                    });
                keepIds.Add(r.Id);
            }
            else
            {
                var newId = await conn.ExecuteScalarAsync<int>(@"
                    INSERT INTO eai_replace
                           (acc_id, vouch_name, repl_node, repl_src, repl_des,
                            repl_is_regex, repl_from_node, repl_index, created_by, updated_by)
                    VALUES (@AccId, @VouchName, @ReplNode, @ReplSrc, @ReplDes,
                            @ReplIsRegex, @ReplFromNode, @ReplIndex, @UserId, @UserId)
                    RETURNING id",
                    new
                    {
                        request.AccId, request.VouchName, r.ReplNode, r.ReplSrc, r.ReplDes,
                        r.ReplIsRegex, r.ReplFromNode, r.ReplIndex, UserId = userId
                    });
                keepIds.Add(newId);
            }
        }

        if (keepIds.Count == 0)
        {
            await conn.ExecuteAsync(@"
                UPDATE eai_replace SET is_deleted = TRUE, updated_at = NOW(), updated_by = @UserId
                 WHERE acc_id = @AccId AND vouch_name = @VouchName AND is_deleted = FALSE",
                new { request.AccId, request.VouchName, UserId = userId });
        }
        else
        {
            await conn.ExecuteAsync(@"
                UPDATE eai_replace SET is_deleted = TRUE, updated_at = NOW(), updated_by = @UserId
                 WHERE acc_id = @AccId AND vouch_name = @VouchName AND is_deleted = FALSE
                   AND id <> ALL(@KeepIds)",
                new { request.AccId, request.VouchName, UserId = userId, KeepIds = keepIds });
        }

        scope.Complete();
    }

    // ==================== 交换日志（eai_log） ====================

    public async Task<long> CreateLogAsync(string proc, string vouchName, string importXml, long userId)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<long>(@"
            INSERT INTO eai_log (log_proc, log_vouch, log_import, created_by)
            VALUES (@Proc, @VouchName, @ImportXml, @UserId)
            RETURNING id",
            new { Proc = proc, VouchName = vouchName, ImportXml = importXml, UserId = userId });
    }

    public async Task UpdateLogResultAsync(long logId, string? resultXml)
    {
        using var conn = _db.CreateConnection();
        await conn.ExecuteAsync(
            "UPDATE eai_log SET log_result = @ResultXml WHERE id = @LogId",
            new { ResultXml = resultXml, LogId = logId });
    }

    public async Task<(List<EaiLogDto> Rows, int Total)> GetLogsAsync(EaiLogQuery query)
    {
        using var conn = _db.CreateConnection();

        // 条件列表组合（值全部参数化，避免拼字符串）
        var conditions = new List<string> { "log_date >= @DateFrom", "log_date < @DateTo" };
        var param = new DynamicParameters();
        param.Add("DateFrom", query.DateFrom ?? new DateTime(DateTime.Now.Year, DateTime.Now.Month, 1));
        param.Add("DateTo", (query.DateTo ?? DateTime.Now).Date.AddDays(1)); // 含当日（对齐旧 AddDays(1).Date）

        if (!string.IsNullOrWhiteSpace(query.VouchName))
        {
            conditions.Add("log_vouch = @VouchName");
            param.Add("VouchName", query.VouchName);
        }
        if (!string.IsNullOrWhiteSpace(query.Proc))
        {
            conditions.Add("log_proc = @Proc");
            param.Add("Proc", query.Proc);
        }
        if (!string.IsNullOrWhiteSpace(query.Keyword))
        {
            // LIKE 通配符转义（防止输入 %/_ 扩大匹配范围），配合 ESCAPE 子句
            var escaped = query.Keyword.Trim().Replace("\\", "\\\\").Replace("%", "\\%").Replace("_", "\\_");
            conditions.Add(@"(log_import LIKE @Keyword OR log_result LIKE @Keyword) ESCAPE '\'");
            param.Add("Keyword", $"%{escaped}%");
        }
        var whereSql = string.Join(" AND ", conditions);

        var total = await conn.ExecuteScalarAsync<int>($"SELECT COUNT(1) FROM eai_log WHERE {whereSql}", param);

        var page = query.Page < 1 ? 1 : query.Page;
        var pageSize = query.PageSize is < 1 or > 200 ? 50 : query.PageSize;
        param.Add("Limit", pageSize);
        param.Add("Offset", (page - 1) * pageSize);

        var rows = (await conn.QueryAsync<EaiLogDto>($@"
            SELECT id, log_date, log_proc, log_vouch, log_import, log_result
              FROM eai_log WHERE {whereSql}
             ORDER BY log_date DESC, id DESC
             LIMIT @Limit OFFSET @Offset", param)).ToList();

        return (rows, total);
    }

    public async Task<EaiLogDto?> GetLogAsync(long id)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<EaiLogDto>(@"
            SELECT id, log_date, log_proc, log_vouch, log_import, log_result
              FROM eai_log WHERE id = @Id", new { Id = id });
    }
}
