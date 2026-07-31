# EAMS2026 项目全貌

> 属于：05-llm | 类型：evergreen | 最后更新：2026-07-02

---

## 项目概览

| 项目 | 内容 |
|------|------|
| 项目名 | EAMS2026 企业管理系统 |
| 版本 | v0.5.2026.0730 |
| 架构 | .NET 8 + Vue 3 + PostgreSQL |
| 代码路径 | `D:\Codes\Projects\eams2026\src` |

## 目录结构

```
src/
├── EAMS2026.Api/                    # API 层
│   ├── Controllers/                 # REST API 控制器
│   │   ├── Attendance/              # 考勤管理
│   │   ├── Erp/                     # ERP 辅助
│   │   ├── System/                  # 系统管理
│   │   └── BaseController.cs        # 控制器基类
│   ├── Hubs/                        # SignalR Hub
│   │   └── ImportHub.cs             # 考勤导入进度推送
│   ├── Middleware/                   # 中间件
│   │   ├── ExceptionMiddleware.cs   # 全局异常捕获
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
│   │   ├── Erp/                     # ERP 服务
│   │   └── System/                  # 系统管理服务
│   └── DependencyInjection.cs       # DI 注册
│
├── EAMS2026.Domain/                 # 领域层
│   ├── Entities/                    # 实体定义
│   │   ├── Attendance/              # 考勤实体
│   │   ├── Erp/                     # ERP 实体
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
│   │   ├── DynamicDataEngine.cs     # 动态 SQL 查询引擎
│   │   ├── BackgroundTaskService.cs # 后台任务队列
│   │   ├── DingTalkService.cs       # 钉钉集成
│   │   └── HwattImportService.cs    # HWATT 考勤导入
│   ├── Authorization/              # 权限授权
│   │   ├── PermissionHandler.cs
│   │   ├── PermissionRequirement.cs
│   │   └── RequirePermissionAttribute.cs
│   ├── Migrations/                  # SQL 迁移脚本（43 个）
│   └── DependencyInjection.cs       # DI 注册
│
└── EAMS2026.Web/                    # 前端 SPA
    └── src/
        ├── api/                     # API 调用（6 个文件）
        ├── views/                   # 页面组件
        │   ├── system/              # 系统管理（8 个页面）
        │   ├── attendance/          # 考勤管理（8 个页面）
        │   ├── erp/                 # ERP 单据修改（4 个页面）
        │   ├── report/              # ERP 报表（5 个页面）
        │   ├── message/             # 消息（3 个页面）
        │   └── test/                # 测试（3 个页面）
        ├── router/                  # Vue Router 配置
        ├── stores/                  # Pinia 状态管理
        ├── composables/             # 组合式函数
        ├── directives/              # 自定义指令
        ├── components/              # 公共组件
        └── utils/                   # 工具函数
```
