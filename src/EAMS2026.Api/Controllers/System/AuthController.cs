using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

[ApiController]
[Produces("application/json")]
[ProducesResponseType(200)]
[ProducesResponseType(400)]
[ProducesResponseType(401)]
[ProducesResponseType(500)]
[Route("api/auth")]
// A-NOAUTH 修复：类级显式要求登录（仅 Login 用 [AllowAnonymous] 豁免）。
// 此前类级无 [Authorize]，profile/change-password/update 依赖 GetUserId() 抛异常隐式拒绝——
// 功能安全但未来新增方法若忘记调用 GetUserId() 将匿名暴露；显式声明后 Swagger 也正确显示锁图标。
[Authorize]
public class AuthController : BaseController
{
    private readonly IAuthService _authService;
    private readonly IConfiguration _configuration;

    public AuthController(IAuthService authService, IConfiguration configuration)
    {
        _authService = authService;
        _configuration = configuration;
    }

    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        var result = await _authService.LoginAsync(request);
        if (result == null)
            return Unauthorized(new { success = false, message = "用户名或密码错误" });

        // 政采静态站（/gpo）在新标签页打开，顶层导航只携带 Cookie 不携带 Authorization Header，
        // 因此登录成功后同步种 HttpOnly Cookie，供 JWT 认证回退读取
        // P2-COOKIE 修复：JwtSettings 实际绑定 Jwt:ExpirationMinutes（默认 480=8h）签发 token；
        // 原读 Jwt:ExpireMinutes（appsettings 1440=24h）导致 cookie 24h 内后 16h 携带已过期 token
        // → /gpo 静态站 cookie 访问 401。现统一读 ExpirationMinutes，cookie 与 token 过期一致。
        var expireMinutes = int.TryParse(_configuration["Jwt:ExpirationMinutes"], out var exp) ? exp : 480;
        Response.Cookies.Append("eams_token", result.Token, new CookieOptions
        {
            HttpOnly = true,
            // P2-COOKIE v2 修复：Secure 跟随请求协议——硬编码 true 在 HTTP 部署（如内网 192.168.101.32）
            // 下浏览器不会发送该 cookie → 政采 /gpo 新标签页无 eams_token → API 401 "HTTP ERROR 401"；
            // HTTPS 部署仍置 Secure 防中间人窃取。
            Secure = Request.IsHttps,
            SameSite = SameSiteMode.Lax, // Lax：新标签页顶层导航可携带，同时避免跨站携带
            Path = "/",
            Expires = DateTimeOffset.UtcNow.AddMinutes(expireMinutes) // 与 JWT 过期时间对齐
        });

        return Success(result, "登录成功");
    }

    [HttpGet("profile")]
    public async Task<IActionResult> GetProfile()
    {
        return await ExecuteAsync(() => _authService.GetProfileAsync(GetUserId()));
    }

    [HttpPost("change-password")]
    public async Task<IActionResult> ChangePassword([FromBody] PasswordChangeRequest request)
    {
        return await ExecuteAsync(() => _authService.ChangePasswordAsync(GetUserId(), request.OldPassword, request.NewPassword));
    }

    [HttpPut("profile")]
    public async Task<IActionResult> UpdateProfile([FromBody] ProfileUpdateRequest request)
    {
        return await ExecuteAsync(() => _authService.UpdateProfileAsync(GetUserId(), request.Phone, request.Email, request.Position));
    }
}

public record ProfileUpdateRequest(string? Phone, string? Email, string? Position);