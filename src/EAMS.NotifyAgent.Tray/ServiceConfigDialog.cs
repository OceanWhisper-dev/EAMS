using System.ComponentModel;
using System.Diagnostics;
using System.Net.WebSockets;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Text.Json.Nodes;

namespace EAMS.NotifyAgent.Tray;

/// <summary>
/// 编辑服务配置对话框：改中间件连接/令牌/机器/分机/工号/管道名 → 测试连接 → 保存 → 重启服务（UAC）。
/// 配置文件 = 服务安装目录 appsettings.json（..\service\appsettings.json）。
/// </summary>
public class ServiceConfigDialog : Form
{
    private readonly string _settingsPath;
    private readonly TextBox _serverUrl = NewField();
    private readonly TextBox _token = NewField();
    private readonly TextBox _machine = NewField();
    private readonly TextBox _extensions = NewField();
    private readonly TextBox _user = NewField();
    private readonly TextBox _pipeName = NewField();
    private readonly Label _result = new() { AutoSize = true, MaximumSize = new Size(560, 0), ForeColor = Color.DimGray };
    private readonly Button _testBtn = CreateButton("测试连接");
    private readonly Button _saveBtn = CreateButton("保存并重启服务");
    private readonly Button _cancelBtn = CreateButton("取消", DialogResult.Cancel);

