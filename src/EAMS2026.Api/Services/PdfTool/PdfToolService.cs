using System.Text.Json;
using System.Text.RegularExpressions;

namespace EAMS2026.Api.Services.PdfTool;

/// <summary>版本清单中的单个版本条目</summary>
public record PdfToolVersionInfo(string Version, string FileName, long SizeBytes, DateTime UpdatedAt);

/// <summary>版本清单（wwwroot/tools/pdf-tool/manifest.json）</summary>
public record PdfToolManifest(string? Current, List<PdfToolVersionInfo> Versions);

public interface IPdfToolService
{
    /// <summary>读取版本清单</summary>
    Task<PdfToolManifest> GetManifestAsync();

    /// <summary>检测官网 changelog 上的最新版本号（拿不到返回 null）</summary>
    Task<string?> CheckLatestVersionAsync();

    /// <summary>上传新版本 HTML（校验内容中的版本号）</summary>
    Task<(bool Ok, string Message)> UploadAsync(Stream stream, string fileName);

    /// <summary>尝试从官网直取最新版入库；直取失败时提示走手动上传通道</summary>
    Task<(bool Ok, string Message)> UpgradeAsync();

    /// <summary>切换当前生效版本</summary>
    Task<(bool Ok, string Message)> SwitchAsync(string version);

    /// <summary>删除指定历史版本（当前生效版本不可删）</summary>
    Task<(bool Ok, string Message)> DeleteAsync(string version);
}

/// <summary>
/// 信创PDF工具箱（XCPDF）版本管理服务。
/// 纯文件操作：版本 HTML 与 manifest.json 存放在 wwwroot/tools/pdf-tool 下，
/// 不涉及数据库。任何持久化决策（保留 3 版、current 指针）都在此层完成。
/// </summary>
public partial class PdfToolService : IPdfToolService
{
    private const string SubDir = "tools/pdf-tool";
    private const string ManifestFile = "manifest.json";
    private const int MaxKeptVersions = 3;
    private const string ChangelogUrl = "https://www.xcpdf.com/changelog/";
    private const string VersionFileUrlTemplate = "https://www.xcpdf.com/download/pdf-toolbox{0}";

    private readonly IWebHostEnvironment _env;
    private readonly IHttpClientFactory _httpClientFactory;
    private readonly ILogger<PdfToolService> _logger;

    public PdfToolService(IWebHostEnvironment env, IHttpClientFactory httpClientFactory, ILogger<PdfToolService> logger)
    {
        _env = env;
        _httpClientFactory = httpClientFactory;
        _logger = logger;
    }

    private string RootDir => Path.Combine(_env.ContentRootPath, "wwwroot", SubDir);

