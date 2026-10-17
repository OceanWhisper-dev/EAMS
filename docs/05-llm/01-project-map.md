# EAMS2026 项目全貌

> 属于：05-llm | 类型：evergreen | 最后更新：2026-08-17

---

## 项目概览

| 项目 | 内容 |
|------|------|
| 项目名 | EAMS2026 企业管理系统 |
| 版本 | v0.8.26290.08012 |
| 架构 | .NET 8 + Vue 3 + PostgreSQL |
| 代码路径 | `D:\Codes\Projects\eams2026\src` |
| 模块 | 系统管理 / 考勤 / ERP 辅助（单据修改·报表·税票）/ OA 签呈 / 消息 / 仪表盘 |

## 目录结构

```
src/
├── EAMS2026.Api/                    # API 层
│   ├── Controllers/                 # REST API 控制器
│   │   ├── Attendance/              # 考勤管理
│   │   ├── Erp/                     # ERP 辅助（单据修改/报表/税票/批量开票/发货单删除保护）
│   │   ├── Oa/                      # OA 签呈（签呈/模板/附件/打印/联系人映射）
│   │   ├── System/                  # 系统管理（认证/部门/员工/用户/角色/权限/字典/仪表盘/配置）
│   │   └── BaseController.cs        # 控制器基类
│   ├── Hubs/                        # SignalR Hub
│   │   └── ImportHub.cs             # 考勤导入进度推送
│   ├── Middleware/                   # 中间件
│   │   ├── ExceptionMiddleware.cs   # 全局异常捕获（PostgresException SqlState 映射）
│   │   └── OperationLogMiddleware.cs # 操作日志记录
│   ├── JsonConverters/              # JSON 序列化配置
│   └── Program.cs                   # 应用入口
│
├── EAMS2026.Application/            # 应用层
│   ├── Common/                      # 公共 DTO + 接口定义
│   │   ├── Dtos.cs                  # 认证/用户等通用 DTO
│   │   ├── AttendanceDtos.cs        # 考勤相关 DTO
│   │   └── Interfaces/              # 服务接口
│   ├── Services/                    # 业务逻辑实现
│   │   ├── Attendance/              # 考勤服务
│   │   ├── Erp/                     # ERP 服务（报表/税票/单据修改/数据权限）
│   │   ├── Oa/                      # 签呈服务（SignForm/打印）
│   │   └── System/                  # 系统管理服务（Auth/Message/DataPermission 等）
│   └── DependencyInjection.cs       # DI 注册
│
├── EAMS2026.Domain/                 # 领域层
│   ├── Entities/                    # 实体定义
│   │   ├── Attendance/              # 考勤实体
│   │   ├── Erp/                     # ERP 实体
│   │   ├── Oa/                      # 签呈实体
│   │   ├── Report/                  # 报表实体
│   │   └── System/                  # 系统管理实体
│   ├── DTOs/                        # 数据传输对象
│   │   ├── Erp/                     # ERP DTO
│   │   ├── Report/                  # 报表 DTO
│   │   └── System/                  # 系统 DTO
│   ├── Enums/                       # 枚举
│   ├── Interfaces/                  # 仓储接口
│   └── Common/                      # 公共模型
│
├── EAMS2026.Infrastructure/         # 基础设施层
│   ├── Data/                        # 数据访问
│   │   ├── DbConnectionFactory.cs   # PostgreSQL 连接工厂
│   │   ├── ErpConnectionFactory.cs  # U8 ERP 连接工厂
│   │   ├── HwattConnectionFactory.cs# HWATT 连接工厂
│   │   └── Repositories/           # 仓储实现
│   ├── Services/                    # 工具服务
│   │   ├── Erp/                     # ERP 服务
│   │   │   ├── ReportService.cs
│   │   │   └── ReportSqlEngine.cs
│   │   ├── ExcelService.cs          # Excel 导入导出
│   │   ├── JwtService.cs            # JWT Token 服务
│   │   ├── PrintService.cs          # PDF 打印
│   │   ├── DynamicDataEngine.cs     # 动态 SQL 查询引擎（含 SSRF/SQL 注入防护）
│   │   ├── BackgroundTaskService.cs # 后台任务队列
│   │   ├── DingTalkService.cs       # 钉钉集成
│   │   └── HwattImportService.cs    # HWATT 考勤导入
│   ├── Authorization/              # 权限授权
│   │   ├── PermissionHandler.cs
│   │   ├── PermissionRequirement.cs
│   │   └── RequirePermissionAttribute.cs
│   ├── Migrations/                  # SQL 迁移（三类：schema/ + basedata/ 初始部署，currentdata/ 业务数据；编号迁移 001-026 作增量）
│   └── DependencyInjection.cs       # DI 注册
│
└── EAMS2026.Web/                    # 前端 SPA
    └── src/
        ├── api/                     # API 调用（含 report/system 类型增强）
        ├── views/                   # 页面组件
        │   ├── system/              # 系统管理（8 个页面）
        │   ├── attendance/          # 考勤管理（8 个页面）
        │   ├── erp/                 # ERP（单据修改/税票）
        │   ├── report/              # ERP 报表（ReportViewer 拆分 + useReportViewer composable）
        │   ├── oa/                  # OA 签呈（列表/设计器/审批/模板）
        │   ├── message/             # 消息（3 个页面）
        │   └── test/                # 测试（3 个页面）
        ├── router/                  # 半数据驱动路由：componentMap（path→组件）+ dynamicRoutes（my-menu 动态安装）+ index.ts（守卫 meta.permission 校验）
        ├── stores/                  # Pinia 状态管理
        ├── composables/             # 组合式函数（useReportViewer/useReportCache/useSalespersonScope）
        ├── directives/              # 自定义指令（v-permission）
        ├── components/              # 公共组件
        └── utils/                   # 工具函数（request/print/date）
```

## 关键功能（v0.6）

| 模块 | 功能 |
|------|------|
| 报表 | 字段配置「汇总方式」下拉（sum/count/month_count/avg/max/min）；数据表下方显示 `汇总(当前页/总量)`；日期快捷项（本年/本月/上月/近7天/近30天）；透视表旧格式兼容 |
| 数据库备份（DB-BACKUP） | 系统设置 → 数据库备份：定时/手动 pg_dump（方案 A：由 PG 所在 LXC 经 SSH 远程执行，lxc131 仅控制流转）；下载（scp 拉回）；历史恢复/跨环境恢复（上传 .dump → pg_restore --list 检查 → 确认恢复）；备份并发互斥（SemaphoreSlim）；上传文件随保留策略清理 |
| 安全 | 消息回复越权修复（GetByIdForUserAsync）；仪表盘 SSRF/SQL 注入防护；10 控制器补 [ApiController]；ExceptionMiddleware SqlState 映射 |
| SQL 脚本 | 三类：schema/（DDL）+ basedata/（权限/种子）初始部署必执行；currentdata/（业务数据）按需导入 |
