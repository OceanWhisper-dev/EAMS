using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 发货签回服务接口（方案 A Web 化迁移自 WinFormsErpDispatchSignback）
/// </summary>
public interface IDispatchSignbackService
{
    /// <summary>查询签回主列表（条件含发货单号/客户信息/发货地址模糊 + 发货单日期范围 + 送货状态）</summary>
    Task<List<DispatchSignbackMainDto>> QueryMainAsync(DispatchSignbackMainQuery query);

    /// <summary>查询签回明细</summary>
    Task<List<DispatchSignbackDetailDto>> QueryDetailsAsync(int dlid);

    /// <summary>查询发货跟踪（发货结束用）</summary>
    Task<List<DispatchTrackingDto>> QueryTrackingAsync(string dlcode);

    /// <summary>派工/取消派工（operatorId/operatorName=当前登录用户，写入操作日志）</summary>
    Task<int> AssignAsync(DispatchAssignRequest request, long operatorId, string operatorName);

    /// <summary>签回登记（单条明细，operatorId/operatorName 写入操作日志）</summary>
    Task SignbackAsync(DispatchSignbackRequest request, long operatorId, string operatorName);

    /// <summary>整单签回（简化操作：全部明细按发货数量签回，operatorId/operatorName 写入操作日志）</summary>
    Task SignbackAllAsync(int dlid, long operatorId, string operatorName);

    /// <summary>
    /// 批量整单签回：逐单执行整单签回（已签回/已结束的单据自动跳过），
    /// 返回 (成功单数, 跳过单数)，operatorId/operatorName 写入操作日志
    /// </summary>
    Task<(int Succeeded, int Skipped)> SignbackAllBatchAsync(DispatchSignbackBatchRequest request, long operatorId, string operatorName);

    /// <summary>取消签回（整单：明细签回数量/件数清零、状态恢复未签回；已发货结束的单据拒绝并提示走『取消结束』，operatorId/operatorName 写入操作日志）</summary>
    Task CancelSignbackAsync(int dlid, long operatorId, string operatorName);

    /// <summary>发货结束/取消结束（operatorId/operatorName 写入操作日志）</summary>
    Task OverAsync(DispatchOverRequest request, long operatorId, string operatorName);

    /// <summary>送货人字典（派工下拉用）</summary>
    Task<List<DispatchOperatorDto>> QueryOperatorsAsync();

    // ==================== 送货人字典维护 ====================

    /// <summary>全部送货人（管理页用）</summary>
    Task<List<DispatchOperatorDto>> QueryAllOperatorsAsync();

    /// <summary>新增送货人；返回新行 id</summary>
    Task<int> CreateOperatorAsync(DispatchOperatorDto op);

    /// <summary>更新送货人</summary>
    Task UpdateOperatorAsync(DispatchOperatorDto op);

    /// <summary>软删除送货人</summary>
    Task DeleteOperatorAsync(int id);
}
