using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Contracts;

/// <summary>
/// ERP 只读参照契约（商品/客户/订单/价格）。
/// 由 ERP 辅助模块实现，供 OA 等其它模块消费；
/// ERP 模块停用时调用方应降级（参照功能不可用，其余功能不受影响）。
/// </summary>
public interface IErpReferenceService
{
    Task<List<ErpProductDto>> QueryProductsAsync(string keyword, int page = 1, int pageSize = 20);
    Task<ErpProductDto?> GetProductByCodeAsync(string invCode);
    Task<List<ErpCustomerDto>> QueryCustomersAsync(string keyword);
    Task<ErpCustomerDto?> GetCustomerByCodeAsync(string cusCode);
    Task<ErpOrderDto?> GetOrderByCodeAsync(string orderCode);
    Task<ErpOrderQuotaDto?> GetOrderQuotaAsync(string orderCode);
    Task<ErpPricePolicyDto?> GetProductPolicyPriceAsync(string invCode, string? cusCode);
}
