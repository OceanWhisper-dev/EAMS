using EAMS2026.Application.Common.Interfaces.System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

/// <summary>
/// 当前用户菜单控制器（动态菜单）
/// 仅要求登录即可访问，返回按用户权限过滤后的 type=menu 菜单树
/// R3 修复：路由由 api/permission/my-menu 改为独立的 api/my-menu，
/// 避免与 PermissionController 的 api/permission 前缀重叠/歧义
/// </summary>
[Route("api/my-menu")]
[Authorize]
[ApiController]
public class MyMenuController : BaseController
{
    private readonly IPermissionService _permissionService;

    public MyMenuController(IPermissionService permissionService)
    {
        _permissionService = permissionService;
    }

    /// <summary>获取当前用户可见的动态菜单树（super_admin 返回全部，其他用户按权限过滤）</summary>
    [HttpGet]
    public async Task<IActionResult> GetMyMenu()
    {
        var isAdmin = User.IsInRole("super_admin");
        var menu = await _permissionService.GetMyMenuAsync(GetUserId(), isAdmin);
        return Success(menu);
    }
}
