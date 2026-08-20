using System.ComponentModel.DataAnnotations;

namespace EAMS2026.Domain.DTOs.System;

/// <summary>
/// 更新用户请求（白名单 DTO）。
/// 不含 PasswordHash 字段：Update 接口不允许修改密码（请走 reset-password / change-password 专门接口），
/// 防止客户端提交 passwordHash 覆盖任意用户密码哈希（账号接管）。
/// </summary>
public class UserUpdateRequest
{
    [Required(ErrorMessage = "用户ID不能为空")]
    public long Id { get; set; }

    [Required(ErrorMessage = "用户名不能为空")]
    public string Username { get; set; } = string.Empty;

    public long? EmployeeId { get; set; }

    public bool Status { get; set; } = true;
}
