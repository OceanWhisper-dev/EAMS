using EAMS.NotifyAgent.Service;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Logging.EventLog;
using Microsoft.Extensions.Options;

var builder = Host.CreateApplicationBuilder(args);
builder.Services.Configure<AgentOptions>(builder.Configuration.GetSection("Agent"));
builder.Services.AddHostedService<WsClientService>();
builder.Services.AddHostedService<TrayGuardService>(); // 托盘监视：通知助手退出后在用户会话自动拉起

// Windows 服务运行（sc.exe 注册）；控制台调试时直接运行
builder.Services.AddWindowsService(o => o.ServiceName = "EAMS.NotifyAgent");

// Windows 事件日志（"应用程序和服务日志"→ EAMS.NotifyAgent）——服务无控制台，排障主通道
builder.Logging.AddEventLog(settings => settings.SourceName = "EAMS.NotifyAgent");
builder.Logging.AddFilter("System.Diagnostics.EventLog", LogLevel.Information);

var host = builder.Build();
host.Run();
