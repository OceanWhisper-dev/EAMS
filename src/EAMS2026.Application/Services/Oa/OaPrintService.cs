using global::System.Text.Json;
using System.Text;
using System.Text.RegularExpressions;
using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.Oa;

public class OaPrintService : IOaPrintService
{
    private readonly IOaPrintTemplateRepository _tplRepo;
    private readonly IOaPrintLogRepository _logRepo;
    private readonly ISignFormRepository _formRepo;
    private readonly ISysConfigRepository _configRepo;
    private readonly ILogger<OaPrintService> _logger;

    public OaPrintService(IOaPrintTemplateRepository tplRepo, IOaPrintLogRepository logRepo, ISignFormRepository formRepo, ISysConfigRepository configRepo, ILogger<OaPrintService> logger)
    {
        _tplRepo = tplRepo;
        _logRepo = logRepo;
        _formRepo = formRepo;
        _configRepo = configRepo;
        _logger = logger;
    }

    public async Task<List<OaPrintTemplateDto>> GetTemplatesAsync(string formTypeCode)
    {
        var list = await _tplRepo.GetByFormTypeAsync(formTypeCode);
        return list.Select(MapDto).ToList();
    }

    public async Task<OaPrintTemplateDto?> GetDefaultTemplateAsync(string formTypeCode)
    {
        var tpl = await _tplRepo.GetDefaultByFormTypeAsync(formTypeCode);
        return tpl == null ? null : MapDto(tpl);
    }

    public async Task<(bool Success, string Message)> CreateTemplateAsync(OaPrintTemplateCreateRequest request)
    {
        var entity = new OaPrintTemplate
        {
            TemplateCode = request.TemplateCode,
            TemplateName = request.TemplateName,
            SignFormTypeCode = request.SignFormTypeCode,
            IsDefault = request.IsDefault,
            ContentHtml = request.ContentHtml,
            IsEnabled = true,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };
        await _tplRepo.AddAsync(entity);
        return (true, "打印模板创建成功");
    }

    public async Task<(bool Success, string Message)> UpdateTemplateAsync(long id, OaPrintTemplateUpdateRequest request)
    {
        var existing = await _tplRepo.GetByIdAsync(id);
        if (existing == null) return (false, "模板不存在");
        existing.TemplateName = request.TemplateName;
        existing.IsDefault = request.IsDefault;
        existing.ContentHtml = request.ContentHtml;
        existing.IsEnabled = request.IsEnabled;
        existing.UpdatedAt = DateTime.UtcNow;
        await _tplRepo.UpdateAsync(existing);
        return (true, "打印模板已更新");
    }

    public async Task<(bool Success, string Message)> DeleteTemplateAsync(long id)
    {
        await _tplRepo.DeleteAsync(id);
        return (true, "已删除");
    }

    public async Task<string> RenderPreviewAsync(long printTemplateId, long signFormId)
    {
        var tpl = await _tplRepo.GetByIdAsync(printTemplateId);
        var form = await _formRepo.GetByIdAsync(signFormId);
        if (tpl == null || form == null) return "<p>模板或签呈不存在</p>";

        // 从系统配置加载 Add/Fax/Tel 默认值（contentData 中没有时作为回退）
        var defaultAddress = (await _configRepo.GetByKeyAsync("sign_default_address"))?.ConfigValue ?? "";
        var defaultFax = (await _configRepo.GetByKeyAsync("sign_default_fax"))?.ConfigValue ?? "";
        var defaultTel = (await _configRepo.GetByKeyAsync("sign_default_tel"))?.ConfigValue ?? "";

        return RenderHtml(tpl.ContentHtml, form, defaultAddress, defaultFax, defaultTel);
    }

    public async Task<(bool Success, string Message)> LogPrintAsync(long signFormId, long printTemplateId, long userId, string userName)
    {
        var log = new OaPrintLog
        {
            SignFormId = signFormId,
            PrintTemplateId = printTemplateId,
            PrintedBy = userId,
            PrintedByName = userName,
            PrintedAt = DateTime.UtcNow
        };
        await _logRepo.AddAsync(log);
        return (true, "打印已记录");
    }

