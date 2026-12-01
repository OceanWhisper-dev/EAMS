// 统一全局 using（csproj 重写后模板隐式引入丢失）
global using Microsoft.Extensions.DependencyInjection;
global using Microsoft.Extensions.Hosting;
global using Microsoft.Extensions.Logging;
global using System.Net.WebSockets;
global using EAMS.Notifier.Configuration;
global using EAMS.Notifier.Contracts;
// 公共框架（Core）
global using EAMS.Notifier.Core.Dispatch;
global using EAMS.Notifier.Core.Gateway;
global using EAMS.Notifier.Core.Routing;
global using EAMS.Notifier.Core.Storage;
// 功能模块（Features）
global using EAMS.Notifier.Features.Phone;
global using EAMS.Notifier.Features.BillAlert;
