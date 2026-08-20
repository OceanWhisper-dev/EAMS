namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// 发货单删除保护触发器仓储接口（U8 ERP SQL Server）
/// </summary>
public interface IDelDispatchGuardRepository
{
    /// <summary>获取指定年份库中触发器的完整定义，不存在时返回 null</summary>
    Task<string?> GetTriggerDefinitionAsync(int year);

    /// <summary>执行 DDL（ALTER/CREATE TRIGGER），返回是否成功</summary>
    Task<bool> ExecuteAsync(string sql, int year);

    /// <summary>检查指定数据库是否存在于同一实例（用于跨库 INSERT 前置检查）</summary>
    Task<bool> DatabaseExistsAsync(string databaseName);

    /// <summary>获取指定年份的数据库名（UFDATA_{账套}_{year}）</summary>
    string GetDatabaseName(int year);
}
