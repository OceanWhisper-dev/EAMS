using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.DTOs.Oa;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Oa;

/// <summary>
/// 签呈审批系统 — OA 办公模块
/// </summary>
[Route("api/oa/sign-forms")]
[Authorize]
public class SignFormController : BaseController
{
    private readonly ISignFormService _service;
    private readonly ISignFormTemplateService _templateService;
    private readonly ISignFormErpService _erpService;
    private readonly ISignFormContactMappingService _mappingService;
    private readonly IOaPrintService _printService;
    private readonly ISignFormAttachmentService _attachmentService;

    public SignFormController(
        ISignFormService service,
        ISignFormTemplateService templateService,
        ISignFormErpService erpService,
        ISignFormContactMappingService mappingService,
        IOaPrintService printService,
        ISignFormAttachmentService attachmentService)
    {
        _service = service;
        _templateService = templateService;
        _erpService = erpService;
        _mappingService = mappingService;
        _printService = printService;
        _attachmentService = attachmentService;
    }

    // ==================== 模板管理 ====================

    /// <summary>获取所有启用的模板列表</summary>
    [HttpGet("~/api/oa/sign-templates")]
    public async Task<IActionResult> GetTemplates()
    {
        var list = await _templateService.GetEnabledTemplatesAsync();
        return Success(list);
    }

    /// <summary>获取模板详情</summary>
    [HttpGet("~/api/oa/sign-templates/{templateCode}")]
    public async Task<IActionResult> GetTemplate(string templateCode)
    {
        var template = await _templateService.GetTemplateAsync(templateCode);
        return template == null ? Fail("模板不存在") : Success(template);
    }

    /// <summary>创建模板</summary>
    [HttpPost("~/api/oa/sign-templates")]
    public async Task<IActionResult> CreateTemplate([FromBody] SignFormTemplateCreateRequest request)
    {
        var (success, message, data) = await _templateService.CreateTemplateAsync(request);
        return success ? Success(data, message) : Fail(message);
    }

    /// <summary>更新模板</summary>
    [HttpPut("~/api/oa/sign-templates/{templateCode}")]
    public async Task<IActionResult> UpdateTemplate(string templateCode, [FromBody] SignFormTemplateUpdateRequest request)
    {
        var (success, message, data) = await _templateService.UpdateTemplateAsync(templateCode, request);
        return success ? Success(data, message) : Fail(message);
    }

    /// <summary>删除模板(系统预置不可删)</summary>
    [HttpDelete("~/api/oa/sign-templates/{templateCode}")]
    public async Task<IActionResult> DeleteTemplate(string templateCode)
    {
        var (success, message) = await _templateService.DeleteTemplateAsync(templateCode);
        return success ? Success(message) : Fail(message);
    }

    // ==================== 签呈 CRUD ====================

    /// <summary>查询签呈列表</summary>
    [HttpGet]
    public async Task<IActionResult> QueryList([FromQuery] SignFormListQuery query)
    {
        var result = await _service.QueryListAsync(query);
        return Success(result);
    }

