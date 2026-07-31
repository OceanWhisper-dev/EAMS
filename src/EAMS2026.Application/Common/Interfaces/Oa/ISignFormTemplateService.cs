using EAMS2026.Domain.DTOs.Oa;

namespace EAMS2026.Application.Common.Interfaces.Oa;

public interface ISignFormTemplateService
{
    Task<List<SignFormTemplateDto>> GetEnabledTemplatesAsync();
    Task<SignFormTemplateDto?> GetTemplateAsync(string templateCode);
    Task<(bool Success, string Message, SignFormTemplateDto? Data)> CreateTemplateAsync(SignFormTemplateCreateRequest request);
    Task<(bool Success, string Message, SignFormTemplateDto? Data)> UpdateTemplateAsync(string templateCode, SignFormTemplateUpdateRequest request);
    Task<(bool Success, string Message)> DeleteTemplateAsync(string templateCode);
}
