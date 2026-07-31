using EAMS2026.Domain.DTOs.Oa;

namespace EAMS2026.Application.Common.Interfaces.Oa;

public interface IOaPrintService
{
    Task<List<OaPrintTemplateDto>> GetTemplatesAsync(string formTypeCode);
    Task<OaPrintTemplateDto?> GetDefaultTemplateAsync(string formTypeCode);
    Task<(bool Success, string Message)> CreateTemplateAsync(OaPrintTemplateCreateRequest request);
    Task<(bool Success, string Message)> UpdateTemplateAsync(long id, OaPrintTemplateUpdateRequest request);
    Task<(bool Success, string Message)> DeleteTemplateAsync(long id);
    Task<string> RenderPreviewAsync(long printTemplateId, long signFormId);
    Task<(bool Success, string Message)> LogPrintAsync(long signFormId, long printTemplateId, long userId, string userName);
    Task<List<OaPrintLogDto>> GetPrintLogsAsync(long signFormId);
}
