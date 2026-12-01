using Dapper;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Infrastructure.Data.Repositories;

/// <summary>
/// 号码簿 + 来电备注 + 以往来电仓储实现（Dapper + PostgreSQL 主库）
/// </summary>
public class PhoneBookRepository : IPhoneBookRepository
{
    private readonly DbConnectionFactory _dbFactory;
    private readonly ILogger<PhoneBookRepository> _logger;

    public PhoneBookRepository(DbConnectionFactory dbFactory, ILogger<PhoneBookRepository> logger)
    {
        _dbFactory = dbFactory;
        _logger = logger;
    }

    public async Task<List<PhoneDirectoryDto>> GetDirectoryByPhoneAsync(string phone)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            SELECT id, phone, cus_code, cus_name, cus_abb_name, cus_person, remark
            FROM phone_directory WHERE phone = @Phone ORDER BY id
            """;
        return (await conn.QueryAsync<PhoneDirectoryDto>(sql, new { Phone = phone })).ToList();
    }

    public async Task<long> AddDirectoryAsync(PhoneDirectoryAddRequest req, PhoneCustomerDto customer, long userId)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            INSERT INTO phone_directory (phone, cus_code, cus_name, cus_abb_name, cus_person, remark, created_by)
            VALUES (@Phone, @CusCode, @CusName, @CusAbbName, @CusPerson, @Remark, @CreatedBy)
            ON CONFLICT (phone, cus_code) DO NOTHING
            RETURNING id
            """;
        var id = await conn.ExecuteScalarAsync<long?>(sql, new
        {
            Phone = req.Phone,
            CusCode = customer.CusCode,
            CusName = customer.CusName,
            CusAbbName = customer.CusAbbName,
            CusPerson = customer.CusPerson,
            Remark = req.Remark,
            CreatedBy = userId
        });
        if (id != null) return id.Value;
        // 已存在 → 返回既有 id（幂等）
        return await conn.ExecuteScalarAsync<long?>(
            "SELECT id FROM phone_directory WHERE phone = @Phone AND cus_code = @CusCode",
            new { Phone = req.Phone, CusCode = customer.CusCode }) ?? 0;
    }

    public async Task<bool> RemoveDirectoryAsync(long id)
    {
        using var conn = _dbFactory.CreateConnection();
        var n = await conn.ExecuteAsync("DELETE FROM phone_directory WHERE id = @Id", new { Id = id });
        return n > 0;
    }

    public async Task<List<PhoneNoteDto>> GetNotesByPhoneAsync(string phone, int limit = 20)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            SELECT id, phone, cus_code, cus_name, call_time, event_id, summary, note, created_at
            FROM phone_call_note WHERE phone = @Phone
            ORDER BY created_at DESC, id DESC LIMIT @Limit
            """;
        return (await conn.QueryAsync<PhoneNoteDto>(sql, new { Phone = phone, Limit = limit })).ToList();
    }

    public async Task<long> AddNoteAsync(string phone, string? cusCode, string? cusName, string? summary, string? note, long userId, long? eventId)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            INSERT INTO phone_call_note (phone, cus_code, cus_name, call_time, event_id, summary, note, created_by)
            VALUES (@Phone, @CusCode, @CusName, now(), @EventId, @Summary, @Note, @CreatedBy)
            RETURNING id
            """;
        return await conn.ExecuteScalarAsync<long>(sql, new
        {
            Phone = phone,
            CusCode = cusCode,
            CusName = cusName,
            EventId = eventId,
            Summary = summary,
            Note = note,
            CreatedBy = userId
        });
    }

    public async Task<long?> FindRecentPhoneEventAsync(string phone, int minutes = 30)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            SELECT id FROM notify_event
            WHERE type LIKE 'phone.%'
              AND payload->>'phone' = @Phone
              AND created_at >= now() - make_interval(mins => @Minutes)
            ORDER BY id DESC LIMIT 1
            """;
        return await conn.ExecuteScalarAsync<long?>(sql, new { Phone = phone, Minutes = minutes });
    }

    public async Task<PhoneLastCallDto?> GetLastCallAsync(string tail, bool isShort)
    {
        using var conn = _dbFactory.CreateConnection();
        // 号码匹配：外线号（≥8 位）= 号码数字串包含尾 8 位；内部号（<8 位）= extid 精确（查"该分机相关来电"）
        // 工号 = 分机路由表 target_user；备注 = event_id 关联最近一条
        var sql = """
            SELECT e.id AS EventId, e.type AS Type,
                   e.payload->>'phone' AS Phone, e.payload->>'extid' AS Extid,
                   r.target_user AS Assignee, e.payload->>'result' AS Result,
                   CASE WHEN e.payload->>'duration' ~ '^\d+$' THEN (e.payload->>'duration')::int END AS Duration,
                   (e.payload->>'recording') IS NOT NULL AS HasRecording,
                   e.created_at AS CreatedAt,
                   n.summary AS NoteSummary, n.note AS NoteText
            FROM notify_event e
            LEFT JOIN notify_route_extension r ON r.extension = e.payload->>'extid' AND r.enabled
            LEFT JOIN LATERAL (
                SELECT summary, note FROM phone_call_note
                WHERE event_id = e.id ORDER BY created_at DESC LIMIT 1
            ) n ON true
            WHERE e.type = 'phone.ring'
              AND ((@IsShort AND e.payload->>'extid' = @Tail)
                   OR (NOT @IsShort AND position(@Tail in regexp_replace(coalesce(e.payload->>'phone',''), '[^0-9]', '', 'g')) > 0))
            ORDER BY e.created_at DESC
            LIMIT 1
            """;
        return await conn.QueryFirstOrDefaultAsync<PhoneLastCallDto>(sql, new { Tail = tail, IsShort = isShort });
    }

    public async Task<List<PhoneCallHistoryDto>> GetCallHistoryAsync(string tail, bool isShort, int limit = 30)
    {
        using var conn = _dbFactory.CreateConnection();
        var sql = """
            SELECT e.id AS EventId, e.type AS Type,
                   e.payload->>'phone' AS Phone, e.payload->>'extid' AS Extid,
                   r.target_user AS Assignee, e.payload->>'result' AS Result,
                   CASE WHEN e.payload->>'duration' ~ '^\d+$' THEN (e.payload->>'duration')::int END AS Duration,
                   (e.payload->>'recording') IS NOT NULL AS HasRecording,
                   e.created_at AS CreatedAt
            FROM notify_event e
            LEFT JOIN notify_route_extension r ON r.extension = e.payload->>'extid' AND r.enabled
            WHERE e.type IN ('phone.ring', 'phone.outbound')
              AND ((@IsShort AND e.payload->>'extid' = @Tail)
                   OR (NOT @IsShort AND position(@Tail in regexp_replace(coalesce(e.payload->>'phone',''), '[^0-9]', '', 'g')) > 0))
            ORDER BY e.created_at DESC
            LIMIT @Limit
            """;
        return (await conn.QueryAsync<PhoneCallHistoryDto>(sql, new { Tail = tail, IsShort = isShort, Limit = limit })).ToList();
    }
}
