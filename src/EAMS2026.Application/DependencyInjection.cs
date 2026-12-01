using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.Attendance;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.Oa;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services;
using EAMS2026.Application.Services.Attendance;
using EAMS2026.Application.Services.Erp;
using EAMS2026.Application.Services.Oa;
using EAMS2026.Application.Services.System;
using Microsoft.Extensions.DependencyInjection;

namespace EAMS2026.Application;

public static class DependencyInjection
{
    /// <summary>
    /// 基础框架模块：认证授权、组织员工、字典、消息、日志、仪表盘、系统配置、数据权限
    /// </summary>
    public static IServiceCollection AddSystemApplication(this IServiceCollection services)
    {
        services.AddSingleton<IImportTaskService, ImportTaskService>();
        services.AddScoped<IAuthService, AuthService>();
        services.AddScoped<IUserService, UserService>();
        services.AddScoped<IDepartmentService, DepartmentService>();
        services.AddScoped<IEmployeeService, EmployeeService>();
        services.AddScoped<IRoleService, RoleService>();
        services.AddScoped<IPermissionService, PermissionService>();
        services.AddScoped<IDictService, DictService>();
        services.AddScoped<IMessageService, MessageService>();
        services.AddScoped<IDashboardService, DashboardService>();
        services.AddScoped<IDashboardConfigService, DashboardConfigService>();
        services.AddScoped<IDataPermissionService, DataPermissionService>();
        services.AddScoped<IDataPermissionContext, DataPermissionContext>();
        services.AddScoped<ISysConfigService, SysConfigService>();
        services.AddScoped<IDbBackupService, DbBackupService>();
        return services;
    }

    /// <summary>
    /// 考勤模块：排班方案、班次、节假日、打卡导入、考勤计算与报表
    /// </summary>
    public static IServiceCollection AddAttendanceApplication(this IServiceCollection services)
    {
        services.AddScoped<IAttendanceService, AttendanceService>();
        services.AddScoped<IAttendanceCalculationService, AttendanceCalculationService>();
        return services;
    }

    /// <summary>
    /// ERP 辅助模块：单据修改、报表（IReportService 的实现注册在 Infrastructure 的 Erp 模块中）
    /// </summary>
    public static IServiceCollection AddErpApplication(this IServiceCollection services)
    {
        services.AddScoped<IVouchModifyService, VouchModifyService>();
        services.AddScoped<IPhoneCallService, PhoneCallService>();
        services.AddScoped<IDelDispatchGuardService, DelDispatchGuardService>();
        services.AddScoped<ITaxInvoiceService, TaxInvoiceService>();
        services.AddScoped<ITaxBatchInvoiceService, TaxBatchInvoiceService>();
        services.AddScoped<IDispatchSignbackService, DispatchSignbackService>();
        services.AddScoped<IEaiExchangeService, EaiExchangeService>();
        return services;
    }

    /// <summary>
    /// OA 模块：签呈模板、审批流、附件、打印、联系人映射
    /// </summary>
    public static IServiceCollection AddOaApplication(this IServiceCollection services)
    {
        services.AddScoped<ISignFormService, SignFormService>();
        services.AddScoped<ISignFormTemplateService, SignFormTemplateService>();
        services.AddScoped<ISignFormContactMappingService, SignFormContactMappingService>();
        services.AddScoped<IOaPrintService, OaPrintService>();
        services.AddScoped<ISignFormAttachmentService, SignFormAttachmentService>();
        return services;
    }

    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        services.AddSystemApplication();
        services.AddAttendanceApplication();
        services.AddErpApplication();
        services.AddOaApplication();
        return services;
    }
}
