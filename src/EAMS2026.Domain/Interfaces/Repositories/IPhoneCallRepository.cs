using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories;

/// <summary>
/// 来电聚合 U8 查询仓储（只读）
/// </summary>
public interface IPhoneCallRepository
{
    /// <summary>按电话号码匹配客户（cCusPhone / cCusHand 尾号匹配，兼容区号/连字符）</summary>
    Task<List<PhoneCustomerDto>> FindCustomersByPhoneAsync(string phone);

    /// <summary>关联客户：与指定客户联系人（cCusPerson）相同的其他客户档案（联系人空不视为匹配）</summary>
    Task<List<PhoneCustomerDto>> GetCustomerGroupAsync(string cusCode, string cusPerson);

    /// <summary>客户搜索（号码簿绑定用：编码/名称/简称匹配）</summary>
    Task<List<PhoneCustomerDto>> SearchCustomersAsync(string keyword);

    /// <summary>客户（组）近期销售订单：本月全量，不足 10 张按日期降序补足至 10 张；行级（每存货一行）</summary>
    Task<List<PhoneOrderDto>> GetRecentOrdersAsync(IEnumerable<string> cusCodes);

    /// <summary>客户（组）近期发货单：本月全量，不足 10 张按日期降序补足至 10 张；行级（每存货一行）</summary>
    Task<List<PhoneDispatchDto>> GetRecentDispatchesAsync(IEnumerable<string> cusCodes);
}
