namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>EAI 交换操作类型（对齐旧 EAIExchange.EaiXmlProc）</summary>
public enum EaiXmlProc
{
    Query = 0,
    Add = 1,
    Delete = 2,
    Edit = 3
}

/// <summary>EAI 单据目录项（UFMeta.EAI_Operation(DIR) 解析结果）</summary>
public record EaiVouchInfo(string VouchName, string VouchFamily, string VouchDisplay);

/// <summary>EAI 单据节点字段映射（UFMeta.EAI_RsXml('{vouch}XmlRS') 解析结果）</summary>
public record EaiVouchNodeInfo(string Name, string Title, string Field);

/// <summary>EAI 查询条件行（eai_filter；迁移自 EAIExchange.Filter）</summary>
public class EaiFilterDto
{
    /// <summary>主键；0=新增，&gt;0=更新（整表保存时库中不在此列表的行将被删除）</summary>
    public int Id { get; set; }
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    /// <summary>过滤字段（EAI_RsXml 节点字段）</summary>
    public string? FilterField { get; set; }
    /// <summary>比较运算符（=、&gt;、&lt;、&gt;=、&lt;=、&lt;&gt;）</summary>
    public string? FilterComp { get; set; }
    public string? FilterValue { get; set; }
    /// <summary>连接符（and/or；首行为空）</summary>
    public string? FilterLink { get; set; }
    /// <summary>整段 SQL 脚本条件（非空时优先于逐条条件，原样透传 U8 EAI）</summary>
    public string? FilterWhereScript { get; set; }
    /// <summary>字段显示名（来自 EAI_RsXml description）</summary>
    public string? FilterDisplay { get; set; }
}

/// <summary>EAI 值替换规则行（eai_replace；迁移自 EAIExchange.Replace）</summary>
public class EaiReplaceDto
{
    public int Id { get; set; }
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    /// <summary>被替换的 XML 节点名（//节点 匹配）</summary>
    public string ReplNode { get; set; } = "";
    /// <summary>源值；必填，'*' = 整值替换（使用来源节点 ReplFromNode 时可不填）</summary>
    public string? ReplSrc { get; set; }
    /// <summary>目标值；必填（使用来源节点 ReplFromNode 时可不填）</summary>
    public string? ReplDes { get; set; }
    /// <summary>TRUE 时 ReplSrc 按正则逐匹配替换</summary>
    public bool? ReplIsRegex { get; set; }
    /// <summary>来源节点名（非空时取该节点文本作为目标值）</summary>
    public string? ReplFromNode { get; set; }
    /// <summary>执行顺序（小者先执行）</summary>
    public int? ReplIndex { get; set; }
}

/// <summary>EAI 交换日志行（eai_log；迁移自 EAIExchange.Log）</summary>
public class EaiLogDto
{
    public long Id { get; set; }
    public DateTime LogDate { get; set; }
    /// <summary>操作类型：Query/Add/Delete/Edit</summary>
    public string LogProc { get; set; } = "";
    public string LogVouch { get; set; } = "";
    /// <summary>请求 XML 全文</summary>
    public string LogImport { get; set; } = "";
    /// <summary>响应 XML 全文</summary>
    public string? LogResult { get; set; }
}

/// <summary>EAI 日志查询条件（分页；XML 全文较大必须分页）</summary>
public class EaiLogQuery
{
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public string? VouchName { get; set; }
    public string? Proc { get; set; }
    /// <summary>请求/响应 XML 模糊关键字</summary>
    public string? Keyword { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 50;
}

/// <summary>查询条件整表保存请求（对齐旧工具网格保存语义：更新带 id 行、新增无 id 行、删除未提交行）</summary>
public class EaiFilterSaveRequest
{
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    public List<EaiFilterDto> Filters { get; set; } = new();
}

/// <summary>值替换规则整表保存请求</summary>
public class EaiReplaceSaveRequest
{
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    public List<EaiReplaceDto> Replaces { get; set; } = new();
}

/// <summary>SQL 脚本条件保存请求（对齐旧 btnSaveWhereScript：换行折叠为空格；空脚本=清除）</summary>
public class EaiWhereScriptSaveRequest
{
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    public string? Script { get; set; }
}

/// <summary>查询测试请求（对齐旧 btnQueryTest：条件在服务端按 账套+单据 加载）</summary>
public class EaiQueryTestRequest
{
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    /// <summary>查询模块：conditions=逐条条件（默认）；script=SQL 脚本</summary>
    public string Mode { get; set; } = "conditions";
}

/// <summary>查询测试结果（请求/响应 XML 全文 + 日志 id）</summary>
public class EaiQueryTestResultDto
{
    public string RequestXml { get; set; } = "";
    public string ResultXml { get; set; } = "";
    /// <summary>本次交换的 eai_log.id（可跳转日志）</summary>
    public long LogId { get; set; }
}

/// <summary>
/// 导入测试结果：结构化执行结果 + 响应原文 + 日志 id。
/// U8 EAI 写类响应：每条记录一个 &lt;item succeed dsc/&gt;，succeed="0" = 成功（U8 EAI 约定）。
/// </summary>
public class EaiImportTestResultDto
{
    /// <summary>整体成功（全部 item 节点 succeed="0"；响应无 item 节点时视为未成功，看原文）</summary>
    public bool Success { get; set; }
    /// <summary>响应 item 节点总数（不适用时为 0）</summary>
    public int Total { get; set; }
    public int SucceedCount { get; set; }
    public int FailCount { get; set; }
    /// <summary>结果摘要（全成功 → 成功消息；有失败 → 失败条数与首个失败原因）</summary>
    public string? Message { get; set; }
    public string ResultXml { get; set; } = "";
    public long LogId { get; set; }
}

/// <summary>导入测试请求（对齐旧 btnImportTest：查询结果 XML 转导入）</summary>
public class EaiImportTestRequest
{
    /// <summary>来源账套（查询结果产生方；决定 EAI 通道路由，对齐旧工具行为）</summary>
    public string AccId { get; set; } = "";
    public string VouchName { get; set; } = "";
    /// <summary>导入操作：Add/Edit/Delete</summary>
    public string Proc { get; set; } = "Add";
    /// <summary>目标导入账套（写入 ufinterface.sender）</summary>
    public string SenderAccId { get; set; } = "";
    /// <summary>待导入 XML（通常取查询测试结果）</summary>
    public string Xml { get; set; } = "";
}
