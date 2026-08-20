using EAMS2026.Application.Services.Oa;
using EAMS2026.Domain.DTOs.Oa;
using EAMS2026.Domain.Entities.Oa;
using EAMS2026.Domain.Interfaces.Repositories.Oa;
using EAMS2026.Domain.Interfaces.Repositories.System;
using FluentAssertions;
using Microsoft.VisualStudio.TestTools.UnitTesting;
using Moq;

namespace EAMS2026.Tests;

/// <summary>
/// 签呈联系人映射服务测试：新增校验、映射名称回退逻辑
/// </summary>
[TestClass]
public class SignFormContactMappingServiceTests
{
    private readonly Mock<ISignFormContactMappingRepository> _mappingRepo = new();
    private readonly Mock<IEmployeeRepository> _employeeRepo = new();

    private SignFormContactMappingService CreateService() =>
        new(_mappingRepo.Object, _employeeRepo.Object);

    [TestMethod]
    public async Task AddMappingAsync_既无员工也无名称_返回失败()
    {
        var svc = CreateService();
        var (success, message) = await svc.AddMappingAsync(new SignFormContactMappingCreateRequest
        { EmployeeId = 0, ManualName = "" });
        success.Should().BeFalse();
        message.Should().Contain("名称");
        _mappingRepo.Verify(r => r.AddAsync(It.IsAny<SignFormContactMapping>()), Times.Never);
    }

    [TestMethod]
    public async Task AddMappingAsync_指定员工_写入映射()
    {
        var svc = CreateService();
        var (success, _) = await svc.AddMappingAsync(new SignFormContactMappingCreateRequest
        { EmployeeId = 5, ContactType = "receiver", SortOrder = 1 });
        success.Should().BeTrue();
        _mappingRepo.Verify(r => r.AddAsync(It.Is<SignFormContactMapping>(m =>
            m.EmployeeId == 5 && m.ContactType == "receiver")), Times.Once);
    }

    [TestMethod]
    public async Task BuildDtos_员工匹配_使用员工姓名部门()
    {
        _mappingRepo.Setup(r => r.GetByTypeAsync("receiver")).ReturnsAsync(new List<SignFormContactMapping>
        {
            new SignFormContactMapping { Id = 1, EmployeeId = 5, ContactType = "receiver", DisplayName = "旧名" }
        });
        _employeeRepo.Setup(r => r.GetAllAsync()).ReturnsAsync(new[]
        {
            new Domain.Entities.System.Employee { Id = 5, Name = "张三", DepartmentName = "销售部" }
        });

        var svc = CreateService();
        var list = await svc.GetMappedContactsAsync("receiver");

        list.Should().ContainSingle();
        list[0].EmployeeName.Should().Be("张三");
        list[0].Department.Should().Be("销售部");
    }

    [TestMethod]
    public async Task BuildDtos_员工已删_回退显示名()
    {
        _mappingRepo.Setup(r => r.GetByTypeAsync("receiver")).ReturnsAsync(new List<SignFormContactMapping>
        {
            new SignFormContactMapping { Id = 2, EmployeeId = 99, DisplayName = "手动名", Department = "财务部" }
        });
        _employeeRepo.Setup(r => r.GetAllAsync()).ReturnsAsync(Array.Empty<Domain.Entities.System.Employee>());

        var svc = CreateService();
        var list = await svc.GetMappedContactsAsync("receiver");

        list.Should().ContainSingle();
        list[0].EmployeeName.Should().Be("手动名");
        list[0].Department.Should().Be("财务部");
    }

    [TestMethod]
    public async Task GetAvailableEmployeesAsync_部门为空_兜底为空串()
    {
        // Employee.Name 为非空 string（不可为 null），DepartmentName 可为 null → 兜底空串
        _employeeRepo.Setup(r => r.GetAllAsync()).ReturnsAsync(new[]
        {
            new Domain.Entities.System.Employee { Id = 7, Name = "测试员工", DepartmentName = null }
        });
        var svc = CreateService();
        var list = await svc.GetAvailableEmployeesAsync();
        list.Should().ContainSingle();
        list[0].Name.Should().Be("测试员工");
        list[0].DepartmentName.Should().Be("");
    }
}
