using EAMS2026.Application.Common.Contracts;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.DTOs.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈审批系统 — OA 办公模块
/// R2 拆分：模板管理 → SignFormTemplateController，联系人映射 → SignFormContactMappingController，
/// 打印模板 → OaPrintTemplateController，附件下载/删除 → SignFormAttachmentController；
/// 本控制器仅保留签呈主体（CRUD/审批/ERP 参照/附件上传/模板导入导出）。
/// </summary>
[ApiController]
[Route("api/oa/sign-forms")]
[Authorize]
// C3 修复：模块级权限边界（此前仅登录校验，任意登录用户可调用全部端点，含审批）。
// 挂 oa-signform 菜单级策略：能进入签呈模块的用户本就持有，正常操作不受影响。
[Authorize(Policy = "oa-signform")]
public class SignFormController : BaseController
{
    private readonly ISignFormService _service;
    private readonly IErpReferenceService _erpService;
    private readonly ISignFormTemplateService _templateService;
    private readonly IOaPrintService _printService;
    private readonly ISignFormAttachmentService _attachmentService;

    public SignFormController(
        ISignFormService service,
        IErpReferenceService erpService,
        ISignFormTemplateService templateService,
        IOaPrintService printService,
        ISignFormAttachmentService attachmentService)
    {
        _service = service;
        _erpService = erpService;
        _templateService = templateService;
        _printService = printService;
        _attachmentService = attachmentService;
    }

    // ==================== 签呈 CRUD ====================

    /// <summary>查询签呈列表</summary>
    [HttpGet]
    public async Task<IActionResult> QueryList([FromQuery] SignFormListQuery query)
    {
        var result = await _service.QueryListAsync(query, GetUserId());
        return Success(result);
    }

    /// <summary>获取签呈详情（C1 修复：按调用方用户校验可见性，越权统一返回"签呈不存在"不暴露存在性）</summary>
    [HttpGet("{id}")]
    public async Task<IActionResult> GetDetail(long id)
    {
        var detail = await _service.GetDetailAsync(id, GetUserId());
        return detail == null ? Fail("签呈不存在") : Success(detail);
    }

