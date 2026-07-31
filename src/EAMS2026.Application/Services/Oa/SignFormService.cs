using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using System.Text.Json;

namespace EAMS2026.Application.Services.Oa;

public class SignFormService : ISignFormService
{
    private readonly ISignFormRepository _formRepo;
    private readonly ISignFormTemplateRepository _templateRepo;
    private readonly ISignFormFlowRepository _flowRepo;
    private readonly ISignFormErpLinkRepository _erpLinkRepo;

    public SignFormService(
        ISignFormRepository formRepo,
        ISignFormTemplateRepository templateRepo,
        ISignFormFlowRepository flowRepo,
        ISignFormErpLinkRepository erpLinkRepo)
    {
        _formRepo = formRepo;
        _templateRepo = templateRepo;
        _flowRepo = flowRepo;
        _erpLinkRepo = erpLinkRepo;
    }

    public async Task<PagedResult<SignFormListItemDto>> QueryListAsync(SignFormListQuery query)
    {
        var result = await _formRepo.QueryAsync(
            query.Status, query.TemplateCode, query.ProposerId,
            query.Keyword, query.DateFrom, query.DateTo,
            query.Attender, query.Receiver, query.CustomerInfo, query.ReasonType, query.FormNo, query.Region,
            query.Page, query.PageSize);

        var templateCache = new Dictionary<string, string>();
        var items = new List<SignFormListItemDto>();
        foreach (var form in result.Items)
        {
            if (!templateCache.ContainsKey(form.TemplateCode))
            {
                var tpl = await _templateRepo.GetByTemplateCodeAsync(form.TemplateCode);
                templateCache[form.TemplateCode] = tpl?.TemplateName ?? form.TemplateCode;
            }
            items.Add(new SignFormListItemDto
            {
                Id = form.Id, FormNo = form.FormNo,
                TemplateCode = form.TemplateCode,
                TemplateName = templateCache[form.TemplateCode],
                Title = form.Title, ProposerName = form.ProposerName,
                CompanyCode = form.CompanyCode, Status = form.Status,
                ApprovedBy = form.ApprovedBy, ApprovedAt = form.ApprovedAt,
                CreatedAt = form.CreatedAt, CreatedBy = form.CreatedBy,
                CustomerInfo = form.CustomerInfo,
                Receiver = form.Receiver,
                Attender = form.Attender,
                Region = ParseCustomerRegion(form.ContentData),
                ReasonType = ParseReasonType(form.ContentData),
                FormDate = form.FormDate?.ToString("yyyy-MM-dd") ?? ""
            });
        }
        return new PagedResult<SignFormListItemDto>(items, result.Total, result.Page, result.PageSize);
    }

