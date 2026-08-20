using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 发货单删除保护服务接口
/// 控制 U8 数据库中 dflTri_Dispatchlist_ToHistory_Delete 触发器
/// RAISERROR 行的注释状态，从而启用/禁用发货单删除功能。
/// </summary>
public interface IDelDispatchGuardService
{
    /// <summary>获取当前年份 ERP 库中发货单删除保护状态</summary>
    Task<DelDispatchStatusDto> GetStatusAsync();

    /// <summary>预览切换（返回变更摘要，不执行）</summary>
    Task<DelDispatchPreviewDto> PreviewToggleAsync(bool enableProtection);

    /// <summary>执行切换（ALTER TRIGGER）并记录操作日志</summary>
    Task<DelDispatchResult> ToggleAsync(bool enableProtection, long operatorId, string operatorName, string ipAddress);

    /// <summary>一键创建触发器（内置完整定义，初始状态：禁止删除）并记录操作日志</summary>
    Task<DelDispatchResult> CreateTriggerAsync(long operatorId, string operatorName, string ipAddress);
}
