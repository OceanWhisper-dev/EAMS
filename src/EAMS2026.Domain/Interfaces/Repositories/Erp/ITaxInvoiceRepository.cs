using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;

namespace EAMS2026.Domain.Interfaces.Repositories.Erp;

/// <summary>
/// 税票仓储接口（PostgreSQL 主库：税票主表/明细/关联/核销）
/// </summary>
public interface ITaxInvoiceRepository
{
    // ==================== 税票主表/明细 ====================

    /// <summary>按数电票号码+类别代码判断税票是否存在</summary>
    Task<bool> ExistsAsync(string sdphm, string? lbdm);

    /// <summary>保存税票（主表+明细），存在则返回已有ID与 IsNew=false，不存在则新建返回 IsNew=true</summary>
    Task<(long Id, bool IsNew)> SaveInvoiceAsync(TaxInvoiceDto invoice);

    /// <summary>按数电票号码获取税票主表</summary>
    Task<TaxBillMain?> GetMainBySdphmAsync(string sdphm, string? lbdm);

    /// <summary>按ID获取税票主表</summary>
    Task<TaxBillMain?> GetMainAsync(long taxId);

    /// <summary>按税票ID获取明细</summary>
    Task<List<TaxBillDetail>> GetDetailsAsync(long taxId);

    /// <summary>条件查询税票视图（v_erp_tax_invoice）</summary>
    Task<PagedResult<TaxInvoiceViewRow>> QueryInvoicesAsync(TaxQueryParam param);

    /// <summary>条件查询税票核销视图（v_erp_tax_main_verification）</summary>
    Task<PagedResult<TaxVerificationViewRow>> QueryVerificationsAsync(TaxQueryParam param);

    // ==================== 税票-ERP关联 ====================

    /// <summary>判断关联记录是否存在</summary>
    Task<bool> TaxRefErpExistsAsync(long taxId, long erpMainId, string vouchType);

    /// <summary>新增关联记录</summary>
    Task<long> InsertTaxRefErpAsync(TaxRefErp item);

    /// <summary>更新关联记录核销状态（按 tax_id+erp_main_id+erp_vouch_type 定位）</summary>
    Task<bool> UpdateTaxRefErpVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification);

    /// <summary>按主键查询单条关联记录</summary>
    Task<TaxRefErp?> GetTaxRefErpAsync(long taxId, long erpMainId, string vouchType);

    /// <summary>按税票ID删除关联记录</summary>
    Task<bool> DeleteTaxRefErpAsync(long taxId);

    /// <summary>按税票ID+ERP主ID删除关联记录</summary>
    Task<bool> DeleteTaxRefErpAsync(long taxId, long erpMainId);

    /// <summary>按税票ID获取全部关联记录</summary>
    Task<List<TaxRefErp>> GetTaxRefErpsAsync(long taxId);

    /// <summary>按税票ID集合批量获取关联记录（聚合 BFS 用，避免 N+1）</summary>
    Task<List<TaxRefErp>> GetTaxRefErpsByTaxIdsAsync(IEnumerable<long> taxIds);

    /// <summary>按ERP主ID(发货单)获取全部关联记录</summary>
    Task<List<TaxRefErp>> GetTaxRefErpsByErpMainIdAsync(long erpMainId);

    /// <summary>按ERP主ID集合批量获取关联记录（聚合 BFS 用，避免 N+1）</summary>
    Task<List<TaxRefErp>> GetTaxRefErpsByErpMainIdsAsync(IEnumerable<long> erpMainIds);

    /// <summary>按税票ID集合批量获取主表（聚合 BFS 用，避免 N+1）</summary>
    Task<List<TaxBillMain>> GetMainsByIdsAsync(IEnumerable<long> ids);

    /// <summary>批量查询已核销的ERP主ID集合（发货单搜索列表禁用勾选用）</summary>
    Task<HashSet<long>> GetVerifiedErpMainIdsAsync(IEnumerable<long> erpMainIds);

    /// <summary>获取核销关联中业务员姓名为空的记录（F 发货单，回填用）：返回 (关联ID, 发货单DLID)</summary>
    Task<List<(long Id, long ErpMainId)>> GetRefErpMissingSalespersonAsync(int limit = 5000);

    /// <summary>取某税票关联的全部业务员姓名集合（按 id 查询的数据权限校验，CR-10 修复）</summary>
    Task<HashSet<string>> GetRefErpSalespersonNamesAsync(long taxId);

    /// <summary>回写核销关联的业务员姓名（按关联 ID）</summary>
    Task<bool> UpdateRefErpSalespersonNameAsync(long refId, string? salespersonName);

    // ==================== 核销审计 ====================

    /// <summary>保存核销记录（主表+明细，已存在则更新）</summary>
    Task SaveVerificationAsync(TaxVerificationMain main, List<TaxVerificationDetail> details);

    /// <summary>删除核销记录（按税票ID+目标ID+单据类型定位，含明细）</summary>
    Task<bool> DeleteVerificationAsync(long taxId, long erpMainId, string vouchType);

    /// <summary>
    /// 原子核销/取消核销：同一事务内更新关联核销状态 + 写审计(核销)/删审计(取消)。
    /// verification=true 时 auditMain 必填；false 时忽略 audit 参数。
    /// 返回是否更新到关联记录。
    /// </summary>
    Task<bool> ApplyVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification,
        TaxVerificationMain? auditMain, List<TaxVerificationDetail> auditDetails);
}
