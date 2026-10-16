using EAMS2026.Domain.Common;

namespace EAMS2026.Domain.DTOs.Erp;

/// <summary>
/// 未开票发货单查询参数（批量开票：U8 视图函数 dflfn_taxBeforeCheck_Dispatch）
/// </summary>
public class TaxDispatchForBatchQueryParam
{
    /// <summary>查询起始日期（含）；NULL=当月第一天</summary>
    public DateTime? DateFrom { get; set; }
    /// <summary>查询结束日期（含）；NULL=当月最后一天</summary>
    public DateTime? DateTo { get; set; }
    public string? CusName { get; set; }
    public string? Cdlcode { get; set; }
    public int Page { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

/// <summary>
/// 未开票发货单行（U8 dflfn_taxBeforeCheck_Dispatch + 本地开票基础数据关联，36 列，勾选粒度=idlsid）
/// </summary>
public class UninvoicedDispatchRowDto
{
    public string? TaxAutoid { get; set; }         // 发票流水号（原视图恒 NULL）
    public string Cdlcode { get; set; } = string.Empty;   // 发货单号
    public DateTime? Ddate { get; set; }           // 日期
    public string Ccuscode { get; set; } = string.Empty;  // 客户编码
    public string Ccusname { get; set; } = string.Empty;  // 客户名称
    public string? CwhName { get; set; }           // 仓库
    public string Cinvcode { get; set; } = string.Empty;  // 存货编码
    public string Cinvname { get; set; } = string.Empty;  // 存货名称
    public string? Cinvstd { get; set; }           // 型号
    public decimal? Iquantity { get; set; }        // 数量
    public string? CComUnitName { get; set; }      // 单位
    public decimal? ITaxUnitPrice { get; set; }    // 单价
    public decimal? ISum { get; set; }             // 金额
    public string? DlsMemo { get; set; }           // 表体备注
    public string? CVerifier { get; set; }         // 审核人
    public string? Ccusperson { get; set; }        // 联系人
    public string? Dlssocode { get; set; }         // 订单号
    public string? CMaker { get; set; }            // 制单人
    public string? CPersonName { get; set; }       // 客户经理
    public string? CMemo { get; set; }             // 备注
    public string? Cinvccode { get; set; }         // 存货分类编码0
    public decimal? Itaxrate { get; set; }         // 税率
    public long Idlsid { get; set; }               // U8 DispatchLists.iDLsID（视图 dflfn_taxBeforeCheck_Dispatch 输出列 idlsid，勾选最小粒度）
    public string? Cinvcname { get; set; }         // 存货分类名称
    public string? GoodsTaxCode { get; set; }      // 税收分类编码（本地 tax_goods_tax_code 关联）
    public string? CustomerCategoryName { get; set; } // 客户分类（本地 tax_customer_info 关联）
    public string? CustomerName { get; set; }      // 客户名称（开票信息）
    public string? TaxpayerID { get; set; }        // 纳税人识别号
    public int? ShortCode { get; set; }
    public string? Address { get; set; }           // 地址
    public string? Phone { get; set; }             // 电话
    public string? BankName { get; set; }          // 开户银行
    public string? BankAccountNumber { get; set; } // 银行账号
    public string? Email { get; set; }             // 邮箱
    public string? IsDefaultAddress { get; set; }

    /// <summary>折扣质疑：存货分类=0002 且 金额>0</summary>
    public bool IsZk => Cinvccode == "0002" && ISum.HasValue && ISum.Value > 0;
}

/// <summary>创建开票批次请求</summary>
public class TaxBatchCreateRequest
{
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public List<TaxBatchItemDto> Items { get; set; } = new();
}

/// <summary>批次勾选明细项（快照）</summary>
public class TaxBatchItemDto
{
    public long Idlsid { get; set; }
    /// <summary>发票流水号（手工录入；同一流水号的多行归并开具一张税票）</summary>
    public string TaxAutoid { get; set; } = string.Empty;
    public string Cdlcode { get; set; } = string.Empty;
    public DateTime? Ddate { get; set; }
    public string Ccuscode { get; set; } = string.Empty;
    public string Ccusname { get; set; } = string.Empty;
    public string Cinvcode { get; set; } = string.Empty;
    public string Cinvname { get; set; } = string.Empty;
    public string? Cinvstd { get; set; }
    public decimal? Quantity { get; set; }
    public decimal? UnitPrice { get; set; }
    public decimal? Sum { get; set; }
    public decimal? TaxRate { get; set; }
    public string? Cinvccode { get; set; }
    public string? Memo { get; set; }
}

/// <summary>开票批次（erp_tax_batch）</summary>
public class TaxBatchDto
{
    public long Id { get; set; }
    public DateTime CheckTime { get; set; }
    public string BatchNo { get; set; } = string.Empty;
    public DateTime? DateFrom { get; set; }
    public DateTime? DateTo { get; set; }
    public int TotalCount { get; set; }
    public int ResultCount { get; set; }
    public int ZkWarnCount { get; set; }
    public string Status { get; set; } = "GENERATED";
    public long CreatedBy { get; set; }
    public DateTime CreatedAt { get; set; }
    public List<TaxBatchDetailDto> Details { get; set; } = new();
    public List<TaxBatchResultSetDto> ResultSets { get; set; } = new();
}

/// <summary>批次勾选明细（erp_tax_batch_detail）</summary>
public class TaxBatchDetailDto : TaxBatchItemDto
{
    public long Id { get; set; }
    public long BatchId { get; set; }
    /// <summary>折扣质疑标记（cinvccode='0002' AND sum>0）</summary>
    public bool IsZk { get; set; }
}

/// <summary>批次生成结果（erp_tax_batch_result，按结果集分组）</summary>
public class TaxBatchResultSetDto
{
    /// <summary>SP 结果集序号（1=发票明细 2=发票基本信息 3=销售方信息）</summary>
    public int ResultSet { get; set; }
    /// <summary>结果行（列名->值，列名即 SP 输出列）</summary>
    public List<Dictionary<string, object?>> Rows { get; set; } = new();
}

/// <summary>erp_tax_batch_result 行（强类型读取，避免 Dapper dynamic 转换问题）</summary>
public class TaxBatchResultRowDto
{
    public int ResultSet { get; set; }
    public int RowNo { get; set; }
    public string? Payload { get; set; }
}

/// <summary>生成执行结果</summary>
public class TaxBatchGenerateResult
{
    public long BatchId { get; set; }
    public int ResultCount { get; set; }
    public int ZkWarnCount { get; set; }
}

/// <summary>金税导入模板版本（erp_tax_template）</summary>
public class TaxTemplateDto
{
    public long Id { get; set; }
    public string Name { get; set; } = string.Empty;
    public string VersionNo { get; set; } = string.Empty;
    public string FileName { get; set; } = string.Empty;
    public int SheetCount { get; set; } = 1;
    /// <summary>业务 sheet 名列表（如 1-发票基本信息 / 2-发票明细信息，排除下拉字典 sheet）</summary>
    public List<string> SheetNames { get; set; } = new();
    /// <summary>数据库 sheet_names(JSONB) 映射属性（仅仓储层使用，不参与 API 序列化）</summary>
    [global::System.Text.Json.Serialization.JsonIgnore]
    public string? SheetNamesJson { get; set; }
    public bool Active { get; set; } = true;
    public DateTime CreatedAt { get; set; }
    /// <summary>模板原始 xlsx 字节（导出时以模板为底填充；仅导出路径加载，不参与 API 序列化）</summary>
    [global::System.Text.Json.Serialization.JsonIgnore]
    public byte[]? FileBytes { get; set; }
    public List<TaxTemplateColumnMapDto> ColumnMaps { get; set; } = new();
}

/// <summary>模板列映射（模板表头 -> SP 结果集字段）</summary>
public class TaxTemplateColumnMapDto
{
    public long TemplateId { get; set; }
    /// <summary>业务 sheet 序号（1..N，按业务 sheet 出现顺序，与 TaxTemplateDto.SheetNames 对齐）</summary>
    public int SheetIndex { get; set; } = 1;
    public string TemplateCol { get; set; } = string.Empty;
    public int TemplateColIdx { get; set; }
    public int? ResultSet { get; set; }
    public string? SourceField { get; set; }
    public string MapStatus { get; set; } = "AUTO";
}

/// <summary>SP 输出列字段字典（erp_tax_field_dict，自动映射用）</summary>
public class TaxFieldDictDto
{
    public int ResultSet { get; set; }
    public string FieldName { get; set; } = string.Empty;
    public string Label { get; set; } = string.Empty;
}

/// <summary>商品税收编码（tax_goods_tax_code，原 ufdata_008.tax_GoodsTaxCode）</summary>
public class TaxGoodsTaxCodeDto
{
    public string Cinvccode { get; set; } = string.Empty;
    public string Cinvcname { get; set; } = string.Empty;
    public string GoodsTaxCode { get; set; } = string.Empty;
}

/// <summary>客户开票信息（tax_customer_info，原 ufdata_008.tax_CustomerInfo）</summary>
public class TaxCustomerInfoDto
{
    public int Autoid { get; set; }
    public string CustomerName { get; set; } = string.Empty;
    public string TaxpayerId { get; set; } = string.Empty;
    public int? ShortCode { get; set; }
    public string Address { get; set; } = string.Empty;
    public string Phone { get; set; } = string.Empty;
    public string BankName { get; set; } = string.Empty;
    public string BankAccountNumber { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string IsDefaultAddress { get; set; } = string.Empty;
    public string CustomerCategoryName { get; set; } = string.Empty;
}

/// <summary>基础数据导入结果（TD-IMPORT 扩展：区分新增/已有/失败）</summary>
public class TaxBaseDataImportResult
{
    public int Total { get; set; }
    public int Success { get; set; }
    /// <summary>成功新增记录数（INSERT）</summary>
    public int Inserted { get; set; }
    /// <summary>已有记录数（已存在被更新覆盖）</summary>
    public int Updated { get; set; }
    /// <summary>失败记录数</summary>
    public int Failed { get; set; }
    /// <summary>失败原因明细（含具体记录与原因）</summary>
    public List<string> Errors { get; set; } = new();
}

/// <summary>已生成 idlsid 查询结果（前端颜色警示用）</summary>
public class GeneratedIdlsidResult
{
    public List<long> Idlsids { get; set; } = new();
}

/// <summary>U8 档案检查修复结果（以本地基准覆盖写；U8 中未找到对应档案的仅统计）</summary>
public class TaxU8RepairResult
{
    /// <summary>已回填的 U8 档案行数（以本地值覆盖写，有值也覆盖；同名客户/同分类存货行均计入）</summary>
    public int Repaired { get; set; }
    /// <summary>未修复数（U8 中未找到对应档案 / 更新影响 0 行，仅统计不修改）</summary>
    public int Mismatch { get; set; }
    /// <summary>未修复明细列表（供前端列表展示/导出）</summary>
    public List<TaxU8RepairItem> Unrepaired { get; set; } = new();
}

/// <summary>检查修复 U8 未修复项明细</summary>
public class TaxU8RepairItem
{
    /// <summary>主键标识：商品=存货分类编码 cinvccode；客户=客户名称</summary>
    public string Key { get; set; } = "";
    /// <summary>本地期望值（商品=税收分类编码；客户=本地开票信息摘要）</summary>
    public string Expected { get; set; } = "";
    /// <summary>U8 当前值（预留：当前实现未回读 U8 原值，恒为空）</summary>
    public string? U8Current { get; set; }
    /// <summary>未修复原因：U8 中未找到 / 更新影响 0 行</summary>
    public string ReasonText { get; set; } = "";
}