    /// <summary>创建签呈</summary>
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] SignFormCreateRequest request)
    {
        var (success, message, data) = await _service.CreateAsync(request, GetUserId(), GetEmployeeName());
        return success ? Success(data, message) : Fail(message);
    }

    /// <summary>编辑签呈(仅Draft)</summary>
    [HttpPut("{id}")]
    public async Task<IActionResult> Update(long id, [FromBody] SignFormUpdateRequest request)
    {
        var (success, message) = await _service.UpdateAsync(id, request, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>删除签呈(仅Draft)</summary>
    [HttpDelete("{id}")]
    public async Task<IActionResult> Delete(long id)
    {
        var (success, message) = await _service.DeleteAsync(id, GetUserId());
        return success ? Success(message) : Fail(message);
    }

    // ==================== 审批流程 ====================

    /// <summary>提交审批 Draft→Pending</summary>
    [HttpPost("{id}/submit")]
    public async Task<IActionResult> Submit(long id)
    {
        var (success, message) = await _service.SubmitAsync(id, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>同意审批 Pending→Approved</summary>
    [HttpPost("{id}/approve")]
    // C3 修复：审批三操作挂按钮级策略（前端审批按钮本就按此权限码显示，接口侧对齐，防止绕过 UI 直调）
    [Authorize(Policy = "oa-signform:approve")]
    public async Task<IActionResult> Approve(long id, [FromBody] SignFormApproveRequest request)
    {
        var (success, message) = await _service.ApproveAsync(id, request, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>驳回审批 Pending→Rejected</summary>
    [HttpPost("{id}/reject")]
    [Authorize(Policy = "oa-signform:approve")]
    public async Task<IActionResult> Reject(long id, [FromBody] SignFormApproveRequest request)
    {
        var (success, message) = await _service.RejectAsync(id, request, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>撤回审批 Pending→Draft</summary>
    [HttpPost("{id}/withdraw")]
    public async Task<IActionResult> Withdraw(long id)
    {
        var (success, message) = await _service.WithdrawAsync(id, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>录入纸质审批结果</summary>
    [HttpPost("{id}/paper-result")]
    [Authorize(Policy = "oa-signform:approve")]
    public async Task<IActionResult> EnterPaperResult(long id, [FromBody] SignFormApproveRequest request)
    {
        var (success, message) = await _service.EnterPaperResultAsync(id, request, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    // ==================== ERP 参照 ====================

    /// <summary>ERP商品(存货)参照</summary>
    [HttpGet("erp/products")]
    public async Task<IActionResult> QueryProducts([FromQuery] string? keyword, [FromQuery] int page = 1, [FromQuery] int pageSize = 20)
    {
        var list = await _erpService.QueryProductsAsync(keyword ?? "", page, pageSize);
        return Success(list);
    }

    /// <summary>ERP客户参照</summary>
    [HttpGet("erp/customers")]
    public async Task<IActionResult> QueryCustomers([FromQuery] string? keyword)
    {
        var list = await _erpService.QueryCustomersAsync(keyword ?? "");
        return Success(list);
    }

    /// <summary>ERP订单查询</summary>
    [HttpGet("erp/orders/{code}")]
    public async Task<IActionResult> GetOrder(string code)
    {
        var order = await _erpService.GetOrderByCodeAsync(code);
        return order == null ? Fail("订单不存在") : Success(order);
    }

    /// <summary>ERP订单配额查询</summary>
    [HttpGet("erp/orders/{code}/quota")]
    public async Task<IActionResult> GetOrderQuota(string code)
    {
        var quota = await _erpService.GetOrderQuotaAsync(code);
        return Success(quota ?? new ErpOrderQuotaDto { OrderCode = code });
    }

    /// <summary>ERP价格策略查询</summary>
    [HttpGet("erp/price-policy")]
    public async Task<IActionResult> GetPricePolicy([FromQuery] string productCode, [FromQuery] string? cusCode)
    {
        var policy = await _erpService.GetProductPolicyPriceAsync(productCode, cusCode);
        return Success(policy);
    }

    /// <summary>生成签呈编码预览</summary>
    [HttpGet("generate-code")]
    public Task<IActionResult> GenerateCode([FromQuery] string attender, [FromQuery] string region = "J")
    {
        var today = DateTime.Now.ToString("yyyyMMdd");
        var code = $"{attender}{region}{today}**";
        return Task.FromResult(Success(new { code }));
    }

    // ==================== 审批附件管理 ====================

    /// <summary>上传审批附件（图片/PDF）</summary>
    [HttpPost("{id}/attachments")]
    [RequestSizeLimit(20 * 1024 * 1024)] // 20MB
    public async Task<IActionResult> UploadAttachment(long id, IFormFile file)
    {
        if (file == null || file.Length == 0) return Fail("请选择文件");
        // C5 修复：扩展名白名单（与端点注释"图片/PDF"对齐）——svg/html 等可承载脚本的类型拒绝入库，
        // 从源头消除下载内联打开时的存储型 XSS 面
        var ext = Path.GetExtension(file.FileName ?? "").ToLowerInvariant();
        if (!new[] { ".jpg", ".jpeg", ".png", ".gif", ".pdf" }.Contains(ext))
            return Fail("仅支持 jpg/jpeg/png/gif/pdf 格式的附件");
        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);
        var (success, message, fileId) = await _attachmentService.UploadAsync(id, file.FileName ?? "", file.ContentType ?? "application/octet-stream", ms.ToArray(), GetUserId());
        return success ? Success(new { id = fileId }, message) : Fail(message);
    }

    /// <summary>获取附件列表（不含文件内容）</summary>
    [HttpGet("{id}/attachments")]
    public async Task<IActionResult> GetAttachments(long id)
    {
        var list = await _attachmentService.GetListAsync(id);
        return Success(list);
    }

    // ==================== 模板导入导出 ====================

    /// <summary>导出当前 basic 模板（布局 HTML/CSS + 打印 HTML）</summary>
    [HttpGet("templates/export")]
    public async Task<IActionResult> ExportTemplates()
    {
        var tpl = await _templateService.GetTemplateAsync("basic");
        var printTpl = await _printService.GetDefaultTemplateAsync("basic");

        var result = new TemplateExportDto
        {
            LayoutHtml = tpl?.LayoutHtml ?? "",
            LayoutCss = tpl?.LayoutCss ?? "",
            PrintHtml = printTpl?.ContentHtml ?? ""
        };
        return Success(result);
    }

    /// <summary>导入模板（预览模式：仅返回数据不写入，前端预览后确认）</summary>
    [HttpPost("templates/import-preview")]
    public IActionResult ImportPreview([FromBody] TemplateExportDto request)
    {
        // 预览模式只返回数据本身，前端通过 DynamicFormRenderer 渲染预览
        return Success(request);
    }

    /// <summary>导入模板（应用模式：确认后写入数据库）—— 模板写权限收口（CR-2，防任意用户投毒全局模板）</summary>
    [Authorize(Policy = "oa-signform:template")]
    [HttpPost("templates/import-apply")]
    public async Task<IActionResult> ImportApply([FromBody] TemplateExportDto request)
    {
        // 更新 basic 模板布局
        var existingTpl = await _templateService.GetTemplateAsync("basic");
        if (existingTpl == null) return Fail("布局模板不存在");

        var layoutUpdate = new SignFormTemplateUpdateRequest
        {
            TemplateName = existingTpl.TemplateName,
            FieldsConfig = existingTpl.FieldsConfig,
            LayoutConfig = existingTpl.LayoutConfig,
            ErpReadConfig = existingTpl.ErpReadConfig,
            ErpWriteConfig = existingTpl.ErpWriteConfig,
            LayoutHtml = request.LayoutHtml,
            LayoutCss = request.LayoutCss,
            IsEnabled = true
        };
        var (layoutSuccess, layoutMsg, _) = await _templateService.UpdateTemplateAsync("basic", layoutUpdate);
        if (!layoutSuccess) return Fail("布局模板更新失败：" + layoutMsg);

        // 更新打印模板
        var defaultPrint = await _printService.GetDefaultTemplateAsync("basic");
        if (defaultPrint != null)
        {
            var printUpdate = new OaPrintTemplateUpdateRequest
            {
                TemplateName = defaultPrint.TemplateName,
                IsDefault = true,
                ContentHtml = request.PrintHtml,
                IsEnabled = true
            };
            var (printSuccess, printMsg) = await _printService.UpdateTemplateAsync(defaultPrint.Id, printUpdate);
            if (!printSuccess) return Fail("打印模板更新失败：" + printMsg);
        }

        return Success("模板已更新");
    }
}
