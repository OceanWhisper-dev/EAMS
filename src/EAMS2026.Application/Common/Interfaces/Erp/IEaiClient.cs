using EAMS2026.Domain.DTOs.Erp;

namespace EAMS2026.Application.Common.Interfaces.Erp;

/// <summary>
/// U8 EAI 客户端契约（Web 化迁移自 WinForms 工具 EAIExchange_0.3 的 erpEAI.eaiHelper）。
/// 实现：Infrastructure/Services/Erp/EaiClient —— ufinterface XML 构造、UFMeta_{账套} 元数据读取、
/// HTTP 分发（每次交换的全文日志由 EaiExchangeService 在调用侧写入 eai_log）。
/// </summary>
public interface IEaiClient
{
    /// <summary>单据目录：读 UFMeta.EAI_Operation(Name='DIR') 解析（vouchName/family/display）</summary>
    Task<List<EaiVouchInfo>> GetVouchsAsync(string accId);

    /// <summary>节点字段映射：读 UFMeta.EAI_RsXml(Name='{vouch}XmlRS') 解析（节点名/标题/字段）</summary>
    Task<List<EaiVouchNodeInfo>> GetVouchNodesAsync(string accId, string vouchName);

    /// <summary>EAI 外部账套列表：读当前配置 ERP 年度库的 EAI_SenderAccount（对齐旧 getAccID 从 erpDBConn 读取）</summary>
    Task<List<string>> GetSenderAccountsAsync();

    /// <summary>
    /// 构造 EAI 查询请求 XML：有 WhereScript → sql 脚本模块（type=custom）；
    /// 否则逐条 field（日期值格式化 yyyy-MM-dd）
    /// </summary>
    string BuildQueryRequestXml(string accId, EaiVouchInfo vouch, List<EaiFilterDto> filters);

    /// <summary>
    /// 将查询结果 XML 转为导入请求：校验 roottag 与单据名一致、数据行 ≥1；
    /// 交换 sender/receiver（sender=目标导入账套），置 proc
    /// </summary>
    string BuildImportRequestXml(string vouchName, EaiXmlProc proc, string xmlImport, string senderAccId);

    /// <summary>POST XML 到 U8 EAI 并返回响应文本（本地通道 EaiSettings.LocalSrv；UTF-8 优先、GB2312 兜底）</summary>
    Task<string> PostEaiAsync(string accId, EaiXmlProc proc, string vouchName, string xmlRequest);

    /// <summary>对查询结果 XML 应用值替换规则（from_node/正则/整值*/文本 四种，按 ReplIndex 顺序）</summary>
    string ApplyReplacements(string xml, List<EaiReplaceDto> replaces);
}
