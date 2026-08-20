using EAMS2026.Application.Common.Interfaces.System;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;

namespace EAMS2026.Api.Hubs;

[Authorize]
public class ImportHub : Hub
{
    private readonly IImportTaskService _taskService;

    public ImportHub(IImportTaskService taskService)
    {
        _taskService = taskService;
    }

    public async Task JoinTaskGroup(string taskId)
    {
        // N1 修复：校验任务归属——仅任务创建者可订阅进度，
        // 防止任意登录用户加入他人 taskId 分组窃取导入进度/数据。
        var task = _taskService.GetTask(taskId);
        var isOwner = task != null
            && long.TryParse(Context.UserIdentifier, out var userId)
            && task.OwnerUserId == userId;
        if (!isOwner)
        {
            // 任务不存在或非本人任务：拒绝加入（不暴露任务存在性，统一拒绝）
            throw new HubException("无权订阅该导入任务");
        }
        await Groups.AddToGroupAsync(Context.ConnectionId, taskId);
    }

    public async Task LeaveTaskGroup(string taskId)
    {
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, taskId);
    }
}