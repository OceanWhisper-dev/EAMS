using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// 发货签回 ERP 侧仓储接口（U8 SQL Server）
/// 迁移自 WinFormsErpDispatchSignback（方案 A Web 化）
/// </summary>
public interface IDispatchSignbackRepository
{
    /// <summary>查询签回主列表（视图 dflview_signback_signbackMain；条件含发货单号/客户信息/发货地址模糊 + 发货单日期范围 + 送货状态）</summary>
    Task<List<DispatchSignbackMainDto>> QueryMainAsync(DispatchSignbackMainQuery query);

    /// <summary>按 dlid 集合查询发货单号（操作日志描述用）</summary>
    Task<Dictionary<int, string>> QueryCdlcodeMapAsync(IEnumerable<int> dlids);

    /// <summary>按发货单 dlid 查询签回明细（视图 dflview_signback_signbackDetails）</summary>
    Task<List<DispatchSignbackDetailDto>> QueryDetailsAsync(int dlid);

    /// <summary>查询发货跟踪（视图 UFDispatchTracking1，发货结束用）</summary>
    Task<List<DispatchTrackingDto>> QueryTrackingAsync(string dlcode);

    /// <summary>派工：写 cdefine8=送货人、cdefine4=送货时间（取消派工传空）</summary>
    Task<int> AssignSenderAsync(int dlid, string? sender, DateTime? senddate);

    /// <summary>
    /// 签回：写明细 fsumsignquantity/fsumsignnum，并按整单汇总更新 signback（全签=-dlid / 零签=+dlid）
    /// 并发防重：仅当 signback 仍为未签回状态才更新，返回是否成功
    /// </summary>
    Task<bool> SaveSignbackAsync(int dlid, int idlsid, decimal? fsumsignquantity, decimal? fsumsignnum);

    /// <summary>
    /// 整单签回（简化操作）：事务内将该单全部明细置为签回数量=发货数量、件数=发货件数、signback=-dlid，
    /// 并更新主表 dmodifysystime；并发防重：仅当该单未签回/未结束（signback>=0）才执行，返回是否成功
    /// </summary>
    Task<bool> BatchSignbackAsync(int dlid);

    /// <summary>
    /// 取消签回（事务）：将该单全部已签回明细的签回数量/件数清零、signback 恢复为 +dlid，
    /// 并更新主表 dmodifysystime；仅当主表 signback&lt;0（已签回）才执行。
    /// 返回值：Ok=是否取消成功；BlockedByOver=该单所属原单已被『发货结束』(SignbackOver=1) 处理，
    /// 拒绝取消（应走发货结束页的『取消结束』）
    /// </summary>
    Task<(bool Ok, bool BlockedByOver)> CancelSignbackAsync(int dlid);

    /// <summary>
    /// 发货结束（事务）：isOver=true 时 signback=-dlid + DispatchTrackingMain.SignbackOver + 写 DispatchOverLogs 双条日志；
    /// 并发防重：仅当 signback 未结束才执行，被他人处理后返回 false
    /// </summary>
    Task<bool> DoOverAsync(string dlcode, string topCode, bool isOver, string reason, string operatorName);

    /// <summary>查询送货人字典（erp_dispatch_operator，本库 PG；仅 is_sender=TRUE，派工下拉用）</summary>
    Task<List<DispatchOperatorDto>> QueryOperatorsAsync();

    // ==================== 送货人字典维护（本库 PG CRUD） ====================

    /// <summary>查询全部送货人（含非送货人/已删除，管理页用）</summary>
    Task<List<DispatchOperatorDto>> QueryAllOperatorsAsync();

    /// <summary>新增送货人；返回新行 id（operator_code 冲突时抛异常）</summary>
    Task<int> CreateOperatorAsync(DispatchOperatorDto op);

    /// <summary>更新送货人；返回影响行数</summary>
    Task<int> UpdateOperatorAsync(DispatchOperatorDto op);

    /// <summary>软删除送货人（is_deleted=TRUE）；返回影响行数</summary>
    Task<int> DeleteOperatorAsync(int id);
}
