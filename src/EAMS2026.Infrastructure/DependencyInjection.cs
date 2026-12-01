using EAMS2026.Application.Common;
using EAMS2026.Application.Common.Contracts;
using EAMS2026.Application.Common.Interfaces;
using EAMS2026.Application.Common.Interfaces.Attendance;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Application.Services.Attendance;
using EAMS2026.Domain.Interfaces;
using EAMS2026.Domain.Interfaces.Repositories;
using EAMS2026.Domain.Interfaces.Repositories.Attendance;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Domain.Interfaces.Repositories.System;
using EAMS2026.Infrastructure.Data;
using EAMS2026.Infrastructure.Data.Repositories;
using EAMS2026.Infrastructure.Data.Repositories.Attendance;
using EAMS2026.Infrastructure.Data.Repositories.Erp;
using EAMS2026.Infrastructure.Data.Repositories.System;
using EAMS2026.Infrastructure.Services;
using EAMS2026.Infrastructure.Services.Erp;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EAMS2026.Infrastructure;

public static class DependencyInjection
{
    /// <summary>
    /// 基础框架模块：组织员工、权限、字典、消息、仪表盘、数据权限、系统配置等仓储
    /// </summary>
    public static IServiceCollection AddSystemInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        services.AddScoped<IDepartmentRepository, DepartmentRepository>();
        services.AddScoped<IEmployeeRepository, EmployeeRepository>();
        services.AddScoped<IUserRepository, UserRepository>();
        services.AddScoped<IRoleRepository, RoleRepository>();
        services.AddScoped<IPermissionRepository, PermissionRepository>();
        services.AddScoped<IOperationLogRepository, OperationLogRepository>();
        services.AddScoped<IDictTypeRepository, DictTypeRepository>();
        services.AddScoped<IDictItemRepository, DictItemRepository>();
        services.AddScoped<IMessageRepository, MessageRepository>();
        services.AddScoped<IDashboardRepository, DashboardRepository>();
        services.AddScoped<IDashboardWidgetRepository, DashboardWidgetRepository>();
        services.AddScoped<IDataPermissionRepository, DataPermissionRepository>();
        services.AddScoped<ISysConfigRepository, SysConfigRepository>();
        services.AddScoped<IDbBackupRepository, DbBackupRepository>();

        // DB-BACKUP 功能：备份执行器 + 定时备份服务（每分钟检查配置，到点触发 pg_dump）
        services.AddScoped<IBackupExecutor, DatabaseBackupExecutor>();
        services.AddHostedService<DatabaseBackupService>();

        // 仪表盘配置
        services.Configure<DashboardOptions>(configuration.GetSection("Dashboard"));
        services.AddSingleton<IDashboardSettings>(sp =>
            sp.GetRequiredService<Microsoft.Extensions.Options.IOptions<DashboardOptions>>().Value);

