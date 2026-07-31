using System.ComponentModel.DataAnnotations;

namespace EAMS2026.Application.Common;

public class LoginRequest
{
    [Required(ErrorMessage = "用户名不能为空")]
    public string Username { get; set; } = string.Empty;
    [Required(ErrorMessage = "密码不能为空")]
    public string Password { get; set; } = string.Empty;
}

public class LoginResponse
{
    public string Token { get; set; } = string.Empty;
    public string Username { get; set; } = string.Empty;
    public string? EmployeeName { get; set; }
    public long UserId { get; set; }
    public List<string> Roles { get; set; } = new();
    public List<string> Permissions { get; set; } = new();
    public bool ForceChangePassword { get; set; }
}

public class PasswordChangeRequest
{
    [Required(AllowEmptyStrings = true, ErrorMessage = "旧密码不能为空")]
    public string OldPassword { get; set; } = string.Empty;
    [Required(ErrorMessage = "新密码不能为空")]
    [MinLength(3, ErrorMessage = "新密码长度不能少于3位")]
    public string NewPassword { get; set; } = string.Empty;
}