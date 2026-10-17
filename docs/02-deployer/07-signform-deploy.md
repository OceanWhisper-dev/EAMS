# 签呈模块发布部署方案

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-29

---

## 1. 部署范围

签呈审批模块（oa-signform）包含以下变更：

| 类别 | 内容 | 说明 |
|------|------|------|
| **后端代码** | `EAMS2026.Api` + `EAMS2026.Application` + `EAMS2026.Infrastructure` | 控制器、服务、仓储 |
| **前端代码** | `EAMS2026.Web` | 签呈页面、API、组件 |
| **数据库迁移** | `054` ~ `058` | 系统配置表、权限、签呈编码、业务日期、附件表 |
| **种子数据** | 权限点、系统配置默认值 | 管理员授权、Add/Fax/Tel 默认值 |

> **其他模块**（考勤、报表、ERP辅助、系统管理）的代码和数据库**已发布部署**，本次只部署签呈模块。

---

## 2. 部署前提

- [ ] 后端服务器可访问 PostgreSQL 数据库
- [ ] 前端服务器（或代理）已配置
- [ ] 当前运行版本为 v0.8.26290.08012 或更高（v0.8 起启用新版本号格式）
- [ ] 数据库已运行过 `001`~`053` 迁移脚本
- [ ] 备份当前数据库（`pg_dump`）
- [ ] 备份当前前端 dist 目录

---

## 3. 数据库迁移

### 3.1 备份数据库

```bash
pg_dump -h localhost -U postgres -d eams2026 -F c -f eams2026_backup_$(date +%Y%m%d).dump
```

### 3.2 按顺序执行迁移脚本

迁移脚本位于 `src/EAMS2026.Infrastructure/Migrations/`，签呈模块已合并为 `004_OaSignForm_Schema.sql`（结构）和 `004_OaSignForm_Data.sql`（权限/模板种子），系统配置在 `001_System_Data.sql`：

```bash
# 系统配置表 + 签呈默认值（原 054）
psql -h localhost -U postgres -d eams2026 -f 001_System_Data.sql

# 签呈结构（原 044~058 合并：表/列/函数/附件）
psql -h localhost -U postgres -d eams2026 -f 004_OaSignForm_Schema.sql

# 签呈权限更新 + 模板种子（原 045/051/053/055 合并）
psql -h localhost -U postgres -d eams2026 -f 004_OaSignForm_Data.sql
```

### 3.3 验证迁移

```sql
-- 检查表结构
SELECT table_name FROM information_schema.tables 
WHERE table_schema = 'public' AND table_name LIKE 'oa_%' OR table_name = 'sys_config';

-- 检查权限
SELECT code, name FROM sys_permissions WHERE code LIKE 'oa-signform%';

-- 检查配置
SELECT config_key, config_value FROM sys_config WHERE config_key LIKE 'sign_%';
```

---

## 4. 后端部署

### 4.1 编译发布

```bash
# 使用指定 .NET 8 SDK
"D:/Scoop/apps/dotnet8-sdk/current/dotnet.exe" publish src/EAMS2026.Api/EAMS2026.Api.csproj \
  -c Release \
  -o ./publish \
  --self-contained false
```

### 4.2 部署文件

将 `./publish/` 目录下的文件复制到服务器部署目录：

| 文件/目录 | 说明 |
|-----------|------|
| `EAMS2026.Api.dll` | API 主程序 |
| `EAMS2026.Application.dll` | 应用层 |
| `EAMS2026.Infrastructure.dll` | 基础设施层 |
| `EAMS2026.Domain.dll` | 领域层 |
| `appsettings.json` | 配置文件（需按环境配置） |
| `wwwroot/` | 静态文件（前端 dist） |

### 4.3 重启服务

```bash
# systemd
sudo systemctl restart eams-api

# 或 IIS
iisreset

# 或直接进程管理
pm2 restart eams-api
```

### 4.4 验证后端

