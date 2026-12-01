using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 来电聚合页服务（PbxTcpAdapter 产出的 phone.ring 事件点击直达）
/// </summary>
public interface IPhoneCallService
{
    /// <summary>按来电号码查询客户与销售信息/最近来电/备注（号码簿优先 → 客户档案电话尾号）</summary>
    Task<PhoneCallResult> QueryByPhoneAsync(string phone);

    /// <summary>该号码以往来电记录（新→旧）</summary>
    Task<List<PhoneCallHistoryDto>> QueryCallHistoryAsync(string phone, int limit);

    /// <summary>客户搜索（号码簿绑定用：编码/名称/简称）</summary>
    Task<List<PhoneCustomerDto>> SearchCustomersAsync(string keyword);

    /// <summary>号码簿：绑定来电号码↔客户（幂等，返回条目 id）</summary>
    Task<long> AddDirectoryAsync(PhoneDirectoryAddRequest req, long userId);

    /// <summary>号码簿：解绑</summary>
    Task<bool> RemoveDirectoryAsync(long id);

    /// <summary>来电备注：新增（客户自动带出，30 分钟窗口内来电事件自动关联）</summary>
    Task<long> AddNoteAsync(PhoneNoteAddRequest req, long userId);
}
