using System.Collections.Concurrent;
using EAMS2026.Application.Common.Interfaces.System;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.System;

public class ImportTaskInfo
{
    public string TaskId { get; set; } = string.Empty;
    /// <summary>任务创建者（N1 修复：SignalR JoinTaskGroup 校验归属用，防止任意用户订阅他人任务进度）</summary>
    public long OwnerUserId { get; set; }
    public int Progress { get; set; }
    public string Status { get; set; } = "pending";
    public string Message { get; set; } = string.Empty;
    public DateTime CreatedAt { get; set; } = DateTime.Now;
}

public class ImportTaskService : IImportTaskService
{
    private readonly ConcurrentDictionary<string, ImportTaskInfo> _tasks = new();
    private readonly ILogger<ImportTaskService> _logger;

    // C7 修复：惰性清理周期（秒）与任务保留时长。任务字典是长期存活单例的共享可变状态，
    // 原实现仅有手动 Cleanup 入口（无人调用），完成/失败的任务永不回收 → 长期累积内存泄漏。
    // 现每次 CreateTask/GetTask 时顺带按周期触发清理，无需引入后台定时器。
    private static readonly TimeSpan CleanupInterval = TimeSpan.FromMinutes(10);
    private static readonly TimeSpan TaskRetention = TimeSpan.FromHours(1);
    private DateTime _lastCleanupAt = DateTime.Now;

    public ImportTaskService(ILogger<ImportTaskService> logger)
    {
        _logger = logger;
    }

    public string CreateTask(long ownerUserId)
    {
        TryAutoCleanup();
        var taskId = Guid.NewGuid().ToString("N");
        _tasks[taskId] = new ImportTaskInfo
        {
            TaskId = taskId,
            OwnerUserId = ownerUserId,
            Status = "running",
            CreatedAt = DateTime.Now
        };
        return taskId;
    }

    public void UpdateProgress(string taskId, int progress, string message = "")
    {
        if (_tasks.TryGetValue(taskId, out var task))
        {
            task.Progress = progress;
            task.Message = message;
        }
    }

    public void Complete(string taskId, string message = "")
    {
        if (_tasks.TryGetValue(taskId, out var task))
        {
            task.Progress = 100;
            task.Status = "completed";
            task.Message = message;
        }
    }

    public void Fail(string taskId, string message)
    {
        if (_tasks.TryGetValue(taskId, out var task))
        {
            task.Status = "failed";
            task.Message = message;
        }
    }

    public ImportTaskInfo? GetTask(string taskId)
    {
        TryAutoCleanup();
        _tasks.TryGetValue(taskId, out var task);
        return task;
    }

    /// <summary>
    /// C7 修复：惰性 TTL 清理——每 CleanupInterval 触发一次，回收超过 TaskRetention 的任务，
    /// 防止单例字典长期累积已完成/失败任务（原仅有手动 Cleanup 入口且无人调用）。
    /// 并发安全：多线程同时进入时用时间戳防抖，删除操作由 ConcurrentDictionary 保证原子性。
    /// </summary>
    private void TryAutoCleanup()
    {
        var now = DateTime.Now;
        if (now - _lastCleanupAt < CleanupInterval)
            return;

        // 防抖：先执行清理，再更新时间戳（避免先置时间戳后并发线程跳过的竞态）
        var cutoff = now - TaskRetention;
        foreach (var kvp in _tasks)
        {
            if (kvp.Value.CreatedAt < cutoff)
            {
                _tasks.TryRemove(kvp.Key, out _);
            }
        }

        _lastCleanupAt = now;
    }

    public void Cleanup(TimeSpan olderThan)
    {
        var cutoff = DateTime.Now - olderThan;
        foreach (var kvp in _tasks)
        {
            if (kvp.Value.CreatedAt < cutoff)
                _tasks.TryRemove(kvp.Key, out _);
        }
    }
}