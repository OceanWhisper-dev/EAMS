using EAMS2026.Domain.Interfaces.Repositories;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace EAMS2026.Api.Controllers.Notify;

/// <summary>
/// 通知路由配置管理控制器（P5 可视化配置）：分机路由 / 事件路由 的 CRUD。
/// 【通知模块独立分割标志】本控制器及其依赖（INotifyRouteAdminRepository）只服务于
/// notify_route_* 配置表，命名空间、前端页面（views/notify/）均按模块独立组织，
/// 将来通知框架独立部署时可整体抽出，不牵动其他模块。
/// 权限码（seed 见 Migrations/basedata/notify_data.sql）：
///   notify:route:view   查看路由配置
///   notify:route:manage 新增/修改/删除/启停（写操作）
/// </summary>
[ApiController]
[Route("api/notify/admin/routes")]
[Authorize(Policy = "notify:route:view")]
public class NotifyAdminController : BaseController
{
    private readonly INotifyRouteAdminRepository _repo;

    public NotifyAdminController(INotifyRouteAdminRepository repo)
    {
        _repo = repo;
    }

    // ---------- 分机路由（phone.ring） ----------

    /// <summary>分机路由列表</summary>
    [HttpGet("extension")]
    public async Task<IActionResult> ListExtension()
    {
        var items = await _repo.ListExtensionRoutesAsync();
        return Success(new { items });
    }

    /// <summary>新增/更新分机路由（machine_name 与 target_user 至少填一项）</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("extension")]
    public async Task<IActionResult> UpsertExtension([FromBody] UpsertExtensionRouteRequest request)
    {
        var extension = request.Extension?.Trim() ?? "";
        if (extension.Length == 0)
            return Fail("分机号不能为空");
        var machineName = request.MachineName?.Trim();
        var targetUser = request.TargetUser?.Trim();
        if (string.IsNullOrEmpty(machineName) && string.IsNullOrEmpty(targetUser))
            return Fail("机器名与绑定工号至少填一项");

        var ok = await _repo.UpsertExtensionRouteAsync(extension, machineName, targetUser);
        return ok ? Success("保存成功") : Fail("保存失败（详见服务端日志）");
    }

    /// <summary>启用/停用分机路由</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("extension/toggle")]
    public async Task<IActionResult> ToggleExtension([FromBody] ToggleExtensionRouteRequest request)
    {
        var ok = await _repo.ToggleExtensionRouteAsync(request.Extension?.Trim() ?? "", request.Enabled);
        return ok ? Success(request.Enabled ? "已启用" : "已停用") : Fail("该分机路由不存在");
    }

    /// <summary>删除分机路由</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpDelete("extension/{extension}")]
    public async Task<IActionResult> DeleteExtension(string extension)
    {
        var ok = await _repo.DeleteExtensionRouteAsync(extension);
        return ok ? Success("已删除") : Fail("该分机路由不存在");
    }

    // ---------- 事件路由（其他事件类型） ----------

    /// <summary>事件路由列表</summary>
    [HttpGet("event")]
    public async Task<IActionResult> ListEvent()
    {
        var items = await _repo.ListEventRoutesAsync();
        return Success(new { items });
    }