        return services;
    }

    /// <summary>
    /// 考勤模块：HWATT/钉钉数据接入、打卡导入、考勤仓储
    /// </summary>
    public static IServiceCollection AddAttendanceInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        var hwattConnectionString = configuration.GetConnectionString("HwattConnection")
            ?? throw new InvalidOperationException("ConnectionString 'HwattConnection' not found.");

        services.AddSingleton(new HwattConnectionFactory(hwattConnectionString));
        services.AddScoped<AttendanceCalculationService>();
        services.AddScoped<IAttendanceRepository, AttendanceRepository>();
        services.AddScoped<IHwattImportService, HwattImportService>();

        // 钉钉考勤同步配置
        services.Configure<DingTalkOptions>(configuration.GetSection("DingTalk"));
        services.AddHttpClient<IDingTalkService, DingTalkService>(client =>
        {
            client.BaseAddress = new Uri("https://oapi.dingtalk.com");
        });

        // HWATT 导入配置
        services.Configure<HwattImportOptions>(configuration.GetSection("HwattImport"));
        services.AddSingleton<IHwattImportSettings>(sp =>
            sp.GetRequiredService<Microsoft.Extensions.Options.IOptions<HwattImportOptions>>().Value);

        return services;
    }

    /// <summary>
    /// ERP 辅助模块：U8 ERP 连接、报表引擎、单据修改、ERP 参照契约实现
    /// </summary>
    public static IServiceCollection AddErpInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        var erpAccountSet = configuration["ErpSettings:AccountSet"] ?? "001";
        var erpDataSourceName = configuration["ErpSettings:DataSourceName"] ?? "erp";
        // useOdbc 为 null 时按平台自动判断；开发环境可配置强制走 ODBC 路径模拟生产
        bool? erpUseOdbc = null;
        if (bool.TryParse(configuration["ErpSettings:UseOdbc"], out var useOdbc))
            erpUseOdbc = useOdbc;
        var erpOdbcDriverName = configuration["ErpSettings:OdbcDriverName"] ?? "FreeTDS";

        services.AddSingleton<ErpConnectionFactory>(sp =>
        {
            var dbFactory = sp.GetRequiredService<DbConnectionFactory>();
            return new ErpConnectionFactory(dbFactory, erpAccountSet, erpDataSourceName, erpUseOdbc, erpOdbcDriverName);
        });

        services.AddScoped<IReportRepository, ReportRepository>();
        services.AddScoped<IVouchModifyRepository, ErpVouchModifyRepository>();
        services.AddScoped<IPhoneCallRepository, ErpPhoneCallRepository>();
        services.AddScoped<IPhoneBookRepository, PhoneBookRepository>();
        services.AddScoped<INotifyEventQueryRepository, NotifyEventQueryRepository>();
        services.AddScoped<INotifyRouteAdminRepository, NotifyRouteAdminRepository>();
        services.AddScoped<IVouchModifyLogRepository, VouchModifyLogRepository>();
        services.AddScoped<IDelDispatchGuardRepository, ErpDelDispatchRepository>();
        services.AddScoped<IReportService, ReportService>();
        services.AddScoped<IErpReferenceService, SignFormErpService>();
        services.AddScoped<ISalespersonInfoProvider, SalespersonInfoService>();

        // 税票管理模块：税票仓储（PostgreSQL）+ ERP侧仓储（U8）+ Excel导入
        services.AddScoped<ITaxInvoiceRepository, TaxInvoiceRepository>();
        // 批量开票：勾选明细中间表名（开发=ufdata_008.dbo.tax_CheckingLog；生产=本库 dbo.tax_CheckingLog）
        var checkingLogTable = configuration["ErpSettings:CheckingLogTable"] ?? "ufdata_008.dbo.tax_CheckingLog";
        // 基础数据定时修复基准表名：默认在辅助库 ufdata_{账套}（辅助库原表即基准，SP 见 scripts/tax-repair-u8-sqlserver2005.sql）
        var baselineDb = $"ufdata_{erpAccountSet}";
        var goodsBaselineTable = configuration["ErpSettings:BaseDataTables:Goods"] ?? $"{baselineDb}.dbo.tax_GoodsTaxCode";
        var customerBaselineTable = configuration["ErpSettings:BaseDataTables:Customer"] ?? $"{baselineDb}.dbo.tax_CustomerInfo";
        services.AddScoped<ITaxErpRepository>(sp => new TaxErpRepository(
            sp.GetRequiredService<ErpConnectionFactory>(),
            sp.GetRequiredService<Microsoft.Extensions.Logging.ILogger<TaxErpRepository>>(),
            checkingLogTable,
            goodsBaselineTable,
            customerBaselineTable));
        services.AddScoped<ITaxExcelImportService, TaxExcelImportService>();
        // 批量开票（TaxBatchInvoice）：批次/模板/基础数据仓储 + Excel 辅助 + 服务
        services.AddScoped<ITaxBatchInvoiceRepository, TaxBatchInvoiceRepository>();
        services.AddScoped<ITaxBatchExcelService, TaxBatchExcelService>();
        // 发货签回（Web 化迁移自 WinFormsErpDispatchSignback）
        services.AddScoped<IDispatchSignbackRepository, DispatchSignbackRepository>();

        // EAI 数据交换（Web 化迁移自 EAIExchange_0.3）：配置绑定 + typed HttpClient 客户端 + PG 仓储
        services.Configure<EaiSettings>(configuration.GetSection("EaiSettings"));
        services.AddHttpClient<IEaiClient, EaiClient>();
        services.AddScoped<IEaiExchangeRepository, EaiExchangeRepository>();

        return services;
    }

    /// <summary>
    /// OA 模块：签呈相关仓储
    /// </summary>
    public static IServiceCollection AddOaInfrastructure(this IServiceCollection services)
    {
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormRepository, Data.Repositories.Oa.SignFormRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormTemplateRepository, Data.Repositories.Oa.SignFormTemplateRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormFlowRepository, Data.Repositories.Oa.SignFormFlowRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormErpLinkRepository, Data.Repositories.Oa.SignFormErpLinkRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormContactMappingRepository, Data.Repositories.Oa.SignFormContactMappingRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.IOaPrintTemplateRepository, Data.Repositories.Oa.OaPrintTemplateRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.IOaPrintLogRepository, Data.Repositories.Oa.OaPrintLogRepository>();
        services.AddScoped<Domain.Interfaces.Repositories.Oa.ISignFormAttachmentRepository, Data.Repositories.Oa.SignFormAttachmentRepository>();
        return services;
    }

    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration configuration)
    {
        var connectionString = configuration.GetConnectionString("DefaultConnection")
            ?? throw new InvalidOperationException("ConnectionString 'DefaultConnection' not found.");

        services.AddSingleton(new DbConnectionFactory(connectionString));
        services.AddScoped<IJwtService, JwtService>();

        // JWT 配置
        services.Configure<JwtSettings>(configuration.GetSection("Jwt"));
        services.AddScoped<ExcelService>();
        services.AddScoped<PrintService>();

        // 后台任务队列（同时注册为 IHostedService 和自身，供 Controller 构造函数注入）
        services.AddSingleton<BackgroundTaskService>();
        services.AddHostedService(sp => sp.GetRequiredService<BackgroundTaskService>());

        services.AddScoped<DynamicDataEngine>();
        services.AddScoped<IDynamicDataEngine>(sp => sp.GetRequiredService<DynamicDataEngine>());
        services.AddHttpClient<DynamicDataEngine>();

        // 各业务模块注册（新增模块只需在此追加一行）
        services.AddSystemInfrastructure(configuration);
        services.AddAttendanceInfrastructure(configuration);
        services.AddErpInfrastructure(configuration);
        services.AddOaInfrastructure();

        return services;
    }
}
