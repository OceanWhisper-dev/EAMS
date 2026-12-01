using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// 来电聚合页服务：来电号码 → 客户匹配（号码簿优先 → 客户档案电话尾号）→ 销售信息/发票/备注。
/// 号码归一化：去区号前缀 0/连字符/空格，取尾 8 位做模糊匹配（兼容固话区号、手机）。
/// </summary>
public class PhoneCallService : IPhoneCallService
{
    private readonly IPhoneCallRepository _repo;
    private readonly IPhoneBookRepository _book;
    private readonly ILogger<PhoneCallService> _logger;

    public PhoneCallService(IPhoneCallRepository repo, IPhoneBookRepository book, ILogger<PhoneCallService> logger)
    {
        _repo = repo;
        _book = book;
        _logger = logger;
    }

    public async Task<PhoneCallResult> QueryByPhoneAsync(string phone)
    {
        var normalized = NormalizePhone(phone) ?? phone;
        var result = new PhoneCallResult { Phone = normalized };
        if (string.IsNullOrEmpty(normalized)) return result;

        // ① 号码簿精确匹配（PG）② 客户档案电话尾号模糊（U8）；号码簿优先，按编码去重
        var directory = await _book.GetDirectoryByPhoneAsync(normalized);
        result.Directory = directory;
        // 短号码（<8 位，如内部分机 91）不在客户档案电话中，跳过档案匹配
        var fuzzy = normalized.Length >= 8
            ? await _repo.FindCustomersByPhoneAsync(normalized)
            : new List<PhoneCustomerDto>();

        var customers = new List<PhoneCustomerDto>();
        foreach (var d in directory)
            if (!customers.Any(c => c.CusCode == d.CusCode))
                customers.Add(new PhoneCustomerDto
                {
                    CusCode = d.CusCode,
                    CusName = d.CusName ?? string.Empty,
                    CusAbbName = d.CusAbbName,
                    CusPerson = d.CusPerson
                });
        foreach (var f in fuzzy)
            if (!customers.Any(c => c.CusCode == f.CusCode))
                customers.Add(f);

        if (customers.Count == 0)
        {
            _logger.LogInformation("[PhoneCall] 号码 {Phone} 未匹配到客户", normalized);
            return result;
        }

        var main = customers[0];
        result.Customer = main;
        result.MatchedBy = directory.Count > 0 ? "号码簿" : "客户档案电话";

        // 关联客户：联系人相同视为同一客户（cCusPerson 相同；联系人空=无关联）
        // 单据范围 = 主客户 + 全部关联客户
        var cusCodes = new List<string> { main.CusCode };
        if (!string.IsNullOrWhiteSpace(main.CusPerson))
        {
            result.RelatedCustomers = await _repo.GetCustomerGroupAsync(main.CusCode, main.CusPerson);
            cusCodes.AddRange(result.RelatedCustomers.Select(c => c.CusCode));
        }

        result.Orders = await _repo.GetRecentOrdersAsync(cusCodes);
        result.Dispatches = await _repo.GetRecentDispatchesAsync(cusCodes);
        result.Notes = await _book.GetNotesByPhoneAsync(normalized);
        // 最近一次来电信息（来电页默认显示：来电时间/号码/接听人+备注）
        result.LastCall = await _book.GetLastCallAsync(normalized, normalized.Length < 8);
        return result;
    }

    /// <summary>客户搜索（号码簿绑定用：编码/名称/简称）</summary>
    public Task<List<PhoneCustomerDto>> SearchCustomersAsync(string keyword)
    {
        if (string.IsNullOrWhiteSpace(keyword)) return Task.FromResult(new List<PhoneCustomerDto>());
        return _repo.SearchCustomersAsync(keyword.Trim());
    }

    /// <summary>该号码以往来电记录（新→旧）</summary>
    public async Task<List<PhoneCallHistoryDto>> QueryCallHistoryAsync(string phone, int limit)
    {
        var normalized = NormalizePhone(phone) ?? phone.Trim();
        if (string.IsNullOrEmpty(normalized)) return new List<PhoneCallHistoryDto>();
        return await _book.GetCallHistoryAsync(normalized, normalized.Length < 8, limit);
    }

    /// <summary>号码簿：绑定来电号码↔客户（客户快照取自档案，幂等）</summary>
    public async Task<long> AddDirectoryAsync(PhoneDirectoryAddRequest req, long userId)
    {
        var phone = NormalizePhone(req.Phone) ?? req.Phone.Trim();
        if (string.IsNullOrEmpty(phone)) throw new ArgumentException("来电号码不能为空");
        if (string.IsNullOrWhiteSpace(req.CusCode)) throw new ArgumentException("客户编码不能为空");

        // 查客户档案补全快照（查不到时仅记录编码）
        var cusCode = req.CusCode.Trim();
        var customer = (await _repo.SearchCustomersAsync(cusCode))
            .FirstOrDefault(c => c.CusCode == cusCode)
            ?? new PhoneCustomerDto { CusCode = cusCode, CusName = cusCode };

        return await _book.AddDirectoryAsync(new PhoneDirectoryAddRequest
        {
            Phone = phone,
            CusCode = customer.CusCode,
            Remark = req.Remark
        }, customer, userId);
    }

    /// <summary>号码簿：解绑</summary>
    public Task<bool> RemoveDirectoryAsync(long id) => _book.RemoveDirectoryAsync(id);

    /// <summary>来电备注：新增（客户由号码匹配自动带出；30 分钟窗口内来电事件自动关联）</summary>
    public async Task<long> AddNoteAsync(PhoneNoteAddRequest req, long userId)
    {
        var phone = NormalizePhone(req.Phone) ?? req.Phone.Trim();
        if (string.IsNullOrEmpty(phone)) throw new ArgumentException("来电号码不能为空");
        if (string.IsNullOrWhiteSpace(req.Summary) && string.IsNullOrWhiteSpace(req.Note))
            throw new ArgumentException("摘要/备注至少填写一项");

        string? cusCode = null, cusName = null;
        var directory = await _book.GetDirectoryByPhoneAsync(phone);
        if (directory.Count > 0)
        {
            cusCode = directory[0].CusCode;
            cusName = directory[0].CusName;
        }
        else
        {
            var fuzzy = phone.Length >= 8 ? await _repo.FindCustomersByPhoneAsync(phone) : new List<PhoneCustomerDto>();
            if (fuzzy.Count > 0)
            {
                cusCode = fuzzy[0].CusCode;
                cusName = fuzzy[0].CusName;
            }
        }

        var eventId = await _book.FindRecentPhoneEventAsync(phone, 30);
        return await _book.AddNoteAsync(phone, cusCode, cusName, req.Summary?.Trim(), req.Note?.Trim(), userId, eventId);
    }

    /// <summary>归一化：保留数字，去掉固话区号前导 0（如 0531-88888888 → 5318888888），取尾 8 位</summary>
    internal static string? NormalizePhone(string phone)
    {
        if (string.IsNullOrWhiteSpace(phone)) return null;
        var digits = new string(phone.Where(char.IsDigit).ToArray());
        if (digits.Length == 0) return null;
        // 带前导 0 的固话号码去掉区号前的 0，便于尾号匹配
        if (digits.StartsWith('0') && digits.Length > 8) digits = digits[1..];
        return digits.Length > 8 ? digits[^8..] : digits;
    }
}
