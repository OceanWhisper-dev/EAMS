using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;

namespace EAMS2026.Application.Services.Oa;

public class SignFormContactMappingService : ISignFormContactMappingService
{
    private readonly ISignFormContactMappingRepository _mappingRepo;
    private readonly IEmployeeRepository _employeeRepo;

    public SignFormContactMappingService(
        ISignFormContactMappingRepository mappingRepo,
        IEmployeeRepository employeeRepo)
    {
        _mappingRepo = mappingRepo;
        _employeeRepo = employeeRepo;
    }

    public async Task<List<SignFormContactMappingDto>> GetMappedContactsAsync(string contactType)
    {
        try
        {
            var mappings = await _mappingRepo.GetByTypeAsync(contactType);
            return await BuildDtos(mappings);
        }
        catch
        {
            return new List<SignFormContactMappingDto>();
        }
    }

    public async Task<List<SignFormContactMappingDto>> GetAllMappingsAsync()
    {
        try
        {
            var mappings = await _mappingRepo.GetAllAsync();
            return await BuildDtos(mappings);
        }
        catch
        {
            return new List<SignFormContactMappingDto>();
        }
    }

    public async Task<(bool Success, string Message)> AddMappingAsync(SignFormContactMappingCreateRequest request)
    {
        var entity = new SignFormContactMapping
        {
            EmployeeId = request.EmployeeId,
            ContactType = request.ContactType,
            SortOrder = request.SortOrder,
            DisplayName = request.ManualName ?? "",
            Department = request.ManualDept ?? "",
            CreatedAt = DateTime.UtcNow
        };
        // 手动条目或未指定员工时使用 display_name
        if (request.EmployeeId <= 0 && string.IsNullOrEmpty(request.ManualName))
            return (false, "请填写名称或选择员工");
        await _mappingRepo.AddAsync(entity);
        return (true, "已添加");
    }

    public async Task<(bool Success, string Message)> RemoveMappingAsync(long id)
    {
        await _mappingRepo.DeleteAsync(id);
        return (true, "映射已移除");
    }

    public async Task<List<EmployeeOptionDto>> GetAvailableEmployeesAsync()
    {
        try
        {
            var employees = await _employeeRepo.GetAllAsync();

            return (employees ?? Enumerable.Empty<Domain.Entities.System.Employee>())
                .Where(e => e != null)
                .Select(e => new EmployeeOptionDto
                {
                    Id = e.Id,
                    Name = e.Name ?? $"[ID:{e.Id}]",
                    DepartmentName = e.DepartmentName ?? "",
                    DepartmentId = e.DepartmentId
                }).ToList();
        }
        catch
        {
            return new List<EmployeeOptionDto>();
        }
    }

    private async Task<List<SignFormContactMappingDto>> BuildDtos(List<SignFormContactMapping> mappings)
    {
        if (mappings == null || !mappings.Any()) return new List<SignFormContactMappingDto>();

        try
        {
            var employeeIds = mappings.Select(m => m.EmployeeId).Distinct().ToList();
            var allEmployees = await _employeeRepo.GetAllAsync();
            var employees = (allEmployees ?? Enumerable.Empty<Domain.Entities.System.Employee>())
                .Where(e => e != null && employeeIds.Contains(e.Id))
                .ToDictionary(e => e.Id);

            return mappings.Select(m =>
            {
                employees.TryGetValue(m.EmployeeId, out var emp);
                return new SignFormContactMappingDto
                {
                    Id = m.Id,
                    EmployeeId = m.EmployeeId,
                    EmployeeName = emp?.Name ?? (!string.IsNullOrEmpty(m.DisplayName) ? m.DisplayName : $"[ID:{m.EmployeeId}]"),
                    Department = emp?.DepartmentName ?? m.Department,
                    ContactType = m.ContactType,
                    SortOrder = m.SortOrder
                };
            }).ToList();
        }
        catch
        {
            return new List<SignFormContactMappingDto>();
        }
    }
}
