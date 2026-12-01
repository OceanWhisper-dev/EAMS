using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Logging;
using System.Text.Json;

namespace EAMS2026.Application.Services.Oa;

public class SignFormService : ISignFormService
{
    private readonly ISignFormRepository _formRepo;
    private readonly ISignFormTemplateRepository _templateRepo;
    private readonly ISignFormFlowRepository _flowRepo;
    private readonly ISignFormErpLinkRepository _erpLinkRepo;
    private readonly IUserRepository _userRepository;
    private readonly IEmployeeRepository _employeeRepository;
    private readonly IDataPermissionContext _dataPermissionContext;
    private readonly ISalespersonInfoProvider _salespersonInfoProvider;
    private readonly ILogger<SignFormService> _logger;

    public SignFormService(
        ISignFormRepository formRepo,
        ISignFormTemplateRepository templateRepo,
        ISignFormFlowRepository flowRepo,
        ISignFormErpLinkRepository erpLinkRepo,
        IUserRepository userRepository,
        IEmployeeRepository employeeRepository,
        IDataPermissionContext dataPermissionContext,
        ISalespersonInfoProvider salespersonInfoProvider,
        ILogger<SignFormService> logger)
    {
        _formRepo = formRepo;
        _templateRepo = templateRepo;
        _flowRepo = flowRepo;
        _erpLinkRepo = erpLinkRepo;
        _userRepository = userRepository;
        _employeeRepository = employeeRepository;
        _dataPermissionContext = dataPermissionContext;
        _salespersonInfoProvider = salespersonInfoProvider;
        _logger = logger;
    }

    public async Task<PagedResult<SignFormListItemDto>> QueryListAsync(SignFormListQuery query, long? userId = null)
    {
        // 数据权限（Q6/Q10 决策，现改为管理员可配置，走 DataPermissionContext）：
        // - 签呈模块（signform）按角色×模块配置范围；目标（部门/员工/销售员）映射为 attender 姓名集合过滤
        string[]? attenderNames = null;
        if (userId.HasValue)
            attenderNames = await ResolveAttenderNamesAsync(userId.Value);

        var result = await _formRepo.QueryAsync(
            query.Status, query.TemplateCode, query.ProposerId,
            query.Keyword, query.DateFrom, query.DateTo,
            query.Attender, query.Receiver, query.CustomerInfo, query.ReasonType, query.FormNo, query.Region,
            query.Page, query.PageSize, attenderExact: null, attenderNames);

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

    /// <summary>
    /// 解析签呈数据权限（管理员可配置，走 DataPermissionContext，模块标识 signform）：
    /// 将解析出的目标（部门/员工/销售员）映射为 attender 姓名集合；ALL 时返回 null（不过滤）。
    /// C2 修复：解析结果为空集合（无可视目标，含用户未关联员工等场景）时返回哨兵值强制空结果，
    /// 不再回落为 null（不过滤）——旧写法会让数据权限配置失效形成旁路，与 tax/vouch 模块的
    /// __NO_SALESPERSON__ 哨兵模式一致。哨兵不匹配任何真实经办人姓名。
    /// </summary>
    private async Task<string[]?> ResolveAttenderNamesAsync(long userId)
    {
        const string noAttenderSentinel = "__NO_ATTENDER__";
        var result = await _dataPermissionContext.ResolveAsync(userId, "signform");
        if (result.IsAll)
            return null;

        var names = new HashSet<string>(StringComparer.Ordinal);

        // 部门目标 → 该部门员工姓名（C1 修复：一次加载全量员工后内存分组，
        // 替代 foreach 部门逐条 GetByDepartmentIdAsync 的 N+1 查询；员工表量级小）
        var hasDeptTarget = result.DepartmentIds is { Count: > 0 };
        var hasEmpTarget = result.EmployeeIds is { Count: > 0 };
        if (hasDeptTarget || hasEmpTarget)
        {
            var all = await _employeeRepository.GetAllAsync();
            if (hasDeptTarget)
            {
                var deptIds = new HashSet<long>(result.DepartmentIds!);
                foreach (var emp in all.Where(e => e.DepartmentId.HasValue && deptIds.Contains(e.DepartmentId.Value)))
                    if (!string.IsNullOrWhiteSpace(emp.Name)) names.Add(emp.Name);
            }
            if (hasEmpTarget)
            {
                var empIds = new HashSet<long>(result.EmployeeIds!);
                foreach (var emp in all.Where(e => empIds.Contains(e.Id)))
                    if (!string.IsNullOrWhiteSpace(emp.Name)) names.Add(emp.Name);
            }
        }

        // 销售员目标 → 销售员姓名（与 attender 存储语义一致：经办人姓名）
        if (result.SalespersonCodes is { Count: > 0 })
        {
            var nameMap = await _salespersonInfoProvider.GetSalespersonNamesByCodesAsync(result.SalespersonCodes);
            foreach (var name in nameMap.Values)
                if (!string.IsNullOrWhiteSpace(name)) names.Add(name);
        }

        return names.Count > 0 ? names.ToArray() : [noAttenderSentinel];
    }

    public async Task<SignFormDetailDto?> GetDetailAsync(long id, long userId)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return null;
        // C1 修复（IDOR）：详情可见性与列表数据权限同口径——
        // 管理员、创建人可见；待审批单对持有签呈权限的用户开放（现有审批流程无指定审批人机制，
        // 审批人打开详情依赖此口径）；其余按数据权限解析的经办人姓名集合判定，与 QueryListAsync 一致。
        if (!await IsAdminAsync(userId) && form.CreatedBy != userId && form.Status != "Pending")
        {
            var visibleNames = await ResolveAttenderNamesAsync(userId);
            if (visibleNames != null && !visibleNames.Contains(form.Attender ?? ""))
                return null;
        }
        return await GetDetailCoreAsync(form);
    }

