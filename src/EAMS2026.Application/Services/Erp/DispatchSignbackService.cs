using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// 发货签回服务实现（方案 A Web 化迁移自 WinFormsErpDispatchSignback）
/// 并发防重：签回/发货结束由仓储条件更新保证，返回 false 即已被他人处理
/// 审计：写操作成功后主动落一条 OperationLog（描述含 发货单号/送货人/数量/原因），精确到单据号
/// </summary>
public class DispatchSignbackService : IDispatchSignbackService
{
    private const string LogModule = "Erp";
    private const string LogEntityType = "DispatchSignback";

    private readonly IDispatchSignbackRepository _repo;
    private readonly IOperationLogRepository _logRepo;
    private readonly ILogger<DispatchSignbackService> _logger;

    public DispatchSignbackService(IDispatchSignbackRepository repo, IOperationLogRepository logRepo, ILogger<DispatchSignbackService> logger)
    {
        _repo = repo;
        _logRepo = logRepo;
        _logger = logger;
    }

    public Task<List<DispatchSignbackMainDto>> QueryMainAsync(DispatchSignbackMainQuery query)
        => _repo.QueryMainAsync(query);

    public Task<List<DispatchSignbackDetailDto>> QueryDetailsAsync(int dlid)
        => _repo.QueryDetailsAsync(dlid);

    public Task<List<DispatchTrackingDto>> QueryTrackingAsync(string dlcode)
        => _repo.QueryTrackingAsync(dlcode);

    public async Task<int> AssignAsync(DispatchAssignRequest request, long operatorId, string operatorName)
    {
        if (request.Dlids == null || request.Dlids.Count == 0)
            throw new ArgumentException("请至少选择一条发货单进行派工");
        // 取消派工允许 sender/senddate 为空；派工必须两者都有
        if (!string.IsNullOrWhiteSpace(request.Sender) && string.IsNullOrWhiteSpace(request.Senddate))
            throw new ArgumentException("派工必须同时填写送货人与送货时间");

        // 兼容前端 value-format="YYYY-MM-DD HH:mm:ss" 与 ISO 8601 两种格式
        DateTime? senddate = null;
        if (!string.IsNullOrWhiteSpace(request.Senddate))
        {
            if (!DateTime.TryParse(request.Senddate, out var parsed))
                throw new ArgumentException($"送货时间格式无效：{request.Senddate}");
            senddate = parsed;
        }

        var total = 0;
        foreach (var dlid in request.Dlids)
            total += await _repo.AssignSenderAsync(dlid, request.Sender, senddate);
        _logger.LogInformation("[DispatchSignback] 派工完成：{Count} 单，送货人={Sender}", request.Dlids.Count, request.Sender);

        // 审计：描述精确到发货单号 + 送货人 + 送货时间
        var codeMap = await _repo.QueryCdlcodeMapAsync(request.Dlids);
        var codes = request.Dlids.Where(d => codeMap.ContainsKey(d)).Select(d => codeMap[d]).ToList();
        var desc = string.IsNullOrWhiteSpace(request.Sender)
            ? $"取消派工：发货单 {string.Join("、", codes)}"
            : $"派工：发货单 {string.Join("、", codes)}，送货人={request.Sender}，送货时间={senddate:yyyy-MM-dd HH:mm}";
        await WriteLogAsync(operatorId, operatorName, "Assign", desc, request.Dlids.FirstOrDefault());
        return total;
    }

