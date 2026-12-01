using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Enums;
using EAMS2026.Domain.Interfaces.Repositories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.System;

/// <summary>
/// 通知/告警控制器（P4 通知列表 + P5 可视化筛选）。
/// 实时推送走 /hubs/notify（SignalR），页面内提醒不承担送达责任。
/// 可见范围：按数据权限模块 "notify" 解析——未配置规则时默认仅本人（SELF）；
/// 主管在"数据权限管理"给 notify 模块配置部门/全部规则后可见管辖范围。
/// </summary>
[ApiController]
[Route("api/notify/events")]
[Authorize] // 登录即可：可见内容由数据权限逐用户过滤
public class NotifyController : BaseController
{
    private readonly INotifyEventQueryRepository _repo;
    private readonly IDataPermissionContext _dataPermission;
    private readonly IConfiguration _configuration;

    public NotifyController(INotifyEventQueryRepository repo, IDataPermissionContext dataPermission,
        IConfiguration configuration)
    {
        _repo = repo;
        _dataPermission = dataPermission;
        _configuration = configuration;
    }

    /// <summary>分页查询通知事件（功能/类型/送达状态/来电号码/单据号筛选 + 数据权限可见范围）</summary>
    [HttpGet]
    public async Task<IActionResult> Query(
        [FromQuery] string? type,
        [FromQuery] string? status,
        [FromQuery] string? phone,
        [FromQuery] string? billCode,
        [FromQuery] string? feature,
        [FromQuery] int page = 1,
        [FromQuery] int pageSize = 20)
    {
        // 可见范围：数据权限模块 "notify"（未配置规则 → SELF 仅本人；DENY → 空）
        IReadOnlyList<string>? visibleCodes = null;
        var userId = GetUserId();
        if (userId > 0)
        {
            var dp = await _dataPermission.ResolveAsync(userId, "notify");
            if (dp.IsDenied)
                return Success(new { items = Array.Empty<object>(), total = 0, page, pageSize });

            visibleCodes = dp.IsAll
                ? null
                : await _repo.ResolveVisibleUserCodesAsync(dp.EmployeeIds, dp.DepartmentIds, GetUsername());
        }

        var (items, total) = await _repo.QueryAsync(type, status, phone, billCode, feature, visibleCodes, page, pageSize);
        return Success(new { items, total, page, pageSize });
    }

    /// <summary>某单据的全部修改记录（功能二，通知列表"打开"弹窗；数据权限与列表同一套：仅可见事件下的记录）</summary>
    [HttpGet("bill-mods")]
    public async Task<IActionResult> BillMods([FromQuery] string code)
    {
        if (string.IsNullOrWhiteSpace(code))
            return Fail("单据号必填");

        IReadOnlyList<string>? visibleCodes = null;
        var userId = GetUserId();
        if (userId > 0)
        {
            var dp = await _dataPermission.ResolveAsync(userId, "notify");
            if (dp.IsDenied)
                return Success(new { items = Array.Empty<object>(), total = 0 });

            visibleCodes = dp.IsAll
                ? null
                : await _repo.ResolveVisibleUserCodesAsync(dp.EmployeeIds, dp.DepartmentIds, GetUsername());
        }

        var items = await _repo.QueryBillModsAsync(code.Trim(), visibleCodes);
        return Success(new { items, total = items.Count });
    }

    /// <summary>
    /// 播放来电录音（流式返回；路径取自事件 payload.recording 相对路径）。
    /// 录音根目录配置 Recording:RootPath（如 \\192.168.101.19\pbxrecord）；
    /// 扩展名双试：报文为 .wav，磁盘实际可能为 .mp3（已确认先 .mp3 后 .wav）。
    /// </summary>
    [HttpGet("recording/{eventId}")]
    public async Task<IActionResult> Recording(long eventId)
    {
        var rel = await _repo.GetRecordingPathAsync(eventId);
        if (string.IsNullOrWhiteSpace(rel))
            return Fail("该来电无录音");

        var root = _configuration["Recording:RootPath"];
        if (string.IsNullOrWhiteSpace(root))
            return Fail("未配置录音根目录（Recording:RootPath）");

        // 路径防穿越：统一分隔符后拒绝 ".."，仅允许相对子路径
        var relNorm = rel.Replace('\\', '/').TrimStart('/');
        if (relNorm.Contains("..") || Path.IsPathRooted(relNorm))
            return Fail("非法录音路径");

        // 扩展名双试（.mp3 → .wav）
        var withoutExt = Path.ChangeExtension(relNorm, null);
        var candidates = new[]
        {
            Path.Combine(withoutExt + ".mp3"),
            Path.Combine(withoutExt + ".wav"),
            Path.Combine(relNorm.Replace('/', Path.DirectorySeparatorChar)) // 原样兜底
        };

        foreach (var candidate in candidates)
        {
            var full = Path.GetFullPath(Path.Combine(root, candidate));
            if (!full.StartsWith(Path.GetFullPath(root), StringComparison.OrdinalIgnoreCase))
                return Fail("非法录音路径");
            if (!global::System.IO.File.Exists(full)) continue;

            var contentType = full.EndsWith(".wav", StringComparison.OrdinalIgnoreCase)
                ? "audio/wav" : "audio/mpeg";
            var stream = new FileStream(full, FileMode.Open, FileAccess.Read, FileShare.Read);
            return File(stream, contentType, enableRangeProcessing: true);
        }

        return Fail("录音文件不存在");
    }
}
