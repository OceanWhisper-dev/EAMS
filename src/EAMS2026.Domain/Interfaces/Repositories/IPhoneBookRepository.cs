using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories;

/// <summary>
/// 号码簿 + 来电备注 + 以往来电仓储（PG 主库）。
/// 号码簿：来电号码↔客户档案多对多（客户档案电话可能未及时更新，以号码簿为准）。
/// </summary>
public interface IPhoneBookRepository
{
    /// <summary>号码簿条目列表（按号码）</summary>
    Task<List<PhoneDirectoryDto>> GetDirectoryByPhoneAsync(string phone);

    /// <summary>新增号码簿条目（phone+cus_code 唯一，幂等）；返回条目 id（已存在时返回既有 id）</summary>
    Task<long> AddDirectoryAsync(PhoneDirectoryAddRequest req, PhoneCustomerDto customer, long userId);

    /// <summary>删除号码簿条目</summary>
    Task<bool> RemoveDirectoryAsync(long id);

    /// <summary>号码近期来电备注（新→旧）</summary>
    Task<List<PhoneNoteDto>> GetNotesByPhoneAsync(string phone, int limit = 20);

    /// <summary>新增来电备注（客户信息可空；event_id 可空）</summary>
    Task<long> AddNoteAsync(string phone, string? cusCode, string? cusName, string? summary, string? note, long userId, long? eventId);

    /// <summary>时间窗内该号码最近一条 phone.* 来电事件 id（来电备注自动关联用）</summary>
    Task<long?> FindRecentPhoneEventAsync(string phone, int minutes = 30);

    /// <summary>该号码最近一次来电（最近 phone.ring；号码匹配：外线号=尾 8 位包含于号码数字串，内部号=extid 精确；含工号与关联备注）</summary>
    Task<PhoneLastCallDto?> GetLastCallAsync(string tail, bool isShort);

    /// <summary>该号码以往来电记录（phone.ring + phone.outbound，新→旧；号码匹配同上）</summary>
    Task<List<PhoneCallHistoryDto>> GetCallHistoryAsync(string tail, bool isShort, int limit = 30);
}
