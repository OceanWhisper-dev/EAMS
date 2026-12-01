using EAMS.Notifier.Configuration;
using Microsoft.Extensions.Options;
using Npgsql;

namespace EAMS.Notifier.Features.Phone;

/// <summary>
/// 内部来电规则缓存（60s TTL）：notify_internal_call_rule 的启用号码 → 描述映射。
/// 命中判定：来电号码与规则号码**完整匹配** → 内部来电（仅气泡提示，不弹客户信息页）。
/// 管理页改库后最迟 60s 生效，无需重启；查询失败沿用上次快照。
/// </summary>
public sealed class InternalCallRuleCache
{
    private readonly string _connStr;
    private readonly ILogger<InternalCallRuleCache> _logger;
    private readonly SemaphoreSlim _gate = new(1, 1);

    private Dictionary<string, string>? _rules;   // 号码 → 描述
    private DateTime _loadedAt;

    private static readonly TimeSpan Ttl = TimeSpan.FromSeconds(60);

    public InternalCallRuleCache(IOptions<NotifierOptions> options, ILogger<InternalCallRuleCache> logger)
    {
        _connStr = options.Value.PgConnectionString;
        _logger = logger;
    }

    /// <summary>来电号码是否命中内部规则；命中时返回描述（可能为空串）。</summary>
    public bool TryDescribe(string? phone, out string description)
    {
        description = "";
        if (string.IsNullOrWhiteSpace(phone)) return false;
        var key = phone.Trim();
        var snapshot = GetSnapshot();
        return snapshot.TryGetValue(key, out description!);
    }

    private Dictionary<string, string> GetSnapshot()
    {
        var snapshot = _rules;
        if (snapshot != null && DateTime.UtcNow - _loadedAt < Ttl) return snapshot;

        // 单飞加载；并发请求复用旧快照（首载未完成时返回空集 = 按外部来电处理）
        if (!_gate.Wait(0)) return snapshot ?? new Dictionary<string, string>();
        try
        {
            if (_rules != null && DateTime.UtcNow - _loadedAt < Ttl) return _rules;

            var dict = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
            using var conn = new NpgsqlConnection(_connStr);
            conn.Open();
            using var cmd = new NpgsqlCommand(
                "SELECT number_value, COALESCE(description, '') FROM notify_internal_call_rule WHERE enabled", conn);
            using var reader = cmd.ExecuteReader();
            while (reader.Read())
            {
                var num = reader.GetString(0).Trim();
                if (num.Length == 0) continue;
                dict[num] = reader.GetString(1).Trim();
            }

            _rules = dict;
            _loadedAt = DateTime.UtcNow;
            _logger.LogInformation("[InternalCallRule] 内部来电规则已加载 {Count} 条", dict.Count);
            return dict;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[InternalCallRule] 内部来电规则加载失败（沿用上次快照）");
            return snapshot ?? new Dictionary<string, string>();
        }
        finally
        {
            _gate.Release();
        }
    }
}
