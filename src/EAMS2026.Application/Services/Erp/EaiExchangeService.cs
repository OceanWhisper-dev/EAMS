using System.Xml;
using System.Xml.Linq;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// U8 EAI 数据交换服务实现（Web 化迁移自 WinForms 工具 EAIExchange_0.3 的 Form1 编排逻辑）
/// · 每次交换（成功或失败）均写 eai_log 全文留痕（先建日志后执行，失败回填错误信息）
/// · 查询测试后应用值替换规则（对齐旧 replaceNodeValue 在测试环节生效的语义）
/// </summary>
public class EaiExchangeService : IEaiExchangeService
{
    private readonly IEaiClient _client;
    private readonly IEaiExchangeRepository _repository;

    public EaiExchangeService(IEaiClient client, IEaiExchangeRepository repository)
    {
        _client = client;
        _repository = repository;
    }

    // ==================== 元数据 ====================

    public Task<List<EaiVouchInfo>> GetVouchsAsync(string accId)
        => _client.GetVouchsAsync(RequireAccId(accId));

    public Task<List<EaiVouchNodeInfo>> GetVouchNodesAsync(string accId, string vouchName)
        => _client.GetVouchNodesAsync(RequireAccId(accId), RequireVouchName(vouchName));

    public Task<List<string>> GetSenderAccountsAsync()
        => _client.GetSenderAccountsAsync();

    // ==================== 配置 ====================

    public Task<List<EaiFilterDto>> GetFiltersAsync(string accId, string vouchName)
        => _repository.GetFiltersAsync(RequireAccId(accId), RequireVouchName(vouchName));

    public Task SaveFiltersAsync(EaiFilterSaveRequest request, long userId)
    {
        if (request == null) throw new ArgumentException("请求不能为空");
        RequireAccId(request.AccId);
        RequireVouchName(request.VouchName);
        return _repository.SaveFiltersAsync(request, userId);
    }

    public Task<EaiFilterDto?> GetWhereScriptAsync(string accId, string vouchName)
        => _repository.GetWhereScriptAsync(RequireAccId(accId), RequireVouchName(vouchName));

    public Task SaveWhereScriptAsync(EaiWhereScriptSaveRequest request, long userId)
    {
        if (request == null) throw new ArgumentException("请求不能为空");
        RequireAccId(request.AccId);
        RequireVouchName(request.VouchName);
        return _repository.SaveWhereScriptAsync(request.AccId, request.VouchName, request.Script, userId);
    }

    public Task<List<EaiReplaceDto>> GetReplacesAsync(string accId, string vouchName)
        => _repository.GetReplacesAsync(RequireAccId(accId), RequireVouchName(vouchName));

    public Task SaveReplacesAsync(EaiReplaceSaveRequest request, long userId)
    {
        if (request == null) throw new ArgumentException("请求不能为空");
        RequireAccId(request.AccId);
        RequireVouchName(request.VouchName);
        if (request.Replaces.Any(r => string.IsNullOrWhiteSpace(r.ReplNode)))
            throw new ArgumentException("存在未选择替换节点的规则行，请补全后保存");
        if (request.Replaces.Any(r => string.IsNullOrWhiteSpace(r.ReplFromNode)
            && (string.IsNullOrWhiteSpace(r.ReplSrc) || string.IsNullOrWhiteSpace(r.ReplDes))))
            throw new ArgumentException("源值与目标值为必填项（使用来源节点时可不填）；整值替换请将源值填为 *");
        return _repository.SaveReplacesAsync(request, userId);
    }

    // ==================== 交换执行 ====================

    public async Task<EaiQueryTestResultDto> QueryTestAsync(EaiQueryTestRequest request, long userId)
    {
        if (request == null) throw new ArgumentException("请求不能为空");
        var accId = RequireAccId(request.AccId);
        var vouchName = RequireVouchName(request.VouchName);
        var vouch = await GetVouchInfoAsync(accId, vouchName);

        // 加载条件（对齐旧 btnQueryTest：按查询模块取 逐条条件 或 SQL 脚本）
        List<EaiFilterDto> filters;
        if (string.Equals(request.Mode, "script", StringComparison.OrdinalIgnoreCase))
        {
            var script = await _repository.GetWhereScriptAsync(accId, vouchName)
                ?? throw new InvalidOperationException("此单未设置 SQL 脚本条件，请先在「查询条件-脚本」页保存");
            filters = new List<EaiFilterDto> { script };
        }
        else
        {
            filters = await _repository.GetFiltersAsync(accId, vouchName);
            if (filters.Count < 1)
                throw new InvalidOperationException("此单未设置查询条件，请先在「查询条件」页保存");
        }

        var requestXml = _client.BuildQueryRequestXml(accId, vouch, filters);
        var logId = await _repository.CreateLogAsync(EaiXmlProc.Query.ToString(), vouchName, requestXml, userId);

        string rawResult;
        try
        {
            rawResult = await _client.PostEaiAsync(accId, EaiXmlProc.Query, vouchName, requestXml);
        }
        catch (Exception ex)
        {
            await _repository.UpdateLogResultAsync(logId, $"【交换失败】{ex.Message}");
            throw;
        }

        // 全文留痕（含失败响应）
        await _repository.UpdateLogResultAsync(logId, rawResult);

        // 应用值替换（对齐旧流程：查询结果落地后即做替换）；结果非 XML（如错误文本）时原样返回
        string resultXml;
        try
        {
            var replaces = await _repository.GetReplacesAsync(accId, vouchName);
            resultXml = _client.ApplyReplacements(rawResult, replaces);
        }
        catch (global::System.Xml.XmlException)
        {
            resultXml = rawResult;
        }

        return new EaiQueryTestResultDto { RequestXml = requestXml, ResultXml = resultXml, LogId = logId };
    }

