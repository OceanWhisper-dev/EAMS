using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// U8 EAI 数据交换仓储契约（PostgreSQL：eai_filter / eai_replace / eai_log 三表）
/// 迁移自 WinForms 工具 EAIExchange_0.3 的 exchange.DAL（Dos.ORM → Dapper）
/// </summary>
public interface IEaiExchangeRepository
{
    // ==================== 查询条件（eai_filter） ====================

    /// <summary>逐条条件列表（filter_where_script IS NULL；对齐旧 dalFilter.getLists）</summary>
    Task<List<EaiFilterDto>> GetFiltersAsync(string accId, string vouchName);

    /// <summary>SQL 脚本条件（单条；无则返回 null；对齐旧 dalFilter.getWhereScript）</summary>
    Task<EaiFilterDto?> GetWhereScriptAsync(string accId, string vouchName);

    /// <summary>整表保存：更新带 Id 行、新增 Id=0 行、删除未提交行（对齐旧网格保存语义；仅含逐条条件行）</summary>
    Task SaveFiltersAsync(EaiFilterSaveRequest request, long userId);

    /// <summary>保存 SQL 脚本条件（换行折叠为空格；空脚本=软删脚本行；与逐条条件互不干扰）</summary>
    Task SaveWhereScriptAsync(string accId, string vouchName, string? script, long userId);

    // ==================== 值替换规则（eai_replace） ====================

    /// <summary>替换规则列表（按 repl_index 排序；对齐旧 dalReplace.getLists）</summary>
    Task<List<EaiReplaceDto>> GetReplacesAsync(string accId, string vouchName);

    /// <summary>整表保存（语义同 SaveFiltersAsync）</summary>
    Task SaveReplacesAsync(EaiReplaceSaveRequest request, long userId);

    // ==================== 交换日志（eai_log） ====================

    /// <summary>新建日志（请求 XML 全文），返回日志 id（先建后补结果，保证失败也留痕）</summary>
    Task<long> CreateLogAsync(string proc, string vouchName, string importXml, long userId);

    /// <summary>回填响应全文（成功或失败信息均写入）</summary>
    Task UpdateLogResultAsync(long logId, string? resultXml);

    /// <summary>日志分页查询（日期范围/单据/proc/关键字模糊，对齐旧 dalLog.getLogs）</summary>
    Task<(List<EaiLogDto> Rows, int Total)> GetLogsAsync(EaiLogQuery query);

    /// <summary>日志详情（请求/响应全文，用于回放重导）</summary>
    Task<EaiLogDto?> GetLogAsync(long id);
}
