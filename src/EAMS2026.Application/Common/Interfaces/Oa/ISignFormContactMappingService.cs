using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;

namespace EAMS2026.Application.Common.Interfaces.Oa;

public interface ISignFormContactMappingService
{
    /// <summary>获取指定类型的联系人（含员工姓名/部门）</summary>
    Task<List<SignFormContactMappingDto>> GetMappedContactsAsync(string contactType);
    /// <summary>获取所有映射</summary>
    Task<List<SignFormContactMappingDto>> GetAllMappingsAsync();
    /// <summary>添加映射</summary>
    Task<(bool Success, string Message)> AddMappingAsync(SignFormContactMappingCreateRequest request);
    /// <summary>删除映射</summary>
    Task<(bool Success, string Message)> RemoveMappingAsync(long id);
    /// <summary>获取所有可选员工列表</summary>
    Task<List<EmployeeOptionDto>> GetAvailableEmployeesAsync();
}
