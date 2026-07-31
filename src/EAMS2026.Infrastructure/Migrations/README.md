# EAMS2026 数据库迁移文件说明

## 目录结构

此目录包含两种迁移文件：

### 合并后的新文件（7 个）

| 文件 | 合并来源 | 说明 |
|---|---|---|
| `001_CoreSchema.sql` | 原 001~007 | 核心表 + 消息 + 仪表盘 + 数据权限，建表即最终形态 |
| `002_AttendanceSchema.sql` | 原 008~018 | 考勤表 + HWATT/钉钉同步表，跳过废弃表，含所有列 |
| `003_AttendancePermissions.sql` | 原 010b+011+015 | 考勤模块菜单 + 子页面 + 按钮权限 |
| `004_AttendanceDataFix.sql` | 原 016+017+019+020+021 | 考勤数据去重、自动映射、序列修复 |
| `005_ReportSchema.sql` | 原 022~043 | 报表表 + ERP 设置表 + 透视表/视图配置 |
| `006_ReportPermissions.sql` | 原 024+026+027+032+042 | 报表权限（erp-report:* 格式） |
| `007_ErpVouchModify.sql` | 原 030~033+042 | ERP 单据修改表 + 权限 + ERP 设置子菜单权限 |

### 保留的独立文件

| 文件 | 说明 |
|---|---|
| `012_ImportLegacyData.sql` | 历史考勤数据导入（保持独立） |
| `013_ImportLegacyEventDeclareds.sql` | 历史事件申报导入 |
| `013_ImportUsersAndEmployees.sql` | 历史用户/员工导入 |
| `044_SignFormTables.sql` | 签呈审批模块（未开发完成，保持不动） |
| `045_SignFormPermissions.sql` | 签呈权限 |
| `046_SignFormContactMapping.sql` | 签呈联系人映射 |
| `Seed_TestPermissions.sql` | 测试权限数据（`test:*` 前缀） |

## 合并后已删除的中间文件

以下文件的内容已被吸收到上述 7 个合并文件中，不再需要：

`006`, `007`, `010_AlterAttendanceEmployees`, `010_AttendancePermissions`,
`011`, `015`, `018`, `024`, `025`, `026`, `027`, `028`, `029`,
`031`, `032`, `033`, `034`, `035`, `036`, `037`, `038`, `039`,
`040`, `041`, `042`, `043`, `AddDefaultTabToReport`

## 迁移执行顺序

```
001_CoreSchema.sql       → 基础框架
002_AttendanceSchema.sql → 考勤表结构
003_AttendancePermissions.sql → 考勤权限（依赖 001 的 sys_permissions）
004_AttendanceDataFix.sql → 数据修复（依赖 001+002 的表）
005_ReportSchema.sql     → 报表表结构
006_ReportPermissions.sql → 报表权限（依赖 001 的 sys_permissions）
007_ErpVouchModify.sql   → ERP 单据表 + 权限（依赖 001 的 sys_permissions）
```

签呈模块和种子数据按需执行。