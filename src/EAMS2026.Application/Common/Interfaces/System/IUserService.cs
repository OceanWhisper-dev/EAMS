using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Entities.System;

namespace EAMS2026.Application.Common.Interfaces.System;

public interface IUserService
{
    Task<IEnumerable<User>> GetAllAsync();
    Task<PagedResult<User>> GetPagedAsync(int page = 1, int pageSize = 10, string? keyword = null);
    Task<User?> GetByIdAsync(long id);
    Task<User?> GetByUsernameAsync(string username);
    /// <summary>创建用户（白名单 DTO，客户端入口）</summary>
    Task<(bool Success, string Message, long Data)> CreateAsync(UserCreateRequest request, long operatorId);
    /// <summary>更新用户（白名单 DTO，不含密码字段；改密码请走 ResetPassword/ChangePassword）</summary>
    Task<(bool Success, string Message)> UpdateAsync(UserUpdateRequest request, long operatorId);
    /// <summary>创建用户（实体版，仅供内部导入流程使用，勿暴露给客户端）</summary>
    Task<(bool Success, string Message, long Data)> CreateAsync(User user, long operatorId);
    /// <summary>更新用户（实体版，仅供内部导入流程使用，勿暴露给客户端）</summary>
    Task<(bool Success, string Message)> UpdateAsync(User user, long operatorId);
    Task<(bool Success, string Message)> DeleteAsync(long id, long operatorId);
    Task<(bool Success, string Message)> AssignRolesAsync(long userId, IEnumerable<long> roleIds, long operatorId);
    Task<(bool Success, string Message, string? TempPassword)> ResetPasswordAsync(long userId, long operatorId);
    Task<IEnumerable<User>> GetDeletedAsync();
    Task<(bool Success, string Message)> HardDeleteAsync(long id, long operatorId);
}