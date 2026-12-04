namespace EAMS2026.Application.Common.Modules;

/// <summary>
/// 各业务模块声明的权限策略码（与前端权限编码保持一致）。
/// Program.cs 汇总后统一注册 Policy；新增模块只需在本类声明自己的权限码，无需改动 Program.cs。
/// </summary>
public static class ModulePermissionCodes
{
    /// <summary>基础框架：组织、员工、账号、角色、权限、字典、消息、日志、仪表盘、数据权限、系统配置</summary>
    public static readonly string[] System =
    {
        "department", "employee", "user", "role", "permission", "dict",
        "dashboard-config", "operation-log", "message", "data-permission",
        "system-config"
    };

    /// <summary>考勤模块（模块级 + 按钮级细粒度码；DB 权限点见 basedata/attendance_data.sql）</summary>
    public static readonly string[] Attendance =
    {
        "attendance",
        "attendance:import", "attendance:import-all",
        "attendance:print", "attendance:export"
    };

    /// <summary>ERP 辅助模块（含税票模块级 + 菜单/按钮级细粒度码）</summary>
    public static readonly string[] Erp =
    {
        "erp-report", "erp-vouchmodify", "erp-settings", "erp_tax",
        // ERP 设置：数据源配置 / 业务员对照（菜单级，写操作强制校验）
        "erp-settings:datasource", "erp-settings:salesperson",
        // 发货单删除保护：菜单级 + 切换按钮级
        "erp-deldispatch", "erp-deldispatch:toggle",
        // 税票管理：菜单级（页面可见性）
        "erp_tax:import", "erp_tax:query", "erp_tax:verify", "erp_tax:dispatch",
        // 批量开票：按钮级（挂 erp_tax:dispatch 下，写操作强制校验）
        "erp_tax:batch-invoice", "erp_tax:batch-invoice:generate",
        "erp_tax:batch-invoice:export", "erp_tax:batch-invoice:template",
        "erp_tax:batch-invoice:base-data",
        "erp_tax:batch-invoice:base-data:clear",
        // 发货签回（Web 化迁移自 WinFormsErpDispatchSignback）：容器级 + 子菜单/按钮级
        "erp_dispatch", "erp_dispatch:assign", "erp_dispatch:signback",
        "erp_dispatch:query", "erp_dispatch:over", "erp_dispatch:report",
        "erp_dispatch:operator",
        // EAI 数据交换（Web 化迁移自 EAIExchange_0.3）：菜单级 + 页面内分区按钮级
        "erp_eai", "erp_eai:query", "erp_eai:import", "erp_eai:config"
    };

    /// <summary>OA 模块（签呈：菜单级 + 写操作按钮级码；DB 权限点见 basedata/oa_data.sql）</summary>
    public static readonly string[] Oa =
    {
        "oa-signform",
        "oa-signform:create", "oa-signform:approve",
        "oa-signform:delete", "oa-signform:template",
        "oa-signform:print-templates", "oa-signform:settings",
        "oa-signform:contact"
    };

    /// <summary>通知/告警模块（【通知模块独立分割标志】权限码独立成组，随模块整体迁移）</summary>
    public static readonly string[] Notify =
    {
        "notify:route:view", "notify:route:manage"
    };

    /// <summary>PDF 工具箱（XCPDF 内嵌静态工具）：菜单级 + 管理级（升级/上传/切换/删除）</summary>
    public static readonly string[] PdfTool =
    {
        "pdf-tool", "pdf-tool:manage"
    };

    /// <summary>全部权限码（按模块汇总）</summary>
    public static string[] All => System.Concat(Attendance).Concat(Erp).Concat(Oa).Concat(Notify).Concat(PdfTool).ToArray();
}
