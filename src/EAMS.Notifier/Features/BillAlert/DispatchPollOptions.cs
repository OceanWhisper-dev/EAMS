namespace EAMS.Notifier.Features.BillAlert;

/// <summary>U8 告警轮询配置（功能二：单据打印后修改告警）</summary>
public class DispatchPollOptions
{
    public const string SectionName = "DispatchPoll";

    /// <summary>是否启用告警轮询适配器</summary>
    public bool Enabled { get; set; }

    /// <summary>
    /// ERP 数据源名称（PG erp_settings_datasource 表，与 ERP 模块共享同一数据源）。
    /// 连接串实时读取：跨年后在 EAMS"系统设置>数据源配置"改 Database= 即自动跟随新年度库。
    /// </summary>
    public string DataSourceName { get; set; } = "erp_u871_currentYear";

    /// <summary>消费游标所在辅助库名（EAMS 自有，无年份后缀、跨年稳定；复用 ERP 连接串的服务器/凭据）</summary>
    public string AuxiliaryDatabase { get; set; } = "ufdata_008";

    /// <summary>轮询间隔秒</summary>
    public int IntervalSeconds { get; set; } = 30;
}
