using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;

namespace EAMS2026.Application.Services.Oa;

public class SignFormTemplateService : ISignFormTemplateService
{
    private readonly ISignFormTemplateRepository _repo;

    public SignFormTemplateService(ISignFormTemplateRepository repo)
    {
        _repo = repo;
    }

    public async Task<List<SignFormTemplateDto>> GetEnabledTemplatesAsync()
    {
        var templates = await _repo.GetAllEnabledAsync();
        return templates.Select(MapToDto).ToList();
    }

    public async Task<SignFormTemplateDto?> GetTemplateAsync(string typeCode)
    {
        var template = await _repo.GetByTemplateCodeAsync(typeCode);
        return template == null ? null : MapToDto(template);
    }

    public async Task<(bool Success, string Message, SignFormTemplateDto? Data)> CreateTemplateAsync(SignFormTemplateCreateRequest request)
    {
        var existing = await _repo.GetByTemplateCodeAsync(request.TemplateCode);
        if (existing != null)
            return (false, "模板类型编码已存在", null);

        var entity = new SignFormTemplate
        {
            TemplateCode = request.TemplateCode,
            TemplateName = request.TemplateName,
            Category = request.Category,
            FieldsConfig = request.FieldsConfig,
            LayoutConfig = request.LayoutConfig,
            ErpReadConfig = request.ErpReadConfig,
            ErpWriteConfig = request.ErpWriteConfig,
            IsSystem = false,
            Version = 1,
            IsEnabled = true,
            CreatedAt = DateTime.UtcNow,
            UpdatedAt = DateTime.UtcNow
        };
        await _repo.AddAsync(entity);
        return (true, "模板创建成功", MapToDto(entity));
    }

    public async Task<(bool Success, string Message, SignFormTemplateDto? Data)> UpdateTemplateAsync(string typeCode, SignFormTemplateUpdateRequest request)
    {
        var existing = await _repo.GetByTemplateCodeAsync(typeCode);
        if (existing == null) return (false, "模板不存在", null);

        existing.TemplateName = request.TemplateName;
        existing.Category = request.Category;
        existing.FieldsConfig = request.FieldsConfig;
        existing.LayoutConfig = request.LayoutConfig;
        existing.LayoutHtml = request.LayoutHtml;
        existing.LayoutCss = request.LayoutCss;
        existing.ErpReadConfig = request.ErpReadConfig;
        existing.ErpWriteConfig = request.ErpWriteConfig;
        existing.IsEnabled = request.IsEnabled;
        existing.Version += 1;
        existing.UpdatedAt = DateTime.UtcNow;
        await _repo.UpdateAsync(existing);
        return (true, "模板更新成功", MapToDto(existing));
    }

    public async Task<(bool Success, string Message)> DeleteTemplateAsync(string typeCode)
    {
        var existing = await _repo.GetByTemplateCodeAsync(typeCode);
        if (existing == null) return (false, "模板不存在");
        if (existing.IsSystem) return (false, "系统预置模板不可删除");
        await _repo.DeleteAsync(typeCode);
        return (true, "模板已删除");
    }

    private static SignFormTemplateDto MapToDto(SignFormTemplate t) => new()
    {
        Id = t.Id, TemplateCode = t.TemplateCode, TemplateName = t.TemplateName, Category = t.Category,
        FieldsConfig = t.FieldsConfig, LayoutConfig = t.LayoutConfig,
        LayoutHtml = t.LayoutHtml, LayoutCss = t.LayoutCss,
        ErpReadConfig = t.ErpReadConfig, ErpWriteConfig = t.ErpWriteConfig,
        IsSystem = t.IsSystem, Version = t.Version, IsEnabled = t.IsEnabled, UpdatedAt = t.UpdatedAt
    };
}