    public async Task SignbackAsync(DispatchSignbackRequest request, long operatorId, string operatorName)
    {
        if (request.Dlid <= 0 || request.Idlsid <= 0)
            throw new ArgumentException("发货单/明细参数无效");
        var ok = await _repo.SaveSignbackAsync(request.Dlid, request.Idlsid, request.Fsumsignquantity, request.Fsumsignnum);
        if (!ok)
            throw new InvalidOperationException("该发货单已被签回/结束，无法重复登记，请刷新后查看最新状态");
        _logger.LogInformation("[DispatchSignback] 签回登记完成：dlid={Dlid}, idlsid={Idlsid}, 数量={Qty}, 件数={Num}",
            request.Dlid, request.Idlsid, request.Fsumsignquantity, request.Fsumsignnum);

        // 审计：描述精确到发货单号 + 明细 + 签回数量/件数
        var code = await GetCdlcodeAsync(request.Dlid);
        var desc = $"签回：发货单 {code}，明细(idlsid={request.Idlsid})，签回数量={request.Fsumsignquantity}，签回件数={request.Fsumsignnum}";
        await WriteLogAsync(operatorId, operatorName, "Signback", desc, request.Dlid);
    }

    public async Task SignbackAllAsync(int dlid, long operatorId, string operatorName)
    {
        if (dlid <= 0)
            throw new ArgumentException("发货单参数无效");
        var ok = await _repo.BatchSignbackAsync(dlid);
        if (!ok)
            throw new InvalidOperationException("该发货单已被签回/结束，无法整单签回，请刷新后查看最新状态");
        _logger.LogInformation("[DispatchSignback] 整单签回完成：dlid={Dlid}", dlid);

        // 审计：描述精确到发货单号
        var code = await GetCdlcodeAsync(dlid);
        await WriteLogAsync(operatorId, operatorName, "SignbackAll", $"整单签回：发货单 {code}", dlid);
    }

    public async Task<(int Succeeded, int Skipped)> SignbackAllBatchAsync(DispatchSignbackBatchRequest request, long operatorId, string operatorName)
    {
        if (request.Dlids == null || request.Dlids.Count == 0)
            throw new ArgumentException("请至少勾选一张发货单进行批量整单签回");
        var dlids = request.Dlids.Distinct().Where(d => d > 0).ToList();

        // 逐单执行整单签回：已签回/已结束的单据自动跳过（BatchSignbackAsync 条件更新返回 false）
        var succeeded = 0;
        var skipped = 0;
        foreach (var dlid in dlids)
        {
            var ok = await _repo.BatchSignbackAsync(dlid);
            if (ok) succeeded++;
            else skipped++;
        }
        _logger.LogInformation("[DispatchSignback] 批量整单签回完成：{Total} 单，成功 {Succeeded}，跳过 {Skipped}", dlids.Count, succeeded, skipped);

        // 审计：描述含单数与发货单号清单
        var codeMap = await _repo.QueryCdlcodeMapAsync(dlids);
        var codes = dlids.Where(d => codeMap.ContainsKey(d)).Select(d => codeMap[d]).ToList();
        var desc = $"批量整单签回：共 {dlids.Count} 张，成功 {succeeded} 张，跳过 {skipped} 张（{string.Join("、", codes)}）";
        await WriteLogAsync(operatorId, operatorName, "SignbackAllBatch", desc, dlids.FirstOrDefault());
        return (succeeded, skipped);
    }

    public async Task CancelSignbackAsync(int dlid, long operatorId, string operatorName)
    {
        if (dlid <= 0)
            throw new ArgumentException("发货单参数无效");
        var (ok, blockedByOver) = await _repo.CancelSignbackAsync(dlid);
        if (blockedByOver)
            throw new InvalidOperationException("该单据已通过『发货结束』处理，请先在发货结束页执行『取消结束』");
        if (!ok)
            throw new InvalidOperationException("该发货单未签回，无需取消");
        _logger.LogInformation("[DispatchSignback] 取消签回完成：dlid={Dlid}", dlid);

        // 审计：描述精确到发货单号
        var code = await GetCdlcodeAsync(dlid);
        await WriteLogAsync(operatorId, operatorName, "CancelSignback", $"取消签回：发货单 {code}", dlid);
    }

