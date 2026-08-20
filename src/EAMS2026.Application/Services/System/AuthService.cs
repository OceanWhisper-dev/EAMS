using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using System.Collections.Concurrent;
using System.Text.Json;

namespace EAMS2026.Application.Services.System;

public class AuthService : IAuthService
{
    private readonly IUserRepository _userRepository;
    private readonly IRoleRepository _roleRepository;
    private readonly IPermissionRepository _permissionRepository;
    private readonly IEmployeeRepository _employeeRepository;
    private readonly IOperationLogRepository _logRepository;
    private readonly Common.Interfaces.IJwtService _jwtService;
    private readonly ILogger<AuthService> _logger;
    private readonly IHttpContextAccessor _httpContextAccessor;

    // ==================== S3 安全加固：登录失败限速锁定（防暴力破解）====================
    // 内存级失败计数：同一用户名连续失败 MaxLoginFailures 次后锁定 LoginLockDuration。
    // 注意：
    //   1) S3-回归修复：必须 static —— AuthService 注册为 Scoped（每请求新实例），
    //      若用实例字段则每次请求计数清零、限速形同虚设（曾因此失效，勿改回实例字段）。
    //   2) 进程重启后计数清零（单实例部署可接受；多实例需改用 Redis/DB 共享计数）。
    //   3) static 跨请求共享 → 单元测试需使用唯一用户名，避免用例间计数污染。
    private const int MaxLoginFailures = 5;
    private static readonly TimeSpan LoginLockDuration = TimeSpan.FromMinutes(15);
    // 登录失败字典容量上限：防止攻击者用大量随机用户名缓慢耗尽内存（DoS 防护）
    private const int MaxLoginAttemptEntries = 100_000;
    private static readonly ConcurrentDictionary<string, LoginAttemptState> _loginAttempts = new();

    private sealed class LoginAttemptState
    {
        public int FailCount { get; set; }
        public DateTime? LockedUntil { get; set; }
    }

    /// <summary>客户端 IP 与用户名组合的锁定键（双因子，防跨 IP 批量锁账号）</summary>
    private string BuildLockKey(string username)
    {
        var ip = _httpContextAccessor.HttpContext?.Connection.RemoteIpAddress?.ToString();
        return string.IsNullOrEmpty(ip) ? username : $"{ip}:{username}";
    }

    /// <summary>是否处于锁定状态（锁定期内直接拒绝登录）</summary>
    private bool IsLoginLocked(string username)
    {
        return _loginAttempts.TryGetValue(BuildLockKey(username), out var state)
            && state.LockedUntil is { } until && until > DateTime.UtcNow;
    }

    /// <summary>记录一次登录失败；达到阈值则锁定</summary>
    private void RecordLoginFailure(string username)
    {
        // 对不存在的用户名不写入锁定字典（防字典注入型内存耗尽；锁定只对真实账号有意义）
        if (string.IsNullOrWhiteSpace(username)) return;
        var key = BuildLockKey(username);
        lock (_loginAttempts)
        {
            // 容量保护：超过上限时清理已过期的条目；仍超则跳过记录（仅日志）
            if (_loginAttempts.Count >= MaxLoginAttemptEntries)
            {
                var expiredKeys = _loginAttempts
                    .Where(kv => kv.Value.LockedUntil == null
                        || kv.Value.LockedUntil <= DateTime.UtcNow)
                    .Select(kv => kv.Key)
                    .ToList();
                foreach (var k in expiredKeys) _loginAttempts.TryRemove(k, out _);
                if (_loginAttempts.Count >= MaxLoginAttemptEntries)
                {
                    _logger.LogWarning("[Login] 失败计数字典超上限 {Max}，跳过本次记录", MaxLoginAttemptEntries);
                    return;
                }
            }
        }
        var state = _loginAttempts.GetOrAdd(key, _ => new LoginAttemptState());
        // 锁定已过期 → 重置计数重新累计
        if (state.LockedUntil is { } until && until <= DateTime.UtcNow)
        {
            state.FailCount = 0;
            state.LockedUntil = null;
        }
        state.FailCount++;
        if (state.FailCount >= MaxLoginFailures)
            state.LockedUntil = DateTime.UtcNow.Add(LoginLockDuration);
    }

