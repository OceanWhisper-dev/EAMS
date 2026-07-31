# 安全设计

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 认证（Authentication）

### JWT Bearer Token

- 用户登录成功后生成 JWT Token
- Token 包含：用户 ID（`ClaimTypes.NameIdentifier`）、用户名（`ClaimTypes.Name`）、角色
- Token 有效期：默认 1440 分钟（24 小时），可配置
- Token 签名：HMAC-SHA256，密钥 ≥ 32 字符
- 无状态：服务端不存储 Session，Token 存前端 localStorage

### SignalR Token 传递

- WebSocket 不支持 Header，改为从 query string 读取 `access_token`
- 仅在 `/hubs/` 路径下启用

## 2. 授权（Authorization）

### RBAC（Role-Based Access Control）

- 用户 → 角色 → 权限 三级模型
- 权限编码示例：`department`、`employee`、`user`、`erp-report`
- 每个 Controller Action 标注 `[Authorize]` + 策略名
- 策略注册的模块编码：
  - `department`、`employee`、`user`、`role`、`permission`、`dict`
  - `dashboard-config`、`operation-log`、`message`
  - `attendance`、`data-permission`
  - `erp-report`、`erp-vouchmodify`、`erp-settings`

### 超级管理员策略

- `super_admin` 策略：`RequireRole("super_admin")`
- 拥有全部权限

## 3. 数据权限

- 通过 `DataPermissionRule` 表配置
- 支持三种数据范围：
  - `all` — 全部数据
  - `department` — 本部门及下级
  - `self` — 仅自己

## 4. API 安全

| 措施 | 实现 |
|------|------|
| CORS | 开发环境允许所有来源；生产环境白名单配置 |
| 响应压缩 | Gzip（仅限 HTTP） |
| 异常处理 | ExceptionMiddleware 统一捕获，不泄露内部细节 |
| SQL 注入防护 | 所有查询使用 Dapper 参数化 SQL |
| JWT 密钥校验 | 启动时检查密钥长度 ≥ 32 字符，为空则抛异常 |
| 密码哈希 | BCrypt 加密存储 |
