# 测试指南

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 测试策略

| 层级 | 策略 | 工具 |
|------|------|------|
| API 层 | 手动测试（Swagger + 浏览器） | Swagger UI |
| 应用层 | 未实现单元测试 | - |
| 前端 | 手动测试（浏览器操作） | Vue DevTools |

## API 测试

开发模式访问 Swagger UI：`http://localhost:5106/swagger`

- 所有 API 端点可在线调试
- 需要先获取 JWT Token（调用 `/api/auth/login`）
- 点击「Authorize」输入 `Bearer {token}` 进行授权

## 手动验证清单

### 部署后验证

- [ ] 访问 Swagger（`/swagger`）确认 API 正常
- [ ] 登录系统，确认页面正常加载
- [ ] 测试一个核心业务流程（如新增用户、查询报表）
- [ ] 检查 SignalR 连接是否正常（考勤导入）

### 功能验证

- [ ] 用户 CRUD + 角色分配
- [ ] 考勤报表查询 + 时间范围筛选
- [ ] 单据修改（单笔 + 批量）
- [ ] ERP 报表执行 + 导出
- [ ] 消息收发