    /// <summary>新增/更新事件路由（按事件类型+单据类型+目标类型+目标值 upsert）</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("event")]
    public async Task<IActionResult> UpsertEvent([FromBody] UpsertEventRouteRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.EventType))
            return Fail("事件类型不能为空");
        if (string.IsNullOrWhiteSpace(request.TargetValue))
            return Fail("接收目标不能为空");

        var route = new NotifyEventRouteUpsert
        {
            Id = request.Id,
            EventType = request.EventType,
            BillType = request.BillType,
            TargetType = string.IsNullOrWhiteSpace(request.TargetType) ? "user" : request.TargetType,
            TargetValue = request.TargetValue,
            Channels = request.Channels,
            MinPriority = request.MinPriority
        };
        var ok = await _repo.UpsertEventRouteAsync(route);
        return ok ? Success("保存成功") : Fail("保存失败（详见服务端日志）");
    }

    /// <summary>启用/停用事件路由</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("event/toggle")]
    public async Task<IActionResult> ToggleEvent([FromBody] ToggleEventRouteRequest request)
    {
        var ok = await _repo.ToggleEventRouteAsync(request.Id, request.Enabled);
        return ok ? Success(request.Enabled ? "已启用" : "已停用") : Fail("该事件路由不存在");
    }

    /// <summary>删除事件路由</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpDelete("event/{id}")]
    public async Task<IActionResult> DeleteEvent(long id)
    {
        var ok = await _repo.DeleteEventRouteAsync(id);
        return ok ? Success("已删除") : Fail("该事件路由不存在");
    }

    /// <summary>全部内部来电规则</summary>
    [HttpGet("internal")]
    public async Task<IActionResult> ListInternal()
    {
        var items = await _repo.ListInternalCallRulesAsync();
        return Success(new { items });
    }

    /// <summary>新增/更新内部来电规则（编辑按 id 更新原行）</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("internal")]
    public async Task<IActionResult> UpsertInternal([FromBody] UpsertInternalCallRuleRequest request)
    {
        var number = request.NumberValue?.Trim() ?? "";
        if (number.Length == 0)
            return Fail("号码不能为空");
        var ok = await _repo.UpsertInternalCallRuleAsync(request.Id, number, request.Description?.Trim());
        return ok ? Success("保存成功") : Fail("保存失败（详见服务端日志）");
    }

    /// <summary>启用/停用内部来电规则</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpPost("internal/toggle")]
    public async Task<IActionResult> ToggleInternal([FromBody] ToggleInternalCallRuleRequest request)
    {
        var ok = await _repo.ToggleInternalCallRuleAsync(request.Id, request.Enabled);
        return ok ? Success(request.Enabled ? "已启用" : "已停用") : Fail("该内部来电规则不存在");
    }

    /// <summary>删除内部来电规则</summary>
    [Authorize(Policy = "notify:route:manage")]
    [HttpDelete("internal/{id}")]
    public async Task<IActionResult> DeleteInternal(long id)
    {
        var ok = await _repo.DeleteInternalCallRuleAsync(id);
        return ok ? Success("已删除") : Fail("该内部来电规则不存在");
    }
}

/// <summary>分机路由新增/更新请求</summary>
public class UpsertExtensionRouteRequest
{
    /// <summary>分机号</summary>
    public string Extension { get; set; } = "";
    /// <summary>机器名（与客户端 Agent:Machine 一致，来电弹屏目标）</summary>
    public string? MachineName { get; set; }
    /// <summary>绑定工号（可选，按人路由/离线补推用）</summary>
    public string? TargetUser { get; set; }
}

/// <summary>分机路由启停请求</summary>
public class ToggleExtensionRouteRequest
{
    public string Extension { get; set; } = "";
    public bool Enabled { get; set; }
}

/// <summary>内部来电规则新增/更新请求（enabled 不在此维护：新增即启用，启停走专用 toggle 接口）</summary>
public class UpsertInternalCallRuleRequest
{
    /// <summary>原记录 id：编辑时必传（更新原行）；新增时不传</summary>
    public long? Id { get; set; }
    /// <summary>完整号码：内部分机（91/93…）或同事外线（85518…）</summary>
    public string NumberValue { get; set; } = "";
    /// <summary>气泡提示描述（如"前台"、"张三"）</summary>
    public string? Description { get; set; }
}

/// <summary>内部来电规则启停请求</summary>
public class ToggleInternalCallRuleRequest
{
    public long Id { get; set; }
    public bool Enabled { get; set; }
}

/// <summary>事件路由新增/更新请求（enabled 不在此维护：新增即启用，启停走专用 toggle 接口）</summary>
public class UpsertEventRouteRequest
{
    /// <summary>原记录 id：编辑时必传（更新原行）；新增时不传</summary>
    public long? Id { get; set; }
    /// <summary>事件类型（如 erp.bill.modified-after-print）</summary>
    public string EventType { get; set; } = "";
    /// <summary>单据类型（可空=全部）</summary>
    public string? BillType { get; set; }
    /// <summary>目标类型：user（工号串，角色解析暂未实现）</summary>
    public string TargetType { get; set; } = "user";
    /// <summary>目标值：工号串，逗号分隔</summary>
    public string TargetValue { get; set; } = "";
    /// <summary>渠道（可空=默认 windows）</summary>
    public string? Channels { get; set; }
    /// <summary>最低优先级（可空=不限）</summary>
    public string? MinPriority { get; set; }
}

/// <summary>事件路由启停请求</summary>
public class ToggleEventRouteRequest
{
    public long Id { get; set; }
    public bool Enabled { get; set; }
}