    public async Task OverAsync(DispatchOverRequest request, long operatorId, string operatorName)
    {
        if (string.IsNullOrWhiteSpace(request.Dlcode) || string.IsNullOrWhiteSpace(request.TopCode))
            throw new ArgumentException("发货单号/原单号不能为空");
        var ok = await _repo.DoOverAsync(request.Dlcode, request.TopCode, request.IsOver, request.Reason, operatorName);
        if (!ok)
            throw new InvalidOperationException(request.IsOver
                ? "该发货单已被其他操作员结束，请刷新后查看最新状态"
                : "该发货单状态已变化，无法取消结束，请刷新后重试");
        _logger.LogInformation("[DispatchSignback] 发货结束：{Action} dlcode={Dlcode} top={TopCode}，原因={Reason}",
            request.IsOver ? "结束" : "取消结束", request.Dlcode, request.TopCode, request.Reason);

        // 审计：描述精确到发货单号 + 原单号 + 原因
        var desc = request.IsOver
            ? $"发货结束：发货单 {request.Dlcode}（原单 {request.TopCode}），原因={request.Reason}"
            : $"取消发货结束：发货单 {request.Dlcode}（原单 {request.TopCode}），原因={request.Reason}";
        await WriteLogAsync(operatorId, operatorName, "Over", desc, 0);
    }

    /// <summary>查询发货单号（日志描述用；未查到返回空）</summary>
    private async Task<string> GetCdlcodeAsync(int dlid)
    {
        var map = await _repo.QueryCdlcodeMapAsync(new[] { dlid });
        return map.TryGetValue(dlid, out var code) ? code : dlid.ToString();
    }

    /// <summary>写入操作日志（业务明细，精确到单据号）</summary>
    private Task WriteLogAsync(long operatorId, string operatorName, string operationType, string description, long entityId)
    {
        return _logRepo.AddAsync(new OperationLog
        {
            UserId = operatorId,
            Username = operatorName,
            Module = LogModule,
            OperationType = operationType,
            EntityType = LogEntityType,
            EntityId = entityId,
            Description = description
        });
    }

    public Task<List<DispatchOperatorDto>> QueryOperatorsAsync()
        => _repo.QueryOperatorsAsync();

    // ==================== 送货人字典维护 ====================

    public Task<List<DispatchOperatorDto>> QueryAllOperatorsAsync()
        => _repo.QueryAllOperatorsAsync();

    public async Task<int> CreateOperatorAsync(DispatchOperatorDto op)
    {
        ValidateOperator(op);
        var id = await _repo.CreateOperatorAsync(op);
        _logger.LogInformation("[DispatchSignback] 新增送货人：{Name}({Code}) id={Id}", op.OperatorName, op.OperatorCode, id);
        return id;
    }

    public async Task UpdateOperatorAsync(DispatchOperatorDto op)
    {
        if (op.Id <= 0) throw new ArgumentException("送货人参数无效");
        ValidateOperator(op);
        var affected = await _repo.UpdateOperatorAsync(op);
        if (affected == 0) throw new InvalidOperationException("送货人不存在或已被删除");
        _logger.LogInformation("[DispatchSignback] 更新送货人：id={Id}", op.Id);
    }

    public async Task DeleteOperatorAsync(int id)
    {
        if (id <= 0) throw new ArgumentException("送货人参数无效");
        var affected = await _repo.DeleteOperatorAsync(id);
        if (affected == 0) throw new InvalidOperationException("送货人不存在或已被删除");
        _logger.LogInformation("[DispatchSignback] 删除送货人：id={Id}", id);
    }

    private static void ValidateOperator(DispatchOperatorDto op)
    {
        if (string.IsNullOrWhiteSpace(op.OperatorCode)) throw new ArgumentException("操作员编码不能为空");
        if (string.IsNullOrWhiteSpace(op.OperatorName)) throw new ArgumentException("操作员姓名不能为空");
        op.OperatorCode = op.OperatorCode.Trim();
        op.OperatorName = op.OperatorName.Trim();
    }
}
