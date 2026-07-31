# 依赖注入注册表

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 应用层注册（EAMS2026.Application → AddApplication）

```csharp
// Service 注册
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
services.AddScoped<IAttendanceService, AttendanceService>();
services.AddScoped<IAttendanceCalculationService, AttendanceCalculationService>();
services.AddScoped<IDataPermissionService, DataPermissionService>();
services.AddScoped<IVouchModifyService, VouchModifyService>();
```

## 基础设施层注册（EAMS2026.Infrastructure → AddInfrastructure）

```csharp
// 连接工厂（单例）
services.AddSingleton<DbConnectionFactory>();           // PostgreSQL
services.AddSingleton<HwattConnectionFactory>();        // HWATT (SQL Server)
services.AddSingleton<ErpConnectionFactory>();          // U8 ERP (SQL Server)

// 服务
services.AddScoped<IJwtService, JwtService>();
services.AddScoped<AttendanceCalculationService>();
services.AddScoped<ExcelService>();
services.AddScoped<PrintService>();

// Repository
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
services.AddScoped<IAttendanceRepository, AttendanceRepository>();
services.AddScoped<IReportRepository, ReportRepository>();
services.AddScoped<IVouchModifyRepository, ErpVouchModifyRepository>();
services.AddScoped<IVouchModifyLogRepository, VouchModifyLogRepository>();
services.AddScoped<IHwattImportService, HwattImportService>();
services.AddScoped<IReportService, ReportService>();

// HttpClient 客户端
services.AddHttpClient<IDingTalkService, DingTalkService>();
services.AddHttpClient<DynamicDataEngine>();

// 后台任务
services.AddSingleton<BackgroundTaskService>();
services.AddHostedService(sp => sp.GetRequiredService<BackgroundTaskService>());

// Options 绑定
services.Configure<DingTalkOptions>(configuration.GetSection("DingTalk"));
services.Configure<HwattImportOptions>(configuration.GetSection("HwattImport"));
services.Configure<DashboardOptions>(configuration.GetSection("Dashboard"));
```

## 生命周期说明

| 生命周期 | 适用场景 | 示例 |
|---------|---------|------|
| Singleton | 无状态工厂、配置 | DbConnectionFactory |
| Scoped | 每次请求新建 | Service、Repository |
| Transient | 轻量无状态工具 | - |
| HostedService | 后台长时间运行 | BackgroundTaskService |
