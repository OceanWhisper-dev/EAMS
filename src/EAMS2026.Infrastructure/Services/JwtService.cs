using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;

namespace EAMS2026.Infrastructure.Services;

/// <summary>
/// JWT 认证令牌服务。
/// 负责生成和验证 JSON Web Token，将用户身份、角色和权限信息嵌入令牌中。
/// </summary>
public class JwtService : EAMS2026.Application.Common.Interfaces.IJwtService
{
    private readonly JwtSettings _settings;

    public JwtService(IOptions<JwtSettings> options)
    {
        _settings = options.Value;

        if (string.IsNullOrEmpty(_settings.SecretKey))
        {
            throw new InvalidOperationException("JWT SecretKey 未在配置文件中设置，请检查 appsettings.json");
        }
        if (_settings.SecretKey.Length < 32)
        {
            throw new InvalidOperationException("JWT SecretKey 至少需要 32 个字符以确保 HMAC-SHA256 签名强度");
        }
    }

    /// <summary>
    /// 生成 JWT Token。
    /// 包含以下 Claims：
    /// - nameidentifier: 用户ID
    /// - name: 用户名
    /// - role: 角色编码（可多个）
    /// - permission: 权限编码（可多个）
    /// </summary>
    /// <param name="userId">用户ID</param>
    /// <param name="username">用户名</param>
    /// <param name="roles">角色编码列表</param>
    /// <param name="permissions">权限编码列表</param>
    /// <returns>JWT Token字符串</returns>
    public string GenerateToken(long userId, string username, string? employeeName, IEnumerable<string> roles, IEnumerable<string> permissions)
    {
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_settings.SecretKey));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        // 构建 Claims 集合
        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, userId.ToString()),
            new(ClaimTypes.Name, username),
            new("employee_name", employeeName ?? username),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()), // JWT唯一ID，防止重放
            new(JwtRegisteredClaimNames.Iat, DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString()) // 签发时间
        };

        // 为每个角色添加一个 claim
        foreach (var role in roles)
        {
            claims.Add(new Claim(ClaimTypes.Role, role));
        }

        // 为每个权限添加一个 claim
        foreach (var permission in permissions)
        {
            claims.Add(new Claim("permission", permission));
        }

        var token = new JwtSecurityToken(
            issuer: _settings.Issuer,
            audience: _settings.Audience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(_settings.ExpirationMinutes),
            signingCredentials: credentials
        );

        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    /// <summary>
    /// 验证 JWT Token 并返回 ClaimsPrincipal。
    /// 用于需要手动验证 Token 的场景（如 WebSocket 连接）。
    /// </summary>
    /// <param name="token">JWT Token字符串</param>
    /// <returns>验证成功返回 ClaimsPrincipal，失败返回 null</returns>
    public ClaimsPrincipal? ValidateToken(string token)
    {
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_settings.SecretKey));

        var tokenHandler = new JwtSecurityTokenHandler();
        try
        {
            var principal = tokenHandler.ValidateToken(token, new TokenValidationParameters
            {
                ValidateIssuerSigningKey = true,
                IssuerSigningKey = key,
                ValidateIssuer = true,
                ValidIssuer = _settings.Issuer,
                ValidateAudience = true,
                ValidAudience = _settings.Audience,
                ValidateLifetime = true,       // 验证令牌是否过期
                ClockSkew = TimeSpan.Zero      // 不允许时钟偏差
            }, out _);

            return principal;
        }
        catch
        {
            return null;
        }
    }
}