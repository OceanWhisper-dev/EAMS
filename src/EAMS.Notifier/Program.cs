using System.Text.Json;
using System.Text.Json.Serialization;
using EAMS.Notifier.Configuration;

var builder = Host.CreateApplicationBuilder(args);

// ---------- 公共框架（Core）配置与组件 ----------
builder.Services.Configure<NotifierOptions>(builder.Configuration.GetSection(NotifierOptions.SectionName));

// 统一 JSON 序列化（WS 帧与事件 Payload）
builder.Services.AddSingleton(new JsonSerializerOptions
{
    PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
    DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
    Encoder = System.Text.Encodings.Web.JavaScriptEncoder.UnsafeRelaxedJsonEscaping
});

builder.Services.AddSingleton<EAMS.Notifier.Core.Storage.NotifyRepository>();
builder.Services.AddSingleton<EAMS.Notifier.Features.Phone.InternalCallRuleCache>();
builder.Services.AddSingleton<EAMS.Notifier.Core.Gateway.WebSocketGateway>();
builder.Services.AddSingleton<EAMS.Notifier.Core.Routing.EventRouter>();
builder.Services.AddSingleton<EAMS.Notifier.Core.Dispatch.EventDispatcher>();
builder.Services.AddHostedService<EAMS.Notifier.Core.Gateway.WebSocketGatewayHostedService>();

// ---------- 功能一：来电弹窗（Features/Phone） ----------
builder.Services.Configure<EAMS.Notifier.Features.Phone.PbxOptions>(
    builder.Configuration.GetSection(EAMS.Notifier.Features.Phone.PbxOptions.SectionName));
builder.Services.AddSingleton<EAMS.Notifier.Features.Phone.CallResultStore>();
builder.Services.AddHostedService(sp => sp.GetRequiredService<EAMS.Notifier.Features.Phone.CallResultStore>()); // 未接扫描后台循环
builder.Services.AddHostedService<EAMS.Notifier.Features.Phone.PbxTcpAdapter>(); // 交换机 TCP 事件源

// ---------- 功能二：单据打印后修改告警（Features/BillAlert） ----------
builder.Services.Configure<EAMS.Notifier.Features.BillAlert.DispatchPollOptions>(
    builder.Configuration.GetSection(EAMS.Notifier.Features.BillAlert.DispatchPollOptions.SectionName));
builder.Services.AddSingleton<EAMS.Notifier.Features.BillAlert.ErpU8Access>(); // U8 连接访问层（ERP 数据源实时读取 + 平台分支）
builder.Services.AddHostedService<EAMS.Notifier.Features.BillAlert.DispatchPollAdapter>(); // U8 只读轮询事件源

// 事件源适配器均为独立异常隔离：单个功能崩溃不影响其他功能与网关
// Linux 下以 systemd 运行；Windows 下可用 sc.exe 注册为服务
builder.Services.AddWindowsService(o => o.ServiceName = "eams-notifier");

var host = builder.Build();
host.Run();
