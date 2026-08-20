using Dapper;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 发货单删除保护触发器仓储实现（Dapper + SQL Server）
/// 复用 ErpConnectionFactory 读取 erp_settings_datasource 中的 ERP 连接串，
/// 按账套 + 年份定位 UFDATA_{账套}_{year} 数据库。
/// </summary>
public class ErpDelDispatchRepository : IDelDispatchGuardRepository
{
    private const string TriggerSchema = "dbo";
    private const string TriggerName = "dflTri_Dispatchlist_ToHistory_Delete";

    private readonly ErpConnectionFactory _erpConn;
    private readonly ILogger<ErpDelDispatchRepository> _logger;

    public ErpDelDispatchRepository(ErpConnectionFactory erpConn, ILogger<ErpDelDispatchRepository> logger)
    {
        _erpConn = erpConn;
        _logger = logger;
    }

    public string GetDatabaseName(int year) => _erpConn.GetDatabaseName(year);

    /// <summary>
    /// 获取触发器的完整定义。
    /// 注意：SQL Server 2005 的 sys.triggers 没有 schema_id 列（2008 才加入），
    /// 因此改用 sys.objects 关联取架构，保证 2005 兼容（与 PowerShell 脚本一致）。
    /// 未找到时返回 null。
    /// </summary>
    public async Task<string?> GetTriggerDefinitionAsync(int year)
    {
        using var conn = _erpConn.CreateConnection(year);
        var sql = @"
SELECT m.definition
FROM sys.sql_modules m
JOIN sys.triggers t ON m.object_id = t.object_id
JOIN sys.objects o ON t.object_id = o.object_id
JOIN sys.schemas s ON o.schema_id = s.schema_id
WHERE s.name = @Schema
  AND t.name = @TriggerName";
        return await conn.QueryFirstOrDefaultAsync<string>(sql, new { Schema = TriggerSchema, TriggerName });
    }

    /// <summary>执行 DDL（CREATE/ALTER TRIGGER）</summary>
    public async Task<bool> ExecuteAsync(string sql, int year)
    {
        using var conn = _erpConn.CreateConnection(year);
        try
        {
            await conn.ExecuteAsync(sql);
            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DelDispatch.Execute] 执行触发器 DDL 失败, 数据库={Database}", GetDatabaseName(year));
            return false;
        }
    }

    /// <summary>
    /// 检查指定数据库是否存在于同一实例（跨库 INSERT 前置检查，不做自动建库）
    /// </summary>
    public async Task<bool> DatabaseExistsAsync(string databaseName)
    {
        using var conn = _erpConn.CreateConnection();
        var exists = await conn.QueryFirstOrDefaultAsync<int>(
            "SELECT COUNT(1) FROM sys.databases WHERE name = @Name",
            new { Name = databaseName });
        return exists > 0;
    }
}