    public async Task<List<OaPrintLogDto>> GetPrintLogsAsync(long signFormId)
    {
        var logs = await _logRepo.GetBySignFormIdAsync(signFormId);
        var result = new List<OaPrintLogDto>();
        foreach (var log in logs)
        {
            var tpl = await _tplRepo.GetByIdAsync(log.PrintTemplateId);
            result.Add(new OaPrintLogDto
            {
                Id = log.Id,
                SignFormId = log.SignFormId,
                TemplateName = tpl?.TemplateName ?? $"[ID:{log.PrintTemplateId}]",
                PrintedByName = log.PrintedByName,
                PrintedAt = log.PrintedAt
            });
        }
        return result;
    }

    private string RenderHtml(string template, Domain.Entities.Oa.SignForm form, string defaultAddress = "", string defaultFax = "", string defaultTel = "")
    {
        // C4 修复（存储型 XSS）：模板 HTML 本身由管理员维护（oa-signform:template 权限收口），
        // 但注入的用户可控值须先做 HTML 转义再 Replace。唯一例外是 reasonDesc（富文本，
        // 已按白名单净化，见下方 2b）。√/空格等字面替换值不经过转义。
        string Enc(string? s) => global::System.Text.Encodings.Web.HtmlEncoder.Default.Encode(s ?? "");

        var html = template;

        // ========== 1. 固定实体字段（ContentData 不存在这些字段） ==========
        html = html.Replace("{{formNo}}", Enc(form.FormNo));
        html = html.Replace("{{title}}", Enc(form.Title));
        html = html.Replace("{{proposerName}}", Enc(form.ProposerName));
        html = html.Replace("{{companyCode}}", Enc(form.CompanyCode));
        html = html.Replace("{{createdAt}}", Enc(form.CreatedAt.ToString("yyyy-MM-dd")));
        html = html.Replace("{{printDate}}", Enc(DateTime.Now.ToString("yyyy-MM-dd HH:mm")));
        html = html.Replace("{{printYear}}", Enc(DateTime.Now.Year.ToString()));

        // ========== 2. ContentData JSON 替换 ==========
        global::System.Text.Json.JsonElement contentData = default;
        try
        {
            contentData = global::System.Text.Json.JsonSerializer.Deserialize<global::System.Text.Json.JsonElement>(form.ContentData);

            // 2a. 替换所有简单值字段（字符串/数字/布尔）
            foreach (var prop in contentData.EnumerateObject())
            {
                if (prop.Value.ValueKind != global::System.Text.Json.JsonValueKind.String &&
                    prop.Value.ValueKind != global::System.Text.Json.JsonValueKind.Number &&
                    prop.Value.ValueKind != global::System.Text.Json.JsonValueKind.True &&
                    prop.Value.ValueKind != global::System.Text.Json.JsonValueKind.False)
                    continue;
                var val = prop.Value.ValueKind == global::System.Text.Json.JsonValueKind.String
                    ? prop.Value.GetString() ?? ""
                    : prop.Value.ToString();
                html = html.Replace("{{" + prop.Name + "}}", Enc(val));
            }

            // 2b. 兼容 reasonType / reasonDesc（处理任意 JSON 值类型）
            if (contentData.TryGetProperty("reasonType", out var rt))
                // 非字符串分支同样 Enc：对象/数组 ToString() 是原始 JSON 文本，未编码会形成存储型 XSS
                html = html.Replace("{{reasonType}}", rt.ValueKind == JsonValueKind.String ? Enc(rt.GetString()) : Enc(rt.ToString()));
            if (contentData.TryGetProperty("reasonDesc", out var rd))
                html = html.Replace("{{reasonDesc}}",
                    // 存储型 XSS 防护：打印渲染富文本前按白名单净化
                    rd.ValueKind == JsonValueKind.String ? HtmlSanitizer.Sanitize(rd.GetString()) : "");
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[RenderHtml] 解析签呈 contentData 失败，占位符使用默认值");
        }

        // ========== 3. 实体字段覆盖（仅在非空时覆盖 ContentData 中的值） ==========
        if (!string.IsNullOrEmpty(form.Receiver)) html = html.Replace("{{receiver}}", Enc(form.Receiver));
        if (!string.IsNullOrEmpty(form.Attender)) html = html.Replace("{{attender}}", Enc(form.Attender));
        if (!string.IsNullOrEmpty(form.CcList)) html = html.Replace("{{ccList}}", Enc(form.CcList));
        if (!string.IsNullOrEmpty(form.CustomerInfo)) html = html.Replace("{{customerInfo}}", Enc(form.CustomerInfo));
        if (!string.IsNullOrEmpty(form.LimitOrderNo)) html = html.Replace("{{limitOrderNo}}", Enc(form.LimitOrderNo));
        if (!string.IsNullOrEmpty(form.ShippingAddress)) html = html.Replace("{{shippingAddress}}", Enc(form.ShippingAddress));
        if (!string.IsNullOrEmpty(form.FreightPayer)) html = html.Replace("{{freightPayer}}", Enc(form.FreightPayer));

        // ========== 4. 品牌延续 ==========
        try
        {
            if (!string.IsNullOrEmpty(form.BrandContinuation))
            {
                var bc = global::System.Text.Json.JsonSerializer.Deserialize<global::System.Text.Json.JsonElement>(form.BrandContinuation);
                html = html.Replace("{{brandContYn}}", bc.TryGetProperty("isContinued", out var bci) && bci.GetBoolean() ? "√" : " ");
                html = html.Replace("{{brandContNn}}", bc.TryGetProperty("isContinued", out var bci2) && bci2.GetBoolean() ? " " : "√");
                html = html.Replace("{{brandLastDate}}", bc.TryGetProperty("lastPurchaseDate", out var bld) ? Enc(bld.GetString()) : "");
                html = html.Replace("{{brandDiff}}", bc.TryGetProperty("difference", out var bd) ? Enc(bd.GetString()) : "");
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[RenderHtml] 解析品牌延续 JSON 失败");
        }

        // ========== 5. 价格延续 ==========
        try
        {
            if (!string.IsNullOrEmpty(form.PriceContinuation))
            {
                var pc = global::System.Text.Json.JsonSerializer.Deserialize<global::System.Text.Json.JsonElement>(form.PriceContinuation);
                html = html.Replace("{{priceContYn}}", pc.TryGetProperty("isContinued", out var pci) && pci.GetBoolean() ? "√" : " ");
                html = html.Replace("{{priceContNn}}", pc.TryGetProperty("isContinued", out var pci2) && pci2.GetBoolean() ? " " : "√");
                html = html.Replace("{{priceLastDate}}", pc.TryGetProperty("lastPurchaseDate", out var pld) ? pld.GetString() ?? "" : "");
                html = html.Replace("{{priceDiff}}", pc.TryGetProperty("difference", out var pd) ? pd.GetString() ?? "" : "");
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[RenderHtml] 解析价格延续 JSON 失败");
        }

        // ========== 6. 系统配置回退（ContentData 中没有的字段用系统默认值） ==========
        if (!string.IsNullOrEmpty(defaultAddress)) html = html.Replace("{{addText}}", Enc(defaultAddress));
        if (!string.IsNullOrEmpty(defaultFax)) html = html.Replace("{{fax}}", Enc(defaultFax));
        if (!string.IsNullOrEmpty(defaultTel)) html = html.Replace("{{tel}}", Enc(defaultTel));

        // ========== 7. 清理所有未替换的 {{占位符}} ==========
        html = Regex.Replace(html, @"\{\{[^}]*\}\}", "");

        return html;
    }

    private static OaPrintTemplateDto MapDto(OaPrintTemplate t) => new()
    {
        Id = t.Id, TemplateCode = t.TemplateCode, TemplateName = t.TemplateName,
        SignFormTypeCode = t.SignFormTypeCode, IsDefault = t.IsDefault,
        ContentHtml = t.ContentHtml, IsEnabled = t.IsEnabled
    };
}