    public async Task<EaiImportTestResultDto> ImportTestAsync(EaiImportTestRequest request, long userId)
    {
        if (request == null) throw new ArgumentException("请求不能为空");
        if (string.IsNullOrWhiteSpace(request.Xml)) throw new ArgumentException("待导入 XML 不能为空，请先执行查询测试或将日志结果带入");

        var accId = RequireAccId(request.AccId);
        var vouchName = RequireVouchName(request.VouchName);
        var vouch = await GetVouchInfoAsync(accId, vouchName);

        if (!Enum.TryParse<EaiXmlProc>(request.Proc, true, out var proc))
            throw new ArgumentException($"无效的操作类型：{request.Proc}（可选 Query/Add/Delete/Edit）");
        if (string.IsNullOrWhiteSpace(request.SenderAccId))
            throw new ArgumentException("目标导入账套不能为空");

        var importXml = _client.BuildImportRequestXml(vouchName, proc, request.Xml, request.SenderAccId);
        var logId = await _repository.CreateLogAsync(proc.ToString(), vouchName, importXml, userId);

        string result;
        try
        {
            result = await _client.PostEaiAsync(accId, proc, vouchName, importXml);
        }
        catch (Exception ex)
        {
            await _repository.UpdateLogResultAsync(logId, $"【交换失败】{ex.Message}");
            throw;
        }
        await _repository.UpdateLogResultAsync(logId, result);

        var (success, total, okCount, message) = ParseEaiItemResult(result);

        return new EaiImportTestResultDto
        {
            Success = success,
            Total = total,
            SucceedCount = okCount,
            FailCount = total - okCount,
            Message = message,
            ResultXml = result,
            LogId = logId
        };
    }

    /// <summary>
    /// 解析 EAI 写类响应：统计各 &lt;item&gt; 的 succeed（U8 EAI 约定 succeed="0" = 成功）。
    /// 无 item 节点（查询类/异常响应）或非法 XML → total=0，提示看原文。
    /// </summary>
    private static (bool success, int total, int ok, string? message) ParseEaiItemResult(string? xml)
    {
        if (string.IsNullOrWhiteSpace(xml))
            return (false, 0, 0, "EAI 响应为空");
        try
        {
            var items = XDocument.Parse(xml).Descendants("item").ToList();
            if (items.Count == 0)
                return (false, 0, 0, "响应无 item 节点，详见原始响应");
            var fails = items.Where(i => i.Attribute("succeed")?.Value != "0").ToList();
            if (fails.Count == 0)
            {
                var dsc = items.First().Attribute("dsc")?.Value;
                return (true, items.Count, items.Count,
                    string.IsNullOrWhiteSpace(dsc) ? "数据上传成功" : dsc);
            }
            var failDsc = fails.FirstOrDefault(i => !string.IsNullOrWhiteSpace(i.Attribute("dsc")?.Value))?.Attribute("dsc")?.Value;
            return (false, items.Count, items.Count - fails.Count,
                $"{fails.Count}/{items.Count} 条失败" + (string.IsNullOrWhiteSpace(failDsc) ? "" : $"，原因: {failDsc}"));
        }
        catch (XmlException)
        {
            return (false, 0, 0, "响应不是合法 XML，详见原始响应");
        }
    }

    // ==================== 日志 ====================

    public Task<(List<EaiLogDto> Rows, int Total)> GetLogsAsync(EaiLogQuery query)
        => _repository.GetLogsAsync(query ?? new EaiLogQuery());

    public Task<EaiLogDto?> GetLogAsync(long id)
        => _repository.GetLogAsync(id);

    // ==================== 私有 ====================

    private async Task<EaiVouchInfo> GetVouchInfoAsync(string accId, string vouchName)
    {
        var vouchs = await _client.GetVouchsAsync(accId);
        return vouchs.FirstOrDefault(v => string.Equals(v.VouchName, vouchName, StringComparison.OrdinalIgnoreCase))
            ?? throw new InvalidOperationException($"单据 {vouchName} 不在账套 {accId} 的 EAI 目录中，请刷新单据列表检查");
    }

    private static string RequireAccId(string? accId)
        => string.IsNullOrWhiteSpace(accId) ? throw new ArgumentException("账套号不能为空") : accId.Trim();

    private static string RequireVouchName(string? vouchName)
        => string.IsNullOrWhiteSpace(vouchName) ? throw new ArgumentException("单据名不能为空") : vouchName.Trim();
}
