# 性能优化指南

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## 1. 前端性能

### VTable

- ERP 报表的表格和透视表使用 `@visactor/vue-vtable`
- 对比 el-table：大数据量渲染性能提升明显
- 支持虚拟滚动（大数据集懒加载）

### 路由懒加载

```typescript
component: () => import('@/views/system/Department.vue')
```

所有页面组件使用动态 import，按需加载。

### 请求优化

- Axios 实例统一配置 baseURL、超时、拦截器
- 重复请求防抖（登录页）

## 2. 后端性能

### 数据库查询优化

| 技术 | 说明 |
|------|------|
| Dapper 手写 SQL | 完全控制查询计划，避免 ORM 自动生成的 N+1 |
| 参数化查询 | `= ANY(@Ids)` 替代 `IN (...)` |
| 分页查询 | LIMIT/OFFSET 分页，不返回全量数据 |
| 连接池 | PostgreSQL 连接池（Maximum Pool Size=100） |

### 响应压缩

```csharp
builder.Services.AddResponseCompression(options =>
{
    options.Providers.Add<GzipCompressionProvider>();
    options.EnableForHttps = false;
});
```

### 后台任务

- BackgroundTaskService 处理异步耗时操作
- 考勤导入通过 SignalR 实时推送进度

## 3. N+1 防护

- 所有关联查询使用 JOIN 一次性获取
- Repository 层禁止在循环中执行 SQL
- Report 模块的 DynamicDataEngine 生成的 SQL 已做 JOIN 优化