    public ServiceConfigDialog()
    {
        _settingsPath = Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "service", "appsettings.json"));
        _token.UseSystemPasswordChar = true;

        Text = "编辑服务配置（EAMS.NotifyAgent）";
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        MinimizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        Font = new Font("Microsoft YaHei UI", 9F);

        var rows = new (string Label, TextBox Box)[]
        {
            ("中间件地址", _serverUrl),
            ("接入口令", _token),
            ("机器名", _machine),
            ("分机号（逗号分隔）", _extensions),
            ("工号", _user),
            ("管道名", _pipeName)
        };

        var grid = new TableLayoutPanel
        {
            Dock = DockStyle.Fill,
            ColumnCount = 2,
            RowCount = rows.Length + 1,
            Padding = new Padding(12, 12, 12, 4)
        };
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 140));
        grid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        for (var i = 0; i < rows.Length; i++)
        {
            grid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
            grid.Controls.Add(new Label { Text = rows[i].Label, AutoSize = true, Anchor = AnchorStyles.Left, Margin = new Padding(3, 8, 6, 3) }, 0, i);
            grid.Controls.Add(rows[i].Box, 1, i);
        }
        grid.RowStyles.Add(new RowStyle(SizeType.AutoSize));
        grid.Controls.Add(_result, 1, rows.Length);

        _testBtn.Click += OnTestClick;
        _saveBtn.Click += OnSaveClick;

        var buttons = new FlowLayoutPanel
        {
            Dock = DockStyle.Bottom,
            FlowDirection = FlowDirection.RightToLeft,
            Padding = new Padding(12, 4, 12, 10)
        };
        buttons.Controls.Add(_cancelBtn);
        buttons.Controls.Add(_saveBtn);
        buttons.Controls.Add(_testBtn);

        Controls.Add(grid);
        Controls.Add(buttons);
        AcceptButton = _saveBtn;
        CancelButton = _cancelBtn;

        if (!File.Exists(_settingsPath))
        {
            _result.Text = "未找到服务配置文件：" + _settingsPath + "（仅安装环境可用）";
            _result.ForeColor = Color.Firebrick;
            _testBtn.Enabled = _saveBtn.Enabled = false;
        }
        else
        {
            LoadConfig();
            _result.Text = "配置文件：" + _settingsPath;
        }
    }

    private static TextBox NewField() => new() { Dock = DockStyle.Fill };

    private static Button CreateButton(string text, DialogResult dialogResult = DialogResult.None)
        => new() { Text = text, AutoSize = true, DialogResult = dialogResult };

    // ---------- 读 / 写 ----------

    private void LoadConfig()
    {
        try
        {
            // 安装目录的服务配置为标准 JSON（无注释）；写回亦为标准 JSON
            var root = JsonNode.Parse(File.ReadAllText(_settingsPath)) as JsonObject;
            var agent = root?["Agent"] as JsonObject;
            if (agent == null) return;
            _serverUrl.Text = (string?)agent["ServerUrl"] ?? "";
            _token.Text = (string?)agent["SharedToken"] ?? "";
            _machine.Text = (string?)agent["Machine"] ?? "";
            _extensions.Text = (string?)agent["Extensions"] ?? "";
            _user.Text = (string?)agent["User"] ?? "";
            _pipeName.Text = (string?)agent["PipeName"] ?? "";
        }
        catch (Exception ex)
        {
            _result.Text = "配置文件读取失败：" + ex.Message;
            _result.ForeColor = Color.Firebrick;
        }
    }

    private bool SaveConfig(out string error)
    {
        try
        {
            var root = JsonNode.Parse(File.ReadAllText(_settingsPath)) as JsonObject
                       ?? new JsonObject();
            var agent = root["Agent"] as JsonObject ?? new JsonObject();
            agent["ServerUrl"] = _serverUrl.Text.Trim();
            agent["SharedToken"] = _token.Text.Trim();
            agent["Machine"] = _machine.Text.Trim();
            agent["Extensions"] = _extensions.Text.Trim();
            agent["User"] = _user.Text.Trim();
            agent["PipeName"] = _pipeName.Text.Trim();
            root["Agent"] = agent;
            File.WriteAllText(_settingsPath, root.ToJsonString(new JsonSerializerOptions { WriteIndented = true }));
            error = "";
            return true;
        }
        catch (Exception ex)
        {
            error = ex.Message;
            return false;
        }
    }

    // ---------- 测试连接 ----------

    private async void OnTestClick(object? sender, EventArgs e)
    {
        var url = _serverUrl.Text.Trim();
        if (!Uri.TryCreate(url, UriKind.Absolute, out _))
        {
            _result.Text = "中间件地址不是合法 URL";
            _result.ForeColor = Color.Firebrick;
            return;
        }

        _testBtn.Enabled = false;
        _result.ForeColor = Color.DimGray;
        _result.Text = "测试中…";
        try
        {
            _result.Text = await TestConnectionAsync(url, _token.Text.Trim(), _machine.Text.Trim());
            _result.ForeColor = _result.Text.StartsWith("连接正常") ? Color.ForestGreen : Color.Firebrick;
        }
        catch (Exception ex)
        {
            _result.Text = "测试异常：" + ex.Message;
            _result.ForeColor = Color.Firebrick;
        }
        finally
        {
            _testBtn.Enabled = true;
        }
    }

    /// <summary>
    /// 真实走一遍注册握手：连接 → register（token 校验）→ 收 registered/rejected。
    /// 注册 machine 加 -cfgtest 后缀且不带 user/extensions——不占用真实会话的机器/工号/分机索引。
    /// </summary>
    private static async Task<string> TestConnectionAsync(string serverUrl, string token, string machine)
    {
        using var ws = new ClientWebSocket();
        using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(8));
        try
        {
            await ws.ConnectAsync(new Uri(serverUrl), cts.Token);
        }
        catch (Exception ex)
        {
            return "连接失败（地址不可达？）：" + ex.GetBaseException().Message;
        }

        try
        {
            var register = JsonSerializer.Serialize(new { op = "register", token, machine = machine + "-cfgtest" });
            var bytes = System.Text.Encoding.UTF8.GetBytes(register);
            await ws.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, true, cts.Token);

            var readTask = ReadSingleFrameAsync(ws, cts.Token);
            var finished = await Task.WhenAny(readTask, Task.Delay(TimeSpan.FromSeconds(8), cts.Token));
            if (finished != readTask) return "超时：服务端未回注册响应";

            using var frame = await readTask;
            if (frame == null) return "连接被服务端关闭（未回注册响应）";
            var op = frame.RootElement.TryGetProperty("op", out var opEl) ? opEl.GetString() : "";
            return op switch
            {
                "registered" => "连接正常，令牌校验通过",
                "rejected" => "令牌校验失败（SharedToken 与中间件不一致？）",
                _ => "异常响应：" + (op ?? "<空帧>")
            };
        }
        finally
        {
            try
            {
                if (ws.State == WebSocketState.Open)
                    await ws.CloseAsync(WebSocketCloseStatus.NormalClosure, "", CancellationToken.None);
            }
            catch { /* 忽略关闭异常 */ }
        }
    }

    private static async Task<JsonDocument?> ReadSingleFrameAsync(WebSocket ws, CancellationToken ct)
    {
        var buffer = new byte[16 * 1024];
        using var ms = new MemoryStream();
        while (true)
        {
            var result = await ws.ReceiveAsync(new ArraySegment<byte>(buffer), ct);
            if (result.MessageType == WebSocketMessageType.Close) return null;
            ms.Write(buffer, 0, result.Count);
            if (result.EndOfMessage) return JsonDocument.Parse(ms.ToArray());
        }
    }

    // ---------- 保存 + 重启 ----------

    private void OnSaveClick(object? sender, EventArgs e)
    {
        if (_serverUrl.Text.Trim().Length == 0 || _token.Text.Trim().Length == 0)
        {
            MessageBox.Show(this, "中间件地址与接入口令不能为空", "提示", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }

        if (!SaveConfig(out var error))
        {
            MessageBox.Show(this, "保存失败：" + error, "错误", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        // 建议先测试；未测试或测试未过时允许强制保存（用户知晓后果）
        var testedOk = _result.ForeColor == Color.ForestGreen;
        var confirm = testedOk
            ? "配置已保存。\n\n是否立即重启服务使配置生效？（需要管理员确认）"
            : "配置已保存，但连接测试未通过。\n\n仍要立即重启服务吗？（需要管理员确认）";
        if (MessageBox.Show(this, confirm, "保存并重启服务", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes)
            return;

        var cancelled = false;
        try
        {
            var psi = new ProcessStartInfo
            {
                FileName = "powershell.exe",
                Arguments = "-NoProfile -ExecutionPolicy Bypass -Command \"Restart-Service EAMS.NotifyAgent -Force\"",
                Verb = "runas", // UAC 提权：普通用户会话无权重启 LocalSystem 服务
                UseShellExecute = true
            };
            Process.Start(psi);
        }
        catch (Win32Exception ex) when (ex.NativeErrorCode == 1223) // ERROR_CANCELLED：用户取消了 UAC
        {
            cancelled = true;
        }
        catch (Exception ex)
        {
            MessageBox.Show(this, "启动重启命令失败：" + ex.Message, "错误", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        MessageBox.Show(this,
            cancelled
                ? "已取消重启。配置已保存，可稍后手动重启服务（管理员：Restart-Service EAMS.NotifyAgent）。"
                : "服务重启中…\n\n托盘与服务之间的连接会自动断开重连，无需其他操作。",
            "完成", MessageBoxButtons.OK, cancelled ? MessageBoxIcon.Information : MessageBoxIcon.Information);
    }
}
