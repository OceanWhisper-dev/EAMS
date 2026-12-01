namespace EAMS.NotifyAgent.Tray;

/// <summary>
/// 托盘进程配置（与安装目录下 agent-tray.json）。
/// </summary>
public class TrayOptions
{
    /// <summary>命名管道名（与服务进程 Agent:PipeName 一致）</summary>
    public string PipeName { get; set; } = "EAMS.NotifyAgent.Tray";

    /// <summary>EAMS Web 基地址（点击弹窗拼接 ClickUrl）</summary>
    public string EamsBaseUrl { get; set; } = "http://192.168.101.32/";

    public static TrayOptions Load()
    {
        try
        {
            var path = Path.Combine(AppContext.BaseDirectory, "agent-tray.json");
            if (File.Exists(path))
                return System.Text.Json.JsonSerializer.Deserialize<TrayOptions>(
                    File.ReadAllText(path), new System.Text.Json.JsonSerializerOptions
                    {
                        PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase,
                        ReadCommentHandling = System.Text.Json.JsonCommentHandling.Skip,
                        AllowTrailingCommas = true
                    }) ?? new TrayOptions();
        }
        catch { /* 配置缺失用默认值 */ }
        return new TrayOptions();
    }
}
