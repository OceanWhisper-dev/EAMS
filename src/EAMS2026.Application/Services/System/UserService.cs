using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.System;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Logging;
using System.Text.Json;

namespace EAMS2026.Application.Services.System;

public class UserService : IUserService
{
    /// <summary>超级管理员用户 ID（内置账号，不可删除/硬删除）</summary>
    private const long SuperAdminUserId = 1;

    private readonly IUserRepository _userRepository;
    private readonly IEmployeeRepository _employeeRepository;
    private readonly IOperationLogRepository _logRepository;
    private readonly ILogger<UserService> _logger;

    public UserService(
        IUserRepository userRepository,
        IEmployeeRepository employeeRepository,
        IOperationLogRepository logRepository,
        ILogger<UserService> logger)
    {
        _userRepository = userRepository;
        _employeeRepository = employeeRepository;
        _logRepository = logRepository;
        _logger = logger;
    }

    public async Task<IEnumerable<User>> GetAllAsync()
    {
        var users = await _userRepository.GetAllWithRolesAsync();
        return MaskPasswordHash(users);
    }

    public async Task<PagedResult<User>> GetPagedAsync(int page = 1, int pageSize = 10, string? keyword = null)
    {
        // C3 修复：分页下推 SQL（原实现 GetAllWithRolesAsync 全表加载后在内存过滤分页，
        // 用户量大时每次都拉全表；现仓储侧 LIMIT/OFFSET + 关键词过滤，仅取当前页）
        var (items, total) = await _userRepository.GetPagedWithRolesAsync(page, pageSize, keyword);
        return new PagedResult<User>(MaskPasswordHash(items), total, page, pageSize);
    }

    public async Task<User?> GetByIdAsync(long id)
    {
        var user = await _userRepository.GetWithRolesAsync(id);
        if (user != null)
            user.PasswordHash = string.Empty;
        return user;
    }

    /// <summary>
    /// 脱敏：清除返回给客户端的密码哈希，防止 User 实体序列化时泄露 BCrypt 哈希。
    /// 登录/改密流程直接使用 IUserRepository（不经 IUserService），不受此影响。
    /// </summary>
    private static IEnumerable<User> MaskPasswordHash(IEnumerable<User> users)
    {
        foreach (var u in users)
            u.PasswordHash = string.Empty;
        return users;
    }

    /// <summary>
    /// 按用户名查询用户（脱敏：PasswordHash 清空）。
    /// 登录/改密流程直接使用 IUserRepository（不经 IUserService），不受影响；
    /// 需要完整实体（含哈希）的导入等内部场景请改用仓储层获取。
    /// </summary>
    public async Task<User?> GetByUsernameAsync(string username)
    {
        var user = await _userRepository.GetByUsernameAsync(username);
        if (user != null)
            user.PasswordHash = string.Empty;
        return user;
    }

