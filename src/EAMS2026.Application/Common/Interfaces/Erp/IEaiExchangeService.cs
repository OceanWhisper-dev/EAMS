using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// U8 EAI 数据交换服务契约（Web 化迁移自 WinForms 工具 EAIExchange_0.3）
/// 编排：EaiClient（XML 构造/UFMeta 元数据/EAI 分发）+ EAI 仓储（PG 配置与日志）
/// </summary>
public interface IEaiExchangeService
{
    // ==================== 元数据（UFMeta_{账套}） ====================

    Task<List<EaiVouchInfo>> GetVouchsAsync(string accId);
    Task<List<EaiVouchNodeInfo>> GetVouchNodesAsync(string accId, string vouchName);
    /// <summary>EAI 外部账套列表（从当前配置 ERP 年度库读取；账套下拉的初始加载）</summary>
    Task<List<string>> GetSenderAccountsAsync();

    // ==================== 查询条件 / 值替换配置（PG） ====================

    Task<List<EaiFilterDto>> GetFiltersAsync(string accId, string vouchName);
    Task SaveFiltersAsync(EaiFilterSaveRequest request, long userId);
    Task<EaiFilterDto?> GetWhereScriptAsync(string accId, string vouchName);
    Task SaveWhereScriptAsync(EaiWhereScriptSaveRequest request, long userId);
    Task<List<EaiReplaceDto>> GetReplacesAsync(string accId, string vouchName);
    Task SaveReplacesAsync(EaiReplaceSaveRequest request, long userId);

    // ==================== 交换执行（每次全文留痕 eai_log） ====================

    /// <summary>查询测试：按条件构造 XML → POST EAI → 应用值替换 → 返回请求/响应全文</summary>
    Task<EaiQueryTestResultDto> QueryTestAsync(EaiQueryTestRequest request, long userId);

    /// <summary>导入测试：查询结果 XML 转导入请求（交换 sender/receiver）→ POST EAI</summary>
    Task<EaiImportTestResultDto> ImportTestAsync(EaiImportTestRequest request, long userId);

    // ==================== 交换日志 ====================

    Task<(List<EaiLogDto> Rows, int Total)> GetLogsAsync(EaiLogQuery query);
    Task<EaiLogDto?> GetLogAsync(long id);
}
