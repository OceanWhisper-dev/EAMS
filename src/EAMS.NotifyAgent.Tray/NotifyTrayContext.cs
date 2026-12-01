using System.Text.Json;
using EAMS.Notifier.Contracts;

namespace EAMS.NotifyAgent.Tray;

/// <summary>
/// 托盘主逻辑：NotifyIcon 常驻 + 命名管道收事件 → 气泡通知。
/// 点击气泡：来电/告警都打开 EAMS Web（EamsBaseUrl + ClickUrl）。
/// </summary>
public sealed class NotifyTrayContext : ApplicationContext
{
    private readonly NotifyIcon _icon;
    private readonly TrayOptions _options;
    private readonly PipeClient _pipe;
    private int _busy; // 防重入标志（气泡点击期间）

    public NotifyTrayContext()
    {
        _options = TrayOptions.Load();
        _icon = new NotifyIcon
        {
            Icon = System.Drawing.SystemIcons.Information,
            Text = "EAMS 通知助手",
            Visible = true
        };
        var menu = new ContextMenuStrip();
        menu.Items.Add("打开 EAMS", null, (_, _) => OpenUrl(_options.EamsBaseUrl));
        menu.Items.Add("编辑服务配置", null, (_, _) =>
        {
            using var dlg = new ServiceConfigDialog();
            dlg.ShowDialog();
        });
        menu.Items.Add(new ToolStripSeparator());
        menu.Items.Add("退出托盘（服务将继续运行，稍后自动拉起）", null, (_, _) => ExitThread());
        _icon.ContextMenuStrip = menu;
        _icon.DoubleClick += (_, _) => OpenUrl(_options.EamsBaseUrl);
        _icon.BalloonTipClicked += OnBalloonClicked;

        _pipe = new PipeClient(_options.PipeName, ShowEvent);
        _pipe.Start();
    }

    private NotifyEvent? _lastEvent;

    private void ShowEvent(NotifyEvent e)
    {
        // 静默事件（外呼等仅入库记录）：不弹气泡
        if (IsPayloadFlag(e, "silent"))
            return;

        // 接通事件（autoOpen）：直接打开来电信息页，不走气泡（点击弹窗的交互由接听动作替代）
        if (IsPayloadFlag(e, "autoOpen") && !string.IsNullOrEmpty(e.ClickUrl))
        {
            OpenUrl(BuildEamsUrl(e.ClickUrl));
            return;
        }

        _lastEvent = e;
        var icon = e.Priority switch
        {
            NotifyPriorities.Alert => ToolTipIcon.Error,
            NotifyPriorities.Warn => ToolTipIcon.Warning,
            _ => ToolTipIcon.Info
        };
        _icon.BalloonTipTitle = e.Title;
        _icon.BalloonTipText = e.Body ?? e.Title;
        _icon.ShowBalloonTip(10_000);
    }

    /// <summary>读取 payload 布尔旗标（autoOpen=接通弹页 / silent=外呼静默入库）</summary>
    private static bool IsPayloadFlag(NotifyEvent e, string name)
    {
        try
        {
            return !string.IsNullOrEmpty(e.Payload) &&
                   JsonDocument.Parse(e.Payload).RootElement.TryGetProperty(name, out var v) &&
                   v.ValueKind == JsonValueKind.True;
        }
        catch { return false; }
    }

    /// <summary>拼 EAMS 页面完整地址（BaseUrl + 相对路由）</summary>
    private string BuildEamsUrl(string clickUrl)
    {
        return string.IsNullOrEmpty(clickUrl)
            ? _options.EamsBaseUrl
            : _options.EamsBaseUrl.TrimEnd('/') + (clickUrl.StartsWith('/') ? clickUrl : "/" + clickUrl);
    }

    private void OnBalloonClicked(object? sender, EventArgs args)
    {
        if (Interlocked.Exchange(ref _busy, 1) == 1) return;
        try
        {
            var evt = _lastEvent;
            if (evt == null) return;
            // 内部来电等事件 ClickUrl 为空：仅气泡提示，点击不打开任何页面
            if (string.IsNullOrWhiteSpace(evt.ClickUrl)) return;
            OpenUrl(BuildEamsUrl(evt.ClickUrl));
        }
        finally
        {
            Interlocked.Exchange(ref _busy, 0);
        }
    }

    private static void OpenUrl(string url)
    {
        try
        {
            System.Diagnostics.Process.Start(new System.Diagnostics.ProcessStartInfo
            {
                FileName = url,
                UseShellExecute = true
            });
        }
        catch { /* 浏览器打开失败静默 */ }
    }

    protected override void ExitThreadCore()
    {
        _pipe.Dispose();
        _icon.Visible = false;
        _icon.Dispose();
        base.ExitThreadCore();
    }
}
