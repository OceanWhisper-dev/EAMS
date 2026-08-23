using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 税票管理服务接口（导入/解析/自动核销/查询/手工核销）
/// </summary>
public interface ITaxInvoiceService
{
    /// <summary>导入数电票平台导出的xlsx：保存税票、解析备注、建立ERP关联、自动核销</summary>
    Task<TaxImportResult> ImportInvoicesAsync(byte[] xlsxFile, long operatorId);

    /// <summary>条件查询税票视图（主表+明细+核销状态）</summary>
    Task<PagedResult<TaxInvoiceViewRow>> QueryInvoicesAsync(TaxQueryParam param, long? userId = null);

    /// <summary>条件查询税票核销视图</summary>
    Task<PagedResult<TaxVerificationViewRow>> QueryVerificationsAsync(TaxQueryParam param, long? userId = null);

    /// <summary>查询未开票发货单（ERP视图 dflview_DispatchForTax）</summary>
    Task<PagedResult<DispatchForTaxDto>> QueryDispatchForTaxAsync(TaxDispatchQueryParam param);

    /// <summary>按发货单号/客户信息分页搜索发货单（核销弹窗发货单搜索）</summary>
    Task<PagedResult<TaxDispatchSearchRowDto>> SearchDispatchesAsync(TaxDispatchSearchParam param);

    /// <summary>按税票ID获取税票详情（主表+明细+ERP关联）</summary>
    Task<TaxInvoiceDetailDto?> GetTaxInvoiceAsync(long taxId, long userId);

    /// <summary>获取税票的ERP关联列表</summary>
    Task<List<TaxRefErp>> GetTaxRefErpsAsync(long taxId, long userId);

    /// <summary>全连通聚合查询：从指定税票出发，聚合相互关联的全部税票与发货单，便于批量核对核销</summary>
    Task<TaxVerifyGroupDto?> GetVerifyGroupAsync(long taxId, long userId);

    /// <summary>批量核销/取消核销（逐项执行，含审计写删与ERP回写）</summary>
    Task<TaxVerifyBatchResult> BatchVerifyAsync(TaxVerifyBatchRequest request, long operatorId);

    /// <summary>手工核销：更新关联核销状态并回写ERP税票号</summary>
    Task<bool> UpdateVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification, long operatorId);

    /// <summary>删除税票-ERP关联</summary>
    Task<bool> DeleteTaxRefErpAsync(long taxId, long? erpMainId, long operatorId);
}

/// <summary>税票详情（主表+明细+ERP关联）</summary>
public class TaxInvoiceDetailDto
{
    public TaxBillMain Main { get; set; } = new();
    public List<TaxBillDetail> Details { get; set; } = new();
    public List<TaxRefErp> TaxRefErps { get; set; } = new();
}
