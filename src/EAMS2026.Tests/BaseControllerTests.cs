using System.Security.Claims;
using EAMS2026.Api.Controllers;
using FluentAssertions;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.VisualStudio.TestTools.UnitTesting;

namespace EAMS2026.Tests;

/// <summary>
/// 基础控制器测试：JWT Claims 身份提取、统一响应包装（Success/Fail）
/// </summary>
[TestClass]
public class BaseControllerTests
{
    private class TestController : BaseController
    {
        // BaseController 成员为 protected，测试需通过派生类公开包装访问
        public long PubGetUserId() => GetUserId();
        public string PubGetUsername() => GetUsername();
        public string PubGetEmployeeName() => GetEmployeeName();
        public IActionResult PubSuccess(object? data, string message) => Success(data, message);
        public IActionResult PubFail(string message) => Fail(message);
    }

    private static TestController CreateController(params Claim[] claims)
    {
        var controller = new TestController();
        controller.ControllerContext = new ControllerContext
        {
            HttpContext = new DefaultHttpContext
            {
                User = new ClaimsPrincipal(new ClaimsIdentity(claims, "test"))
            }
        };
        return controller;
    }

    // ===== GetUserId =====

    [TestMethod]
    public void GetUserId_有效Claim_返回ID()
    {
        var ctrl = CreateController(new Claim(ClaimTypes.NameIdentifier, "42"));
        ctrl.PubGetUserId().Should().Be(42);
    }

    [TestMethod]
    public void GetUserId_无Claim_抛未授权异常()
    {
        var ctrl = CreateController();
        var act = () => ctrl.PubGetUserId();
        act.Should().Throw<UnauthorizedAccessException>();
    }

    [TestMethod]
    public void GetUserId_非法数字_抛未授权异常()
    {
        var ctrl = CreateController(new Claim(ClaimTypes.NameIdentifier, "not-a-number"));
        var act = () => ctrl.PubGetUserId();
        act.Should().Throw<UnauthorizedAccessException>();
    }

    // ===== GetUsername =====

    [TestMethod]
    public void GetUsername_有效_返回用户名()
    {
        var ctrl = CreateController(new Claim(ClaimTypes.Name, "zhangsan"));
        ctrl.PubGetUsername().Should().Be("zhangsan");
    }

    [TestMethod]
    public void GetUsername_无Claim_抛未授权异常()
    {
        var ctrl = CreateController();
        var act = () => ctrl.PubGetUsername();
        act.Should().Throw<UnauthorizedAccessException>();
    }

    // ===== GetEmployeeName =====

    [TestMethod]
    public void GetEmployeeName_有员工姓名_返回员工姓名()
    {
        var ctrl = CreateController(
            new Claim(ClaimTypes.Name, "zhangsan"),
            new Claim("employee_name", "张三"));
        ctrl.PubGetEmployeeName().Should().Be("张三");
    }

    [TestMethod]
    public void GetEmployeeName_无员工姓名_回退用户名()
    {
        var ctrl = CreateController(new Claim(ClaimTypes.Name, "zhangsan"));
        ctrl.PubGetEmployeeName().Should().Be("zhangsan");
    }

    // ===== 响应包装 =====

    [TestMethod]
    public void Success_带数据_返回Ok且success为true()
    {
        var ctrl = CreateController();
        var result = ctrl.PubSuccess(new { id = 1 }, "成功") as OkObjectResult;

        result.Should().NotBeNull();
        result!.StatusCode.Should().Be(200);
        // 匿名类型无法用 dynamic 绑定，改用反射读取属性
        var value = result.Value!;
        var valueType = value.GetType();
        ((bool)valueType.GetProperty("success")!.GetValue(value)!).Should().BeTrue();
        ((string)valueType.GetProperty("message")!.GetValue(value)!).Should().Be("成功");
        var data = valueType.GetProperty("data")!.GetValue(value)!;
        ((int)data.GetType().GetProperty("id")!.GetValue(data)!).Should().Be(1);
    }

    [TestMethod]
    public void Fail_返回BadRequest且success为false()
    {
        var ctrl = CreateController();
        var result = ctrl.PubFail("参数错误") as BadRequestObjectResult;

        result.Should().NotBeNull();
        result!.StatusCode.Should().Be(400);
        var value = result.Value!;
        var valueType = value.GetType();
        ((bool)valueType.GetProperty("success")!.GetValue(value)!).Should().BeFalse();
        ((string)valueType.GetProperty("message")!.GetValue(value)!).Should().Be("参数错误");
    }
}