    public async Task<SignFormDetailDto?> GetDetailAsync(long id)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return null;
        var template = await _templateRepo.GetByTemplateCodeAsync(form.TemplateCode);
        var flows = await _flowRepo.GetBySignFormIdAsync(id);
        var erpLinks = await _erpLinkRepo.GetBySignFormIdAsync(id);
        return MapToDetailDto(form, template?.TemplateName ?? form.TemplateCode, flows, erpLinks);
    }

    public async Task<(bool Success, string Message, SignFormDetailDto? Data)> CreateAsync(
        SignFormCreateRequest request, long userId, string userName)
    {
        var template = await _templateRepo.GetByTemplateCodeAsync(request.TemplateCode);
        if (template == null) return (false, "模板类型不存在", null);
        if (!template.IsEnabled) return (false, "模板类型已禁用", null);

        var formNo = await _formRepo.GenerateFormNoAsync();
        var attender = string.IsNullOrEmpty(request.Attender) ? "未知" : request.Attender;

        // 从 contentData 中提取客户地区信息和日期，传递给 PG 函数
        var region = "";
        var dateStr = "";
        if (!string.IsNullOrEmpty(request.ContentData))
        {
            try
            {
                using var doc = JsonDocument.Parse(request.ContentData);
                if (doc.RootElement.TryGetProperty("customerRegion", out var cr)
                    && cr.ValueKind == JsonValueKind.String)
                    region = cr.GetString() ?? "";
                if (doc.RootElement.TryGetProperty("date", out var dt)
                    && dt.ValueKind == JsonValueKind.String)
                    dateStr = dt.GetString() ?? "";
            }
            catch { }
        }
        var companyCode = await _formRepo.GenerateCompanyCodeAsync(attender, request.CustomerInfo ?? "", region, dateStr);

        var entity = new SignForm
        {
            FormNo = formNo, TemplateCode = request.TemplateCode, Title = request.Title,
            ContentData = request.ContentData, ProposerId = request.ProposerId > 0 ? request.ProposerId : userId,
            ProposerName = string.IsNullOrEmpty(request.ProposerName) ? userName : request.ProposerName,
            CompanyCode = companyCode, Receiver = request.Receiver, Attender = request.Attender,
            CcList = request.CcList, BrandContinuation = request.BrandContinuation,
            PriceContinuation = request.PriceContinuation, LimitOrderNo = request.LimitOrderNo,
            ShippingAddress = request.ShippingAddress, FreightPayer = request.FreightPayer,
            CustomerInfo = request.CustomerInfo ?? "",
            FormDate = DateOnly.TryParse(dateStr, out var parsedDate) ? parsedDate : null,
            Status = "Draft", CreatedBy = userId, CreatedAt = DateTime.UtcNow, UpdatedBy = userId, UpdatedAt = DateTime.UtcNow
        };
        var formId = await _formRepo.AddAsync(entity);
        var detail = await GetDetailAsync(formId);
        return (true, "签呈创建成功", detail);
    }

    public async Task<(bool Success, string Message)> UpdateAsync(long id, SignFormUpdateRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可编辑");
        form.Title = request.Title; form.ContentData = request.ContentData;
        form.CompanyCode = request.CompanyCode; form.Receiver = request.Receiver;
        form.Attender = request.Attender; form.CcList = request.CcList;
        form.BrandContinuation = request.BrandContinuation; form.PriceContinuation = request.PriceContinuation;
        form.LimitOrderNo = request.LimitOrderNo; form.ShippingAddress = request.ShippingAddress;
        form.FreightPayer = request.FreightPayer; form.CustomerInfo = request.CustomerInfo ?? "";
        // 从 contentData 更新业务日期
        DateOnly? formDate = null;
        if (!string.IsNullOrEmpty(request.ContentData))
        {
            try
            {
                using var doc = JsonDocument.Parse(request.ContentData);
                if (doc.RootElement.TryGetProperty("date", out var dt)
                    && dt.ValueKind == JsonValueKind.String)
                {
                    var ds = dt.GetString() ?? "";
                    if (DateOnly.TryParse(ds, out var pd)) formDate = pd;
                }
            }
            catch { }
        }
        form.FormDate = formDate;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        return (true, "签呈更新成功");
    }

    public async Task<(bool Success, string Message)> DeleteAsync(long id)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可删除");
        await _formRepo.SoftDeleteAsync(id);
        return (true, "签呈已删除");
    }

    // ===== 审批流程 =====

    public async Task<(bool Success, string Message)> SubmitAsync(long id, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可提交审批");
        form.Status = "Pending"; form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "proposer", Action = "submit", OperatedAt = DateTime.UtcNow });
        return (true, "签呈已提交审批");
    }

    public async Task<(bool Success, string Message)> ApproveAsync(long id, SignFormApproveRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Pending") return (false, "仅待审批状态的签呈可审批");
        form.Status = "Approved"; form.ApprovedBy = request.Signatory ?? userName; form.ApprovedAt = DateTime.UtcNow;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "approver", Action = "approve", Comment = request.Comment, OperatedAt = DateTime.UtcNow });
        return (true, "签呈已审批通过");
    }

    public async Task<(bool Success, string Message)> RejectAsync(long id, SignFormApproveRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Pending") return (false, "仅待审批状态的签呈可驳回");
        form.Status = "Rejected"; form.ApprovedBy = request.Signatory ?? userName; form.ApprovedAt = DateTime.UtcNow;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "approver", Action = "reject", Comment = request.Comment, OperatedAt = DateTime.UtcNow });
        return (true, "签呈已驳回");
    }

    public async Task<(bool Success, string Message)> WithdrawAsync(long id, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Pending") return (false, "仅待审批状态的签呈可撤回");
        form.Status = "Draft"; form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "proposer", Action = "withdraw", OperatedAt = DateTime.UtcNow });
        return (true, "签呈已撤回至草稿");
    }

    public async Task<(bool Success, string Message)> EnterPaperResultAsync(long id, SignFormApproveRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        form.Status = "Approved"; form.ApprovedBy = request.Signatory ?? userName; form.ApprovedAt = DateTime.UtcNow;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "approver", Action = "manual_approve", Comment = request.Comment, OperatedAt = DateTime.UtcNow });
        return (true, "纸质审批结果已录入");
    }

    private static SignFormDetailDto MapToDetailDto(SignForm form, string templateTemplateName,
        List<SignFormFlow> flows, List<SignFormErpLink> erpLinks) => new()
    {
        Id = form.Id, FormNo = form.FormNo, TemplateCode = form.TemplateCode,
        TemplateName = templateTemplateName, Title = form.Title, ContentData = form.ContentData,
        ProposerId = form.ProposerId, ProposerName = form.ProposerName, CompanyCode = form.CompanyCode,
        Receiver = form.Receiver, Attender = form.Attender, CcList = form.CcList,
        BrandContinuation = form.BrandContinuation, PriceContinuation = form.PriceContinuation,
        LimitOrderNo = form.LimitOrderNo, ShippingAddress = form.ShippingAddress,
        FreightPayer = form.FreightPayer, Status = form.Status, ApprovedBy = form.ApprovedBy,
        ApprovedAt = form.ApprovedAt, CreatedBy = form.CreatedBy, CreatedAt = form.CreatedAt,
        UpdatedBy = form.UpdatedBy, UpdatedAt = form.UpdatedAt,
        FlowRecords = flows.Select(f => new SignFormFlowDto { Id = f.Id, UserId = f.UserId, UserName = f.UserName, RoleType = f.RoleType, Action = f.Action, Comment = f.Comment, OperatedAt = f.OperatedAt }).OrderBy(f => f.OperatedAt).ToList(),
        ErpLinks = erpLinks.Select(e => new SignFormErpLinkDto { Id = e.Id, LinkType = e.LinkType, ErpTable = e.ErpTable, ErpField = e.ErpField, ErpKey = e.ErpKey, ErpCode = e.ErpCode, Action = e.Action, SyncStatus = e.SyncStatus, SyncResult = e.SyncResult, SyncAt = e.SyncAt }).ToList()
    };

    private static string ParseCustomerRegion(string contentData)
    {
        if (string.IsNullOrEmpty(contentData) || contentData == "{}") return "外地";
        try
        {
            using var doc = JsonDocument.Parse(contentData);
            // 先取 customerRegion
            if (doc.RootElement.TryGetProperty("customerRegion", out var cr)
                && cr.ValueKind == JsonValueKind.String)
            {
                var region = cr.GetString() ?? "";
                if (region.Contains("济南")) return "本地";
            }
            // 兼容：从 customerInfo 或 aboutText 也可以判断
            if (doc.RootElement.TryGetProperty("customerInfo", out var ci)
                && ci.ValueKind == JsonValueKind.String)
            {
                var info = ci.GetString() ?? "";
                if (info.Contains("济南")) return "本地";
            }
        }
        catch { }
        return "外地";
    }

    private static string ParseReasonType(string contentData)
    {
        if (string.IsNullOrEmpty(contentData) || contentData == "{}") return "";
        try
        {
            using var doc = JsonDocument.Parse(contentData);
            if (doc.RootElement.TryGetProperty("reasonType", out var rt) && rt.ValueKind == JsonValueKind.String)
                return rt.GetString() ?? "";
        }
        catch { }
        return "";
    }
}