    private string ManifestPath => Path.Combine(RootDir, ManifestFile);

    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);

    public async Task<PdfToolManifest> GetManifestAsync()
    {
        if (!File.Exists(ManifestPath))
            return new PdfToolManifest(null, new List<PdfToolVersionInfo>());
        try
        {
            var json = await File.ReadAllTextAsync(ManifestPath);
            var manifest = JsonSerializer.Deserialize<PdfToolManifest>(json, JsonOptions);
            if (manifest != null)
                return manifest;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "PdfTool manifest.json 读取失败，按空清单处理");
        }
        return new PdfToolManifest(null, new List<PdfToolVersionInfo>());
    }

    private async Task SaveManifestAsync(PdfToolManifest manifest)
    {
        Directory.CreateDirectory(RootDir);
        var json = JsonSerializer.Serialize(manifest, JsonOptions);
        await File.WriteAllTextAsync(ManifestPath, json);
    }

    public async Task<string?> CheckLatestVersionAsync()
    {
        try
        {
            var client = _httpClientFactory.CreateClient("PdfToolFetch");
            using var resp = await client.GetAsync(ChangelogUrl, HttpCompletionOption.ResponseHeadersRead);
            if (!resp.IsSuccessStatusCode) return null;
            var html = await resp.Content.ReadAsStringAsync();
            // 页面标题形如 "V7.4 · 44 项功能"，取第一个出现（页面按版本倒序排列）
            var m = Regex.Match(html, @"V\d+\.\d+");
            return m.Success ? m.Value : null;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "PdfTool 检测官网最新版本失败（内网环境属正常情况）");
            return null;
        }
    }

    public async Task<(bool Ok, string Message)> UploadAsync(Stream stream, string fileName)
    {
        using var ms = new MemoryStream();
        await stream.CopyToAsync(ms);
        var bytes = ms.ToArray();

        var version = ExtractVersion(bytes);
        if (version == null)
            return (false, "文件内容中未找到版本号（形如 V7.4），请确认是从官网下载的工具箱单文件 HTML");

        var fileNameError = await SaveVersionAsync(version, bytes);
        if (fileNameError != null)
            return (false, fileNameError);

        return (true, $"已入库 {version} 并设为当前版本");
    }

    public async Task<(bool Ok, string Message)> UpgradeAsync()
    {
        var latest = await CheckLatestVersionAsync();
        if (latest == null)
            return (false, "无法访问官网获取最新版本信息，请手动下载后通过上传通道入库");

        var manifest = await GetManifestAsync();
        if (manifest.Versions.Any(v => v.Version == latest))
            return (true, $"官网最新版 {latest} 已在本地，无需升级");

        var client = _httpClientFactory.CreateClient("PdfToolFetch");
        // URL 规则：V7.4 -> pdf-toolbox74（主次版本去点拼接）。规则来自官网 changelog，
        // 若官网调整路径则直取失败——此时明确提示走手动上传通道，不影响现有版本使用。
        var url = string.Format(VersionFileUrlTemplate, latest.Replace("V", "").Replace(".", ""));
        try
        {
            // 官网 nginx 按请求头分流：Accept: text/html 返回落地页；
            // Accept: application/octet-stream + 站内 Referer 才返回真实文件（302 回落地页即失败）
            using var request = new HttpRequestMessage(HttpMethod.Get, url);
            request.Headers.Accept.ParseAdd("application/octet-stream");
            request.Headers.Referrer = new Uri(ChangelogUrl);
            using var resp = await client.SendAsync(request, HttpCompletionOption.ResponseHeadersRead);
            resp.EnsureSuccessStatusCode();
            var bytes = await resp.Content.ReadAsByteArrayAsync();
            var contentVersion = ExtractVersion(bytes);
            if (contentVersion == null || contentVersion != latest)
                return (false, $"下载的文件内容校验不符（期望 {latest}，实际 {contentVersion ?? "无版本号"}），请走手动上传通道");
            var error = await SaveVersionAsync(latest, bytes);
            if (error != null)
                return (false, error);
            return (true, $"已升级到 {latest} 并设为当前版本");
        }
        catch (HttpRequestException ex)
        {
            _logger.LogWarning(ex, "PdfTool 直取 {Url} 失败", url);
            return (false, $"官网最新版为 {latest}，但服务器直取失败（内网或官网路径变化），请手动下载 {latest} 后通过上传通道入库");
        }
    }

    /// <summary>校验并保存版本文件、更新清单、清理多余旧版本。返回 null 表示成功，否则为错误消息。</summary>
    private async Task<string?> SaveVersionAsync(string version, byte[] bytes)
    {
        if (bytes.Length < 1024)
            return "文件过小，疑似非工具箱 HTML";
        var content = System.Text.Encoding.UTF8.GetString(bytes);
        if (!content.Contains("XCPDF") && !content.Contains("信创PDF"))
            return "文件内容校验失败：未包含工具箱标识，请确认从官网下载";

        Directory.CreateDirectory(RootDir);
        var filePath = Path.Combine(RootDir, $"{version}.html");
        if (File.Exists(filePath))
            File.Delete(filePath);
        await File.WriteAllBytesAsync(filePath, bytes);

        var manifest = await GetManifestAsync();
        manifest.Versions.RemoveAll(v => v.Version == version);
        manifest.Versions.Add(new PdfToolVersionInfo(version, $"{version}.html", bytes.Length, DateTime.Now));
        manifest = manifest with { Current = version, Versions = SortVersions(manifest.Versions) };
        await SaveManifestAsync(manifest);

        await PruneOldVersionsAsync(manifest);
        return null;
    }

    private async Task PruneOldVersionsAsync(PdfToolManifest manifest)
    {
        while (manifest.Versions.Count > MaxKeptVersions)
        {
            var oldest = manifest.Versions.First();
            if (oldest.Version == manifest.Current)
                break; // current 永不删除；此时说明保留期内只剩 current，跳过清理
            var path = Path.Combine(RootDir, oldest.FileName);
            if (File.Exists(path))
                File.Delete(path);
            manifest.Versions.Remove(oldest);
        }
        await SaveManifestAsync(manifest);
    }

    public async Task<(bool Ok, string Message)> SwitchAsync(string version)
    {
        var manifest = await GetManifestAsync();
        var target = manifest.Versions.FirstOrDefault(v => v.Version == version);
        if (target == null)
            return (false, $"版本 {version} 不存在");
        var filePath = Path.Combine(RootDir, target.FileName);
        if (!File.Exists(filePath))
            return (false, $"版本 {version} 的文件缺失，请重新上传");
        manifest = manifest with { Current = version };
        await SaveManifestAsync(manifest);
        return (true, $"已切换到 {version}");
    }

    public async Task<(bool Ok, string Message)> DeleteAsync(string version)
    {
        var manifest = await GetManifestAsync();
        if (manifest.Current == version)
            return (false, "该版本是当前生效版本，请先切换到其他版本再删除");
        var target = manifest.Versions.FirstOrDefault(v => v.Version == version);
        if (target == null)
            return (false, $"版本 {version} 不存在");
        var filePath = Path.Combine(RootDir, target.FileName);
        if (File.Exists(filePath))
            File.Delete(filePath);
        manifest.Versions.Remove(target);
        await SaveManifestAsync(manifest);
        return (true, $"已删除 {version}");
    }

    /// <summary>从 HTML 内容中解析版本号（V7.4 形式），取首次出现。</summary>
    private static string? ExtractVersion(byte[] bytes)
    {
        var content = System.Text.Encoding.UTF8.GetString(bytes, 0, Math.Min(bytes.Length, 64 * 1024));
        var m = Regex.Match(content, @"V\d+\.\d+");
        return m.Success ? m.Value : null;
    }

    /// <summary>按数值版本号降序排列（V7.4 > V7.10 的字符串比较会错，需数值化比较）。</summary>
    private static List<PdfToolVersionInfo> SortVersions(List<PdfToolVersionInfo> versions)
        => versions.OrderByDescending(v => ParseVersion(v.Version)).ToList();

    private static (int Major, int Minor) ParseVersion(string version)
    {
        var m = Regex.Match(version, @"(\d+)\.(\d+)");
        return m.Success ? (int.Parse(m.Groups[1].Value), int.Parse(m.Groups[2].Value)) : (0, 0);
    }
}
