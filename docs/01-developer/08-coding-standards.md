# 编码规范

> 属于：01-developer | 类型：evergreen | 最后更新：2026-07-02

---

## C# 规范

| 规则 | 要求 |
|------|------|
| 命名 | 类/方法/属性 PascalCase，参数/变量 camelCase |
| 异步 | 耗时操作使用 async/await，方法后缀 Async |
| SQL | 必须使用 Dapper 参数化查询，禁止字符串拼接 |
| 事务 | 多表操作使用事务（`using var tx = conn.BeginTransaction()`） |
| DI | 通过构造函数注入，禁止 Service Locator |
| 响应格式 | 统一使用 BaseController 的 `Success()`/`Fail()`/`ExecuteAsync()` |
| 异常 | 业务异常用 `Fail()` 返回 400，系统异常由 ExceptionMiddleware 处理 |

### 控制器模式

```csharp
[Route("api/demo")]
[Authorize]
public class DemoController : BaseController
{
    private readonly IDemoService _service;
    public DemoController(IDemoService service) => _service = service;

    [HttpGet]
    public async Task<IActionResult> Get([FromQuery] QueryParam param)
    {
        var result = await _service.GetAsync(param);
        return Success(result);
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateRequest request)
    {
        return await ExecuteAsync(() => _service.CreateAsync(request, GetUserId()));
    }
}
```

### Service 模式

```csharp
public class DemoService : IDemoService
{
    public async Task<(bool Success, string Message, T Data)> MethodAsync(...)
    {
        // 验证 → 业务处理 → 持久化 → 返回结果
    }
}
```

## TypeScript 规范

| 规则 | 要求 |
|------|------|
| 命名 | 接口/类型 PascalCase，变量/函数 camelCase |
| 类型 | 所有函数参数和返回值必须显式类型 |
| API 封装 | 统一使用 `src/utils/request.ts` 封装的 Axios 实例 |
| 响应处理 | 使用 `.then()` / `await` + try-catch |
| Store | 使用 Pinia，`defineStore` 定义 |

## Vue 规范

| 规则 | 要求 |
|------|------|
| 组件 | `<script setup lang="ts">` 组合式 API |
| 模板 | 使用 Element Plus 组件库 |
| 路由 | 系统管理用 `/system/*` 前缀 |
| 权限 | 按钮级别用 `v-permission` 指令 |

## SQL 规范

| 规则 | 要求 |
|------|------|
| 参数化 | 用 `@param` 占位符，禁止字符串拼接 |
| IN 查询 | 使用 `= ANY(@Ids)` 替代 `IN (...)`（适配 PostgreSQL） |
| 分页 | 使用 `LIMIT @pageSize OFFSET (@page - 1) * @pageSize` |
| 命名 | 表名列名使用 `snake_case` |
| 迁移 | 每个变更一个 SQL 文件，编号前缀 |