```bash
# 健康检查
curl http://localhost:5000/api/health

# 测试签呈 API
curl -H "Authorization: Bearer <token>" http://localhost:5000/api/oa/sign-forms?page=1\&pageSize=10
```

---

## 5. 前端部署

### 5.1 编译

```bash
cd src/EAMS2026.Web
npm install
npm run build
```

### 5.2 部署文件

将 `dist/` 目录下的文件复制到 Web 服务器的静态文件目录。

### 5.3 Nginx 配置参考

```nginx
server {
    listen 80;
    server_name eams2026.example.com;

    # 静态文件
    root /var/www/eams2026/dist;
    index index.html;

    # SPA 路由
    location / {
        try_files $uri $uri/ /index.html;
    }

    # API 代理
    location /api/ {
        proxy_pass http://localhost:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header Authorization $http_authorization;
        proxy_pass_header Authorization;

        # WebSocket
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

---

## 6. 部署后验证清单

### 6.1 功能验证

- [ ] 登录系统，能看到签呈菜单
- [ ] 新建签呈（选择客户、填写内容、保存）
- [ ] 签呈列表中显示正确数据（日期显示业务日期）
- [ ] 查看签呈详情
- [ ] 编辑签呈（草稿状态）
- [ ] 提交审批
- [ ] 审批通过/驳回（含附件上传、下载）
- [ ] 签呈编码格式正确（经办人+J/W+日期+流水）
- [ ] 默认值设置页面正常
- [ ] 同步默认模板功能正常

### 6.2 权限验证

- [ ] 查看签呈列表（`oa-signform:view`）
- [ ] 新建/编辑/复制签呈（`oa-signform:create`）
- [ ] 审批签呈（`oa-signform:approve`）
- [ ] 删除签呈（`oa-signform:delete`）
- [ ] 模板管理（`oa-signform:template`）
- [ ] 无权限用户看不到对应按钮

### 6.3 数据验证

- [ ] 新建签呈后 `oa_sign_form` 表有记录
- [ ] `form_date` 字段正确填充
- [ ] 上传附件后 `oa_sign_form_attachment` 表有记录
- [ ] 权限数据完整

---

## 7. 回滚方案

### 7.1 代码回滚

```bash
git revert HEAD --no-commit
# 或恢复到发布前的 tag
git checkout <previous-tag>
```

### 7.2 数据库回滚

```bash
# 如果已备份
pg_restore -h localhost -U postgres -d eams2026 -c eams2026_backup_$(date +%Y%m%d).dump

# 或手动回滚（谨慎操作）
-- 删除新表
DROP TABLE IF EXISTS oa_sign_form_attachment;
DROP TABLE IF EXISTS sys_config;

-- 删除新增权限
DELETE FROM sys_role_permissions WHERE permission_id IN (
    SELECT id FROM sys_permissions WHERE code IN ('oa-signform:view', 'oa-signform:delete')
);
DELETE FROM sys_permissions WHERE code IN ('oa-signform:view', 'oa-signform:delete');

-- 删除新增列
ALTER TABLE oa_sign_form DROP COLUMN IF EXISTS form_date;

-- 恢复旧编码函数（需要重新创建 049 版本函数）
DROP FUNCTION IF EXISTS generate_oa_company_code(TEXT, TEXT, TEXT, DATE);
```

### 7.3 验证回滚

- [ ] 回滚后系统功能正常
- [ ] 签呈模块不可见（如有必要）
- [ ] 其他模块不受影响

---

## 8. 注意事项

1. **迁移脚本幂等性**：所有迁移脚本使用 `IF NOT EXISTS` / `ON CONFLICT DO NOTHING`，重复执行安全
2. **签呈编码函数**：`004_OaSignForm_Schema.sql` 内置的编码函数会先 DROP 旧函数再重建（原 056 逻辑）
3. **增量更新**：已有数据库只需执行新增的模块合并文件（如 `004_OaSignForm_Schema.sql` / `004_OaSignForm_Data.sql`），无需重复执行旧拆分脚本
4. **全新部署**：按 `05-database-init.md` 顺序执行全部模块文件即可一次完成建表