    /// <summary>获取签呈详情</summary>
    [HttpGet("{id}")]
    public async Task<IActionResult> GetDetail(long id)
    {
        var detail = await _service.GetDetailAsync(id);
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
        var (success, message) = await _service.DeleteAsync(id);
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
    public async Task<IActionResult> Approve(long id, [FromBody] SignFormApproveRequest request)
    {
        var (success, message) = await _service.ApproveAsync(id, request, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>驳回审批 Pending→Rejected</summary>
    [HttpPost("{id}/reject")]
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

    // ==================== 联系人映射管理 ====================

    /// <summary>获取指定类型的映射联系人</summary>
    [HttpGet("~/api/oa/sign-contact-mappings")]
    public async Task<IActionResult> GetMappedContacts([FromQuery] string? type)
    {
        var list = string.IsNullOrEmpty(type)
            ? await _mappingService.GetAllMappingsAsync()
            : await _mappingService.GetMappedContactsAsync(type);
        return Success(list);
    }

    /// <summary>获取可选员工列表（未映射的）</summary>
    [HttpGet("~/api/oa/sign-contact-mappings/available-employees")]
    public async Task<IActionResult> GetAvailableEmployees()
    {
        var list = await _mappingService.GetAvailableEmployeesAsync();
        return Success(list);
    }

    /// <summary>添加映射</summary>
    [HttpPost("~/api/oa/sign-contact-mappings")]
    public async Task<IActionResult> AddMapping([FromBody] SignFormContactMappingCreateRequest request)
    {
        var (success, message) = await _mappingService.AddMappingAsync(request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>删除映射</summary>
    [HttpDelete("~/api/oa/sign-contact-mappings/{id}")]
    public async Task<IActionResult> RemoveMapping(long id)
    {
        var (success, message) = await _mappingService.RemoveMappingAsync(id);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>生成签呈编码预览</summary>
    [HttpGet("~/api/oa/sign-forms/generate-code")]
    public Task<IActionResult> GenerateCode([FromQuery] string attender, [FromQuery] string region = "J")
    {
        var today = DateTime.Now.ToString("yyyyMMdd");
        var code = $"{attender}{region}{today}**";
        return Task.FromResult(Success(new { code }));
    }

    // ==================== 打印模板 ====================

    /// <summary>获取签呈类型的打印模板列表</summary>
    [HttpGet("~/api/oa/print-templates")]
    public async Task<IActionResult> GetPrintTemplates([FromQuery] string typeCode)
    {
        var list = await _printService.GetTemplatesAsync(typeCode);
        return Success(list);
    }

    /// <summary>获取默认打印模板</summary>
    [HttpGet("~/api/oa/print-templates/default")]
    public async Task<IActionResult> GetDefaultPrintTemplate([FromQuery] string typeCode)
    {
        var tpl = await _printService.GetDefaultTemplateAsync(typeCode);
        return tpl == null ? Fail("无默认打印模板") : Success(tpl);
    }

    /// <summary>创建打印模板</summary>
    [HttpPost("~/api/oa/print-templates")]
    public async Task<IActionResult> CreatePrintTemplate([FromBody] OaPrintTemplateCreateRequest request)
    {
        var (success, message) = await _printService.CreateTemplateAsync(request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>更新打印模板</summary>
    [HttpPut("~/api/oa/print-templates/{id}")]
    public async Task<IActionResult> UpdatePrintTemplate(long id, [FromBody] OaPrintTemplateUpdateRequest request)
    {
        var (success, message) = await _printService.UpdateTemplateAsync(id, request);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>删除打印模板</summary>
    [HttpDelete("~/api/oa/print-templates/{id}")]
    public async Task<IActionResult> DeletePrintTemplate(long id)
    {
        var (success, message) = await _printService.DeleteTemplateAsync(id);
        return success ? Success(message) : Fail(message);
    }

    /// <summary>渲染打印预览HTML</summary>
    [HttpGet("~/api/oa/print-templates/{id}/preview/{signFormId}")]
    public async Task<IActionResult> RenderPreview(long id, long signFormId)
    {
        var html = await _printService.RenderPreviewAsync(id, signFormId);
        return Content(html, "text/html; charset=utf-8");
    }

    /// <summary>记录打印日志</summary>
    [HttpPost("~/api/oa/print-templates/{id}/print/{signFormId}")]
    public async Task<IActionResult> LogPrint(long id, long signFormId)
    {
        var (success, message) = await _printService.LogPrintAsync(signFormId, id, GetUserId(), GetUsername());
        return success ? Success(message) : Fail(message);
    }

    /// <summary>获取打印日志</summary>
    [HttpGet("~/api/oa/print-logs/{signFormId}")]
    public async Task<IActionResult> GetPrintLogs(long signFormId)
    {
        var list = await _printService.GetPrintLogsAsync(signFormId);
        return Success(list);
    }

    // ==================== 审批附件管理 ====================

    /// <summary>上传审批附件（图片/PDF）</summary>
    [HttpPost("{id}/attachments")]
    [RequestSizeLimit(20 * 1024 * 1024)] // 20MB
    public async Task<IActionResult> UploadAttachment(long id, IFormFile file)
    {
        if (file == null || file.Length == 0) return Fail("请选择文件");
        using var ms = new MemoryStream();
        await file.CopyToAsync(ms);
        var (success, message, fileId) = await _attachmentService.UploadAsync(id, file.FileName, file.ContentType ?? "application/octet-stream", ms.ToArray(), GetUserId());
        return success ? Success(new { id = fileId }, message) : Fail(message);
    }

    /// <summary>获取附件列表（不含文件内容）</summary>
    [HttpGet("{id}/attachments")]
    public async Task<IActionResult> GetAttachments(long id)
    {
        var list = await _attachmentService.GetListAsync(id);
        return Success(list);
    }

    /// <summary>下载附件</summary>
    [HttpGet("~/api/oa/sign-form-attachments/{attachmentId}/download")]
    public async Task<IActionResult> DownloadAttachment(long attachmentId)
    {
        var result = await _attachmentService.DownloadAsync(attachmentId);
        if (result == null) return Fail("附件不存在");
        var (data, fileName, fileType) = result.Value;
        return File(data, fileType, fileName);
    }

    /// <summary>删除附件</summary>
    [HttpDelete("~/api/oa/sign-form-attachments/{attachmentId}")]
    public async Task<IActionResult> DeleteAttachment(long attachmentId)
    {
        var (success, message) = await _attachmentService.DeleteAsync(attachmentId);
        return success ? Success(message) : Fail(message);
    }

    // ==================== 模板导入导出 ====================

    /// <summary>导出当前 basic 模板（布局 HTML/CSS + 打印 HTML）</summary>
    [HttpGet("~/api/oa/sign-forms/templates/export")]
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
    [HttpPost("~/api/oa/sign-forms/templates/import-preview")]
    public IActionResult ImportPreview([FromBody] TemplateExportDto request)
    {
        // 预览模式只返回数据本身，前端通过 DynamicFormRenderer 渲染预览
        return Success(request);
    }

    /// <summary>导入模板（应用模式：确认后写入数据库）</summary>
    [HttpPost("~/api/oa/sign-forms/templates/import-apply")]
    public async Task<IActionResult> ImportApply([FromBody] TemplateExportDto request)
    {
        // 更新 basic 模板布局
        var existingTpl = await _templateService.GetTemplateAsync("basic");
        if (existingTpl == null) return Fail("布局模板不存在");

        var layoutUpdate = new SignFormTemplateUpdateRequest
        {
            TemplateName = existingTpl.TemplateName,
            Category = existingTpl.Category,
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
