using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Oa;

namespace EAMS2026.Application.Common.Interfaces.Oa;

public interface ISignFormService
{
    Task<PagedResult<SignFormListItemDto>> QueryListAsync(SignFormListQuery query, long? userId = null);
    Task<SignFormDetailDto?> GetDetailAsync(long id);
    Task<(bool Success, string Message, SignFormDetailDto? Data)> CreateAsync(SignFormCreateRequest request, long userId, string userName);
    Task<(bool Success, string Message)> UpdateAsync(long id, SignFormUpdateRequest request, long userId, string userName);
    Task<(bool Success, string Message)> DeleteAsync(long id, long userId);

    // 审批流程
    Task<(bool Success, string Message)> SubmitAsync(long id, long userId, string userName);
    Task<(bool Success, string Message)> ApproveAsync(long id, SignFormApproveRequest request, long userId, string userName);
    Task<(bool Success, string Message)> RejectAsync(long id, SignFormApproveRequest request, long userId, string userName);
    Task<(bool Success, string Message)> WithdrawAsync(long id, long userId, string userName);
    Task<(bool Success, string Message)> EnterPaperResultAsync(long id, SignFormApproveRequest request, long userId, string userName);
}