    /// <summary>登录成功清除失败计数</summary>
    private void RecordLoginSuccess(string username)
    {
        _loginAttempts.TryRemove(BuildLockKey(username), out _);
    }

    public AuthService(
        IUserRepository userRepository,
        IRoleRepository roleRepository,
        IPermissionRepository permissionRepository,
        IEmployeeRepository employeeRepository,
        IOperationLogRepository logRepository,
        Common.Interfaces.IJwtService jwtService,
        IHttpContextAccessor httpContextAccessor,
        ILogger<AuthService> logger)
    {
        _userRepository = userRepository;
        _roleRepository = roleRepository;
        _permissionRepository = permissionRepository;
        _employeeRepository = employeeRepository;
        _logRepository = logRepository;
        _jwtService = jwtService;
        _httpContextAccessor = httpContextAccessor;
        _logger = logger;
    }

    /// <summary>
    /// 用户登录验证。
    /// 流程：查用户 → 验密码 → 查角色权限 → 生成JWT Token。
    /// </summary>
    /// <param name="request">登录请求 {Username, Password}</param>
    /// <returns>登录成功返回Token和用户信息，失败返回null</returns>
    public async Task<Common.LoginResponse?> LoginAsync(Common.LoginRequest request)
    {
        // S3 安全加固：锁定期内直接拒绝（防暴力破解）
        if (IsLoginLocked(request.Username))
        {
            _logger.LogWarning("[Login] 用户 {Username} 处于登录失败锁定状态，拒绝登录", request.Username);
            return null;
        }

        var user = await _userRepository.GetByUsernameAsync(request.Username);
        if (user == null || !user.Status)
        {
            RecordLoginFailure(request.Username);
            return null;
        }

        if (user.ForceChangePassword)
        {
            // 强制修改密码状态：必须用管理员重置的临时密码登录（Critical 修复——
            // 原实现跳过密码校验导致任意非空密码可登录接管账号）
            if (string.IsNullOrEmpty(user.PasswordHash)
                || !BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
            {
                RecordLoginFailure(request.Username);
                return null;
            }
        }
        else if (string.IsNullOrEmpty(user.PasswordHash))
        {
            // 密码哈希为空：禁止登录（S2 安全加固，防止任意密码绕过认证）。
            // 需管理员通过「用户管理 → 重置密码」设置初始密码后登录。
            RecordLoginFailure(request.Username);
            return null;
        }
        else
        {
            // 正常情况：BCrypt验证密码
            if (!BCrypt.Net.BCrypt.Verify(request.Password, user.PasswordHash))
            {
                RecordLoginFailure(request.Username);
                return null;
            }
        }

        // 登录成功：清除失败计数
        RecordLoginSuccess(request.Username);

        // 更新最后登录时间
        await _userRepository.UpdateLastLoginAsync(user.Id);

        // 获取用户的角色编码列表
        var roles = await _userRepository.GetUserRolesAsync(user.Id);
        var roleNames = roles.Select(r => r.Code).ToList();

        // 获取用户的所有权限编码列表
        var permissions = await _permissionRepository.GetByUserIdAsync(user.Id);
        var permissionCodes = permissions.Select(p => p.Code).ToList();

        // 查询员工姓名（需在 GenerateToken 之前）
        string? employeeName = null;
        if (user.EmployeeId.HasValue)
        {
            var employee = await _employeeRepository.GetByIdAsync(user.EmployeeId.Value);
            employeeName = employee?.Name;
        }

        // 生成JWT Token，将角色、权限和员工姓名写入Claims
        var token = _jwtService.GenerateToken(user.Id, user.Username, employeeName, roleNames, permissionCodes);

        return new Common.LoginResponse
        {
            Token = token,
            Username = user.Username,
            EmployeeName = employeeName,
            UserId = user.Id,
            Roles = roleNames,
            Permissions = permissionCodes,
            ForceChangePassword = user.ForceChangePassword
        };
    }

    /// <summary>
    /// 修改登录密码。
    /// 正常情况需验证原密码；强制修改密码状态下无需验证原密码。
    /// </summary>
    /// <param name="userId">用户ID</param>
    /// <param name="oldPassword">原密码（强制修改状态下可忽略）</param>
    /// <param name="newPassword">新密码</param>
    /// <returns>操作结果</returns>
    public async Task<(bool Success, string Message)> ChangePasswordAsync(long userId, string oldPassword, string newPassword)
    {
        // S5 安全加固：新密码强度校验（最小 8 位且同时含字母与数字）
        if (string.IsNullOrEmpty(newPassword) || newPassword.Length < 8
            || !newPassword.Any(char.IsLetter) || !newPassword.Any(char.IsDigit))
        {
            return (false, "新密码长度不能少于8位，且必须同时包含字母和数字");
        }

        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
            return (false, "用户不存在");

        if (!user.ForceChangePassword)
        {
            if (!BCrypt.Net.BCrypt.Verify(oldPassword, user.PasswordHash))
                return (false, "原密码错误");
        }
        else
        {
            // 强制改密：oldPassword 必须是管理员重置的临时密码（Critical 修复，
            // 防止已登录的会话用任意旧密码通过改密接口绕过）
            if (string.IsNullOrEmpty(oldPassword)
                || !BCrypt.Net.BCrypt.Verify(oldPassword, user.PasswordHash))
                return (false, "原密码错误，请使用管理员重置的临时密码");
        }

        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(newPassword);
        user.ForceChangePassword = false;
        user.UpdatedBy = userId;
        await _userRepository.UpdateAsync(user);

        await _logRepository.AddAsync(new OperationLog
        {
            UserId = userId,
            Username = user.Username,
            OperationType = "ChangePassword",
            Module = "Profile",
            Description = "修改登录密码"
        });

        return (true, "密码修改成功");
    }

    /// <summary>
    /// 更新当前用户的个人信息（电话、邮箱、职位）。
    /// 同步更新关联的员工记录。
    /// </summary>
    /// <param name="userId">用户ID</param>
    /// <param name="phone">电话</param>
    /// <param name="email">邮箱</param>
    /// <param name="position">职位</param>
    /// <returns>操作结果</returns>
    public async Task<(bool Success, string Message)> UpdateProfileAsync(long userId, string? phone, string? email, string? position)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
            return (false, "用户不存在");

        // 如果用户关联了员工记录，读取旧值、更新员工信息（一次查询完成）
        object? oldValues = new { };
        if (user.EmployeeId.HasValue)
        {
            var employee = await _employeeRepository.GetByIdAsync(user.EmployeeId.Value);
            if (employee != null)
            {
                // 记录旧值（用于操作日志）
                oldValues = new { phone = employee.Phone, email = employee.Email, position = employee.Position };

                // 更新员工信息
                if (!string.IsNullOrEmpty(phone)) employee.Phone = phone;
                if (!string.IsNullOrEmpty(email)) employee.Email = email;
                if (!string.IsNullOrEmpty(position)) employee.Position = position;
                employee.UpdatedBy = userId;
                await _employeeRepository.UpdateAsync(employee);
            }
        }

        user.UpdatedBy = userId;
        await _userRepository.UpdateAsync(user);

        await _logRepository.AddAsync(new OperationLog
        {
            UserId = userId,
            Username = user.Username,
            OperationType = "Update",
            Module = "Profile",
            Description = "修改个人信息",
            OldValue = JsonSerializer.Serialize(oldValues),
            NewValue = JsonSerializer.Serialize(new { phone, email, position })
        });

        return (true, "个人信息更新成功");
    }

    /// <summary>
    /// 获取当前用户的完整个人资料，包括关联的员工信息。
    /// </summary>
    /// <param name="userId">用户ID</param>
    /// <returns>用户档案信息</returns>
    public async Task<(bool Success, string Message, object? Data)> GetProfileAsync(long userId)
    {
        var user = await _userRepository.GetWithRolesAsync(userId);
        if (user == null)
            return (false, "用户不存在", null);

        Employee? employee = null;
        if (user.EmployeeId.HasValue)
        {
            employee = await _employeeRepository.GetByIdAsync(user.EmployeeId.Value);
        }

        var profile = new
        {
            user.Id,
            user.Username,
            user.Status,
            user.LastLoginAt,
            user.ForceChangePassword,
            Roles = user.Roles,
            Employee = employee != null ? new
            {
                employee.Id,
                employee.EmployeeNo,
                employee.Name,
                employee.Gender,
                employee.Phone,
                employee.Email,
                employee.DepartmentId,
                employee.DepartmentName,
                employee.Position,
                employee.HireDate
            } : null
        };

        return (true, "获取成功", profile);
    }
}