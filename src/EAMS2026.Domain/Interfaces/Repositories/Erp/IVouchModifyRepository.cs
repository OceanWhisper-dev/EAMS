using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.DTOs.Erp.Report;

namespace EAMS2026.Domain.Interfaces.Repositories;

/// <summary>
/// ERP单据修改仓储接口
/// </summary>
public interface IVouchModifyRepository
{
    /// <summary>查询销售订单（含关联发货单，未审核）</summary>
    Task<(IEnumerable<OrderDto> Orders, int Total)> QueryOrdersAsync(VouchQueryParam param);

    /// <summary>查询发货单</summary>
    Task<(IEnumerable<DispatchDto> Dispatches, int Total)> QueryDispatchesAsync(VouchQueryParam param);

    /// <summary>查询未审核发货单（用于日期批量修改）</summary>
    Task<(IEnumerable<UnverifiedDispatchRow> Rows, int Total)> QueryUnverifiedDispatchesAsync(VouchQueryParam param);

    /// <summary>按单号查询发货单详情</summary>
    Task<DispatchDto?> GetDispatchByCodeAsync(string dlcode);

    /// <summary>按ID查询销售订单编码 (cSOCode)</summary>
    Task<string?> GetOrderCodeAsync(int soid);

    /// <summary>按ID查询发货单编码 (cDLCode)</summary>
    Task<string?> GetDispatchCodeAsync(int dlid);

    /// <summary>修改订单客户（同步写 cmodifier=登录姓名-EAMS）</summary>
    Task<bool> UpdateOrderCustomerAsync(int soid, string newCusCode, string newCusName, string modifier);

    /// <summary>
    /// 修改订单客户并同步修改关联发货单客户（B-R2 修复：同一 U8 SQL Server 事务内执行）。
    /// 原实现为订单与各发货单独立连接、独立提交，中途失败会部分成功造成 U8 数据不一致；
    /// 此方法将"订单 + 全部未审核发货单"放入一个事务，任一失败则整体回滚。
    /// </summary>
    /// <returns>(订单是否成功, 跳过的发货单ID(已审核), 失败的发货单ID)</returns>
    Task<(bool OrderSuccess, List<int> SkippedDispatchIds, List<int> FailedDispatchIds)>
        UpdateOrderCustomerWithDispatchesAsync(int soid, string newCusCode, string newCusName, IEnumerable<int> dispatchIds, string modifier);

    /// <summary>修改发货单客户（同步写 cmodifier=登录姓名-EAMS）</summary>
    Task<bool> UpdateDispatchCustomerAsync(int dlid, string newCusCode, string newCusName, string modifier);

    /// <summary>修改单笔发货单日期（同步写 cmodifier=登录姓名-EAMS）</summary>
    Task<bool> UpdateDispatchDateAsync(int dlid, DateTime newDate, string modifier);

    /// <summary>客户参照</summary>
    Task<CustomerRefDto?> GetCustomerReferenceAsync(string code);

    /// <summary>检查发货单是否为未审核状态</summary>
    Task<bool> IsDispatchUnverifiedAsync(int dlid);

    /// <summary>检查销售订单是否有关联的已审核发货单</summary>
    Task<bool> HasVerifiedDispatchesAsync(int soid);

    /// <summary>获取订单关联的发货单ID列表</summary>
    Task<IEnumerable<int>> GetDispatchIdsByOrderIdAsync(int soid);

    /// <summary>获取业务员列表（从U8 Person表）</summary>
    Task<List<SalespersonDto>> GetSalespersonsAsync();
}