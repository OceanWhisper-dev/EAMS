using EAMS2026.Application.Services.System;

namespace EAMS2026.Application.Common.Interfaces.System;

public interface IImportTaskService
{
    /// <summary>创建导入任务（N1 修复：记录创建者，SignalR 订阅时校验归属）</summary>
    string CreateTask(long ownerUserId);
    void UpdateProgress(string taskId, int progress, string message = "");
    void Complete(string taskId, string message = "");
    void Fail(string taskId, string message);
    ImportTaskInfo? GetTask(string taskId);
    void Cleanup(TimeSpan olderThan);
}