    /// <summary>加载模板/审批流/ERP 关联组装详情，不做可见性校验（供创建人创建后回显复用）</summary>
    private async Task<SignFormDetailDto> GetDetailCoreAsync(SignForm form)
    {
        var template = await _templateRepo.GetByTemplateCodeAsync(form.TemplateCode);
        var flows = await _flowRepo.GetBySignFormIdAsync(form.Id);
        var erpLinks = await _erpLinkRepo.GetBySignFormIdAsync(form.Id);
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
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[CreateAsync] 解析签呈 contentData 失败，region/date 使用默认值");
            }
        }
        var companyCode = await _formRepo.GenerateCompanyCodeAsync(attender, request.CustomerInfo ?? "", region, dateStr);

        var entity = new SignForm
        {
            FormNo = formNo, TemplateCode = request.TemplateCode, Title = request.Title,
            ContentData = SanitizeContentData(request.ContentData) ?? "",  // 存储型 XSS 防护：入库前净化富文本字段
            ProposerId = request.ProposerId > 0 ? request.ProposerId : userId,
            ProposerName = string.IsNullOrEmpty(request.ProposerName) ? userName : request.ProposerName,
            CompanyCode = companyCode, Receiver = request.Receiver, Attender = attender,
            CcList = request.CcList, BrandContinuation = request.BrandContinuation,
            PriceContinuation = request.PriceContinuation, LimitOrderNo = request.LimitOrderNo,
            ShippingAddress = request.ShippingAddress, FreightPayer = request.FreightPayer,
            CustomerInfo = request.CustomerInfo ?? "",
            FormDate = DateOnly.TryParse(dateStr, out var parsedDate) ? parsedDate : null,
            Status = "Draft", CreatedBy = userId, CreatedAt = DateTime.UtcNow, UpdatedBy = userId, UpdatedAt = DateTime.UtcNow
        };
        var formId = await _formRepo.AddAsync(entity);
        // 创建回显：创建人刚创建的单据必对本人可见，直接走无校验的详情组装
        var created = await _formRepo.GetByIdAsync(formId);
        var detail = created == null ? null : await GetDetailCoreAsync(created);
        return (true, "签呈创建成功", detail);
    }

    public async Task<(bool Success, string Message)> UpdateAsync(long id, SignFormUpdateRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可编辑");
        // 水平越权防护：仅创建人本人可编辑草稿
        if (form.CreatedBy != userId && !await IsAdminAsync(userId))
            return (false, "仅创建人本人可编辑该签呈");
        form.Title = request.Title;
        form.ContentData = SanitizeContentData(request.ContentData) ?? "";  // 存储型 XSS 防护：入库前净化富文本字段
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
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "[UpdateAsync] 解析签呈 contentData 日期失败，FormDate 置空");
            }
        }
        form.FormDate = formDate;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        return (true, "签呈更新成功");
    }

    /// <summary>
    /// 存储型 XSS 防护：净化 contentData 中的富文本字段（reasonDesc 等），
    /// 白名单允许常用排版标签、剥离 on* 事件属性与 javascript: 协议。
    /// 仅净化 JSON 中的字符串值；非 JSON 原样返回。
    /// </summary>
    private static string? SanitizeContentData(string? contentData)
    {
        if (string.IsNullOrEmpty(contentData)) return contentData;
        try
        {
            var node = global::System.Text.Json.Nodes.JsonNode.Parse(contentData);
            if (node == null) return contentData;
            SanitizeNode(node);
            return node.ToJsonString();
        }
        catch
        {
            // JSON 结构损坏时保持原样（由现有解析日志兜底），不阻断业务
            return contentData;
        }
    }

    // 参数 JsonNode?：JsonObject/JsonArray 元素与递归值可能为 null，方法体用 `node is ...` 匹配对 null 安全
    private static void SanitizeNode(global::System.Text.Json.Nodes.JsonNode? node)
    {
        if (node is global::System.Text.Json.Nodes.JsonObject obj)
        {
            foreach (var kv in obj.ToList())
            {
                var val = kv.Value;
                if (val is global::System.Text.Json.Nodes.JsonValue v &&
                    v.TryGetValue<string>(out var str) &&
                    (kv.Key.Equals("reasonDesc", StringComparison.OrdinalIgnoreCase) ||
                     kv.Key.Equals("brandDiff", StringComparison.OrdinalIgnoreCase) ||
                     kv.Key.Equals("priceDiff", StringComparison.OrdinalIgnoreCase)))
                {
                    // 富文本字段（渲染走 v-html）在写入前净化
                    obj[kv.Key] = HtmlSanitizer.Sanitize(str);
                }
                else
                {
                    SanitizeNode(val);
                }
            }
        }
        else if (node is global::System.Text.Json.Nodes.JsonArray arr)
        {
            foreach (var item in arr) SanitizeNode(item);
        }
    }

    public async Task<(bool Success, string Message)> DeleteAsync(long id, long userId)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可删除");
        // 水平越权防护：仅创建人本人或超级管理员可删除（管理员重置/清理用）
        if (form.CreatedBy != userId && !await IsAdminAsync(userId))
            return (false, "仅创建人本人可删除该签呈");
        await _formRepo.SoftDeleteAsync(id);
        return (true, "签呈已删除");
    }

    /// <summary>是否超级管理员（role_id = 1，与 ReportService.EnsureAdminAsync 一致）</summary>
    private async Task<bool> IsAdminAsync(long userId)
    {
        try
        {
            var roles = await _userRepository.GetUserRolesAsync(userId);
            return roles?.Any(r => r.Id == 1) == true;
        }
        catch
        {
            return false;
        }
    }

    // ===== 审批流程 =====

    public async Task<(bool Success, string Message)> SubmitAsync(long id, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        if (form.Status != "Draft") return (false, "仅草稿状态的签呈可提交审批");
        // 水平越权防护：仅创建人本人可提交
        if (form.CreatedBy != userId && !await IsAdminAsync(userId))
            return (false, "仅创建人本人可提交该签呈");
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
        // 水平越权防护：仅创建人本人可撤回
        if (form.CreatedBy != userId && !await IsAdminAsync(userId))
            return (false, "仅创建人本人可撤回该签呈");
        form.Status = "Draft"; form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "proposer", Action = "withdraw", OperatedAt = DateTime.UtcNow });
        return (true, "签呈已撤回至草稿");
    }

    public async Task<(bool Success, string Message)> EnterPaperResultAsync(long id, SignFormApproveRequest request, long userId, string userName)
    {
        var form = await _formRepo.GetByIdAsync(id);
        if (form == null) return (false, "签呈不存在");
        // 状态机加固：仅待审批（Pending）状态的签呈可录入纸质审批结果，防止 Draft/Rejected 绕过审批流
        if (form.Status != "Pending") return (false, "仅待审批状态的签呈可录入纸质审批结果");
        // 权限防护：纸质结果录入应由审批操作人（本处统一视为审批人）执行；此处校验归属或管理员不适用，
        // 审批操作本就面向他人单据，保留原语义——仅加固状态机，防止任意状态直接置 Approved。
        form.Status = "Approved"; form.ApprovedBy = request.Signatory ?? userName; form.ApprovedAt = DateTime.UtcNow;
        form.UpdatedBy = userId; form.UpdatedAt = DateTime.UtcNow;
        await _formRepo.UpdateAsync(form);
        await _flowRepo.AddAsync(new SignFormFlow { SignFormId = id, UserId = userId, UserName = userName, RoleType = "approver", Action = "manual_approve", Comment = request.Comment, OperatedAt = DateTime.UtcNow });
        return (true, "纸质审批结果已录入");
    }

    private static SignFormDetailDto MapToDetailDto(SignForm form, string templateName,
        List<SignFormFlow> flows, List<SignFormErpLink> erpLinks) => new()
    {
        Id = form.Id, FormNo = form.FormNo, TemplateCode = form.TemplateCode,
        TemplateName = templateName, Title = form.Title, ContentData = form.ContentData,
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

    private string ParseCustomerRegion(string contentData)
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
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[ParseCustomerRegion] 解析签呈客户地区失败");
        }
        return "外地";
    }

    private string ParseReasonType(string contentData)
    {
        if (string.IsNullOrEmpty(contentData) || contentData == "{}") return "";
        try
        {
            using var doc = JsonDocument.Parse(contentData);
            if (doc.RootElement.TryGetProperty("reasonType", out var rt) && rt.ValueKind == JsonValueKind.String)
                return rt.GetString() ?? "";
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[ParseReasonType] 解析签呈 reasonType 失败");
        }
        return "";
    }
}
