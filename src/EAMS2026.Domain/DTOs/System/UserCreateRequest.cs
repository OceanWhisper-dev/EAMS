using System.ComponentModel.DataAnnotations;

namespace EAMS2026.Domain.DTOs.System;

/// <summary>
/// 创建用户请求（白名单 DTO）。
/// 仅允许客户端设置以下字段，防止通过全实体绑定篡改 Id/IsDeleted/审计字段等。
/// 注意：PasswordHash 字段名沿用 User 实体（与前端提交字段保持一致），
/// 实际承载的是客户端传入的明文密码，由 Service 层 BCrypt 加密后入库。
/// </summary>
public class UserCreateRequest
{
    [Required(ErrorMessage = "用户名不能为空")]
    public string Username { get; set; } = string.Empty;

    [Required(ErrorMessage = "密码不能为空")]
    [MinLength(3, ErrorMessage = "密码至少 3 位")]
    public string PasswordHash { get; set; } = string.Empty;

    public long? EmployeeId { get; set; }

    public bool Status { get; set; } = true;
}
