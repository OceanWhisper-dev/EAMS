# 代码模式

> 属于：05-llm | 类型：evergreen | 最后更新：2026-07-02

---

## 1. Controller 模式

所有 Controller 继承 `BaseController`，使用 `ExecuteAsync` 统一处理异步操作：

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
        return await ExecuteAsync(() => _service.CreateAsync(request, GetUserId(), GetUsername()));
    }
}
```

## 2. Service 模式

Service 层返回 `(bool Success, string Message)` 或 `(bool Success, string Message, T Data)` 元组：

```csharp
public async Task<(bool Success, string Message, T Data)> MethodAsync(...)
{
    // 1. 验证
    if (invalid) return (false, "失败原因", null);
    
    // 2. 业务处理
    // 3. 持久化
    // 4. 返回
    return (true, "操作成功", data);
}
```

## 3. Repository 模式

使用 Dapper 参数化 SQL：

```csharp
public class DemoRepository : IDemoRepository
{
    private readonly DbConnectionFactory _factory;
    
    public async Task<IEnumerable<T>> GetAllAsync()
    {
        using var conn = _factory.CreateConnection();
        var sql = "SELECT * FROM table WHERE status = @Status";
        return await conn.QueryAsync<T>(sql, new { Status = "active" });
    }
}
```

## 4. 批量操作结果模式

```csharp
public class BatchUpdateResult
{
    public int TotalCount { get; set; }
    public int SuccessCount { get; set; }
    public int FailCount { get; set; }
    public List<BatchFailItem> Failures { get; set; } = new();
}

public class BatchFailItem
{
    public int Id { get; set; }
    public string Code { get; set; } = "";
    public string ErrorMessage { get; set; } = "";
}
```

## 5. 事务模式

```csharp
using var conn = _factory.CreateConnection();
conn.Open();
using var tx = conn.BeginTransaction();
try
{
    // 业务操作
    tx.Commit();
    return (true, "成功", data);
}
catch
{
    tx.Rollback();
    throw;
}
```

## 6. 前端 API 封装模式

```typescript
import request from '@/utils/request'

export const serviceApi = {
  getList(params: QueryParam): Promise<PagedResult<Dto>> {
    return request.get('/api/module', { params })
  },
  create(data: CreateRequest): Promise<{ message: string }> {
    return request.post('/api/module', data)
  }
}
```

## 7. SQL Server 2005 兼容连接模式

涉及 HWATT 或 U8 ERP 的连接，必须使用连接工厂，禁止直接 `new SqlConnection()`：

```csharp
// ✅ 正确方式 — 通过工厂获取连接
public class DemoRepository
{
    private readonly ErpConnectionFactory _erpFactory;
    private readonly HwattConnectionFactory _hwattFactory;

    public async Task QueryErpAsync(string accountSet, int year)
    {
        using var conn = _erpFactory.CreateConnection(accountSet, year);
        // conn 自动处理：加密解密、数据库名替换、ODBC/SqlClient 分派
        await conn.QueryAsync(...);
    }

    public async Task QueryHwattAsync()
    {
        using var conn = _hwattFactory.CreateConnection();
        // conn 自动附带 Encrypt=False;TrustServerCertificate=True;
        await conn.QueryAsync(...);
    }
}

// ❌ 错误方式 — 直接创建连接
// using var conn = new SqlConnection("Server=...");  // 没有兼容处理！
```

## 8. U8 ERP 数据修改约束模式

⚠️ **数据安全红线：** 修改 U8 ERP 数据时必须遵守以下约束，违反可能导致 ERP 系统数据错乱：

```csharp
public async Task<(bool Success, string Message)> UpdateErpDataAsync(...)
{
    // 约束 1：只能修改未审核单据（isettlenull = 0）
    var sql = "UPDATE SO_SOMain SET cCusCode = @code WHERE cCode = @vouchCode AND isettlenull = 0";
    
    // 约束 2：修改前必须验证客户编码存在
    var exists = await conn.ExecuteScalarAsync<int>("SELECT 1 FROM Customer WHERE cCustCode = @code", ...);
    if (exists == 0) return (false, "客户编码不存在，请重新输入");
    
    // 约束 3：所有修改记录操作日志
    await InsertModifyLogAsync(...);
    
    // 约束 4：批量操作使用事务，任一失败整体回滚
    using var tx = conn.BeginTransaction();
    try { /* 逐条处理 */ tx.Commit(); }
    catch { tx.Rollback(); throw; }
}
```

| 约束 | 说明 |
|------|------|
| `isettlenull = 0` | 只能修改未审核单据，已审核单据禁止触碰 |
| 客户验证 | 修改前必须通过 `Customer` 表验证客户编码存在 |
| 操作日志 | 每次修改必须记录完整的操作前后对比 |
| 事务保护 | 批量操作必须使用数据库事务 |
| 只读查询 | 报表和数据源配置模块对 U8 ERP 仅有只读权限 |
| DTO 验证 | 所有修改请求 DTO 添加 `[Required]` 注解，防止空参数提交 |