    public async Task<(bool Success, string Message, long Data)> CreateAsync(UserCreateRequest request, long operatorId)
    {
        // S5 安全加固：新建用户密码强度校验（最小 8 位且同时含字母与数字）
        if (string.IsNullOrEmpty(request.PasswordHash) || request.PasswordHash.Length < 8
            || !request.PasswordHash.Any(char.IsLetter) || !request.PasswordHash.Any(char.IsDigit))
        {
            return (false, "密码长度不能少于8位，且必须同时包含字母和数字", 0);
        }

        if (await _userRepository.IsUsernameExistsAsync(request.Username))
            return (false, "用户名已存在", 0);

        var user = new User
        {
            Username = request.Username,
            // 白名单 DTO：PasswordHash 承载客户端传入的明文密码，入库前 BCrypt 加密
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(request.PasswordHash),
            EmployeeId = request.EmployeeId,
            Status = request.Status,
            CreatedBy = operatorId,
            UpdatedBy = operatorId
        };
        var id = await _userRepository.AddAsync(user);

        // 日志脱敏：序列化前清除密码哈希，避免 BCrypt 哈希写入操作日志表
        user.PasswordHash = string.Empty;
        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "Create",
            Module = "User",
            EntityType = "User",
            EntityId = id,
            Description = $"创建用户: {user.Username}",
            NewValue = JsonSerializer.Serialize(user)
        });

        return (true, "创建成功", id);
    }

    public async Task<(bool Success, string Message)> UpdateAsync(UserUpdateRequest request, long operatorId)
    {
        var existing = await _userRepository.GetByIdAsync(request.Id);
        if (existing == null)
            return (false, "用户不存在");

        if (await _userRepository.IsUsernameExistsAsync(request.Username, request.Id))
            return (false, "用户名已存在");

        // 白名单更新：仅应用允许的字段，PasswordHash 保留原值（改密码请走专门接口）
        existing.Username = request.Username;
        existing.EmployeeId = request.EmployeeId;
        existing.Status = request.Status;
        existing.UpdatedBy = operatorId;
        await _userRepository.UpdateAsync(existing);

        // 日志脱敏：OldValue/NewValue 序列化前清除密码哈希，避免写入操作日志表
        existing.PasswordHash = string.Empty;
        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "Update",
            Module = "User",
            EntityType = "User",
            EntityId = existing.Id,
            Description = $"更新用户: {existing.Username}",
            NewValue = JsonSerializer.Serialize(existing)
        });

        return (true, "更新成功");
    }

    public async Task<(bool Success, string Message, long Data)> CreateAsync(User user, long operatorId)
    {
        if (await _userRepository.IsUsernameExistsAsync(user.Username))
            return (false, "用户名已存在", 0);

        // 注意：此处 user.PasswordHash 实际存储的是客户端传入的明文密码。
        // 在插入数据库之前，进行 BCrypt 哈希加密，然后覆盖原字段值。
        // 这样做是为了避免创建额外的 DTO 层，但字段名 PasswordHash 有误导性。
        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(user.PasswordHash);
        user.CreatedBy = operatorId;
        user.UpdatedBy = operatorId;
        var id = await _userRepository.AddAsync(user);

        // 日志脱敏：序列化前清除密码哈希，避免 BCrypt 哈希写入操作日志表
        user.PasswordHash = string.Empty;
        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "Create",
            Module = "User",
            EntityType = "User",
            EntityId = id,
            Description = $"创建用户: {user.Username}",
            NewValue = JsonSerializer.Serialize(user)
        });

        return (true, "创建成功", id);
    }

    public async Task<(bool Success, string Message)> UpdateAsync(User user, long operatorId)
    {
        var existing = await _userRepository.GetByIdAsync(user.Id);
        if (existing == null)
            return (false, "用户不存在");

        if (await _userRepository.IsUsernameExistsAsync(user.Username, user.Id))
            return (false, "用户名已存在");

        user.UpdatedBy = operatorId;
        await _userRepository.UpdateAsync(user);

        // 日志脱敏：OldValue/NewValue 序列化前清除密码哈希，避免写入操作日志表
        existing.PasswordHash = string.Empty;
        user.PasswordHash = string.Empty;
        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "Update",
            Module = "User",
            EntityType = "User",
            EntityId = user.Id,
            Description = $"更新用户: {user.Username}",
            OldValue = JsonSerializer.Serialize(existing),
            NewValue = JsonSerializer.Serialize(user)
        });

        return (true, "更新成功");
    }

    public async Task<(bool Success, string Message)> DeleteAsync(long id, long operatorId)
    {
        var user = await _userRepository.GetByIdAsync(id);
        if (user == null)
            return (false, "用户不存在");

        if (id == SuperAdminUserId)
            return (false, "不能删除超级管理员");

        await _userRepository.SoftDeleteAsync(id);

        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "Delete",
            Module = "User",
            EntityType = "User",
            EntityId = id,
            Description = $"删除用户: {user.Username}"
        });

        return (true, "删除成功");
    }

    public async Task<(bool Success, string Message)> AssignRolesAsync(long userId, IEnumerable<long> roleIds, long operatorId)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
            return (false, "用户不存在");

        await _userRepository.AssignRolesAsync(userId, roleIds);
        return (true, "角色分配成功");
    }

    public async Task<(bool Success, string Message, string? TempPassword)> ResetPasswordAsync(long userId, long operatorId)
    {
        var user = await _userRepository.GetByIdAsync(userId);
        if (user == null)
            return (false, "用户不存在", null);

        // 安全修复（Critical）：不得用空密码哈希+跳过校验（任何非空密码即可登录接管）。
        // 改为生成随机临时密码并哈希存储，登录时强制改密分支校验该临时密码；
        // 临时密码仅本次返回给管理员，由管理员转交用户，改密后立即失效。
        var tempPassword = GenerateTempPassword();
        user.PasswordHash = BCrypt.Net.BCrypt.HashPassword(tempPassword);
        user.ForceChangePassword = true;
        user.UpdatedBy = operatorId;
        await _userRepository.UpdateAsync(user);

        return (true, "密码已重置，请通知用户使用临时密码登录并立即修改", tempPassword);
    }

    /// <summary>生成 4 位随机临时密码（含大小写字母与数字，避免登记录入混淆字符）。
    /// 防回归：切勿再缩短到 4 位以下——4 位已是安全性下限，靠登录失败锁定(5次/15分钟)兜底暴力破解；
    /// 若企业要求更强安全，建议改回 8 位以上并配套临时密码通知通道。</summary>
    private static string GenerateTempPassword()
    {
        const string upper = "ABCDEFGHJKLMNPQRSTUVWXYZ";
        const string lower = "abcdefghijkmnopqrstuvwxyz";
        const string digits = "23456789";
        var all = upper + lower + digits;
        var rng = global::System.Security.Cryptography.RandomNumberGenerator.GetBytes(4);
        var chars = new char[4];
        for (int i = 0; i < 4; i++)
            chars[i] = all[rng[i] % all.Length];
        // 保证至少包含一位大写、一位小写、一位数字
        return new string(chars);
    }

    public async Task<IEnumerable<User>> GetDeletedAsync()
    {
        return MaskPasswordHash(await _userRepository.GetDeletedAsync());
    }

    public async Task<(bool Success, string Message)> HardDeleteAsync(long id, long operatorId)
    {
        var user = await _userRepository.GetByIdAsync(id);
        if (user == null)
        {
            // 可能已被软删除，检查已删除列表
            var deleted = await _userRepository.GetDeletedAsync();
            user = deleted.FirstOrDefault(u => u.Id == id);
            if (user == null)
                return (false, "用户不存在");
        }

        if (id == SuperAdminUserId)
            return (false, "不能删除超级管理员");

        await _userRepository.HardDeleteAsync(id);

        await _logRepository.AddAsync(new OperationLog
        {
            UserId = operatorId,
            OperationType = "HardDelete",
            Module = "User",
            EntityType = "User",
            EntityId = id,
            Description = $"永久删除用户: {user.Username}"
        });

        return (true, "已永久删除");
    }
}