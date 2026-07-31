using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// 签呈ERP集成服务接口（读取U8 ERP数据）
/// 供 OA 签呈模块使用，但属于 ERP 集成能力
/// </summary>
public interface ISignFormErpService
{
    Task<List<ErpProductDto>> QueryProductsAsync(string keyword, int page = 1, int pageSize = 20);
    Task<ErpProductDto?> GetProductByCodeAsync(string invCode);
    Task<List<ErpCustomerDto>> QueryCustomersAsync(string keyword);
    Task<ErpCustomerDto?> GetCustomerByCodeAsync(string cusCode);
    Task<ErpOrderDto?> GetOrderByCodeAsync(string orderCode);
    Task<ErpOrderQuotaDto?> GetOrderQuotaAsync(string orderCode);
    Task<ErpPricePolicyDto?> GetProductPolicyPriceAsync(string invCode, string? cusCode);
}
