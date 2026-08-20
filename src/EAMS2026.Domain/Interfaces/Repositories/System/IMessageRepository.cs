using EAMS2026.Domain.Entities.System;

namespace EAMS2026.Domain.Interfaces.Repositories.System;

public interface IMessageRepository : IBaseRepository<Message>
{
    Task<IEnumerable<Message>> GetReceivedAsync(long userId, int page = 1, int pageSize = 20);
    Task<IEnumerable<Message>> GetSentAsync(long userId, int page = 1, int pageSize = 20);
    Task<int> GetReceivedCountAsync(long userId);
    Task<int> GetSentCountAsync(long userId);
    Task<int> GetUnreadCountAsync(long userId);
    /// <summary>
    /// S-IDOR 修复：按 id 取消息并校验当前用户为接收者或发送者（防水平越权读取他人消息）。
    /// 与基接口 GetByIdAsync(id) 的区别：基接口供服务内部（回复/标已读）使用，不校验归属。
    /// </summary>
    Task<Message?> GetByIdForUserAsync(long id, long userId);
    /// <summary>S-IDOR 修复：取会话树，仅当前用户参与的消息可见</summary>
    Task<IEnumerable<Message>> GetConversationAsync(long messageId, long userId);
    Task<bool> MarkAsReadAsync(long messageId, long userId);
    Task<bool> MarkAllAsReadAsync(long userId);
}