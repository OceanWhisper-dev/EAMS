using System.Text;
using System.Text.RegularExpressions;
using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.System;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Domain.Interfaces.Repositories.System;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// 发货单删除保护服务
/// 控制 U8 数据库中 dflTri_Dispatchlist_ToHistory_Delete 触发器
/// RAISERROR 行的注释状态，从而启用/禁用发货单删除功能。
/// 逻辑与 Project_to_be_Imported/delDispatch/Modify-Trigger.ps1 保持一致：
///   - 识别行首（允许空白）之后、可选的 -- 注释符，再跟 RAISERROR 的行
///   - 只切换行首的 --，不动行尾 /*-- */ 块注释
/// </summary>
public class DelDispatchGuardService : IDelDispatchGuardService
{
    private const string TriggerName = "dflTri_Dispatchlist_ToHistory_Delete";
    private const string HistoryDatabase = "ufdata_history";

    private readonly IDelDispatchGuardRepository _repo;
    private readonly IOperationLogRepository _logRepo;
    private readonly ILogger<DelDispatchGuardService> _logger;

    public DelDispatchGuardService(
        IDelDispatchGuardRepository repo,
        IOperationLogRepository logRepo,
        ILogger<DelDispatchGuardService> logger)
    {
        _repo = repo;
        _logRepo = logRepo;
        _logger = logger;
    }

    // ==================== 状态查询 ====================

    public async Task<DelDispatchStatusDto> GetStatusAsync()
    {
        var year = DateTime.Today.Year;
        var database = _repo.GetDatabaseName(year);
        try
        {
            var definition = await _repo.GetTriggerDefinitionAsync(year);
            if (string.IsNullOrEmpty(definition))
            {
                return new DelDispatchStatusDto
                {
                    TriggerExists = false,
                    IsProtectionEnabled = false,
                    Database = database,
                    TriggerName = TriggerName
                };
            }

            var enabled = IsRaiserrorEnabled(definition);
            return new DelDispatchStatusDto
            {
                TriggerExists = true,
                IsProtectionEnabled = enabled,
                Database = database,
                TriggerName = TriggerName
            };
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[DelDispatch.GetStatus] 读取触发器状态失败, 数据库={Database}", database);
            return new DelDispatchStatusDto
            {
                TriggerExists = false,
                IsProtectionEnabled = false,
                Database = database,
                TriggerName = TriggerName,
                ErrorMessage = ex.Message
            };
        }
    }

    // ==================== 预览 ====================

    public async Task<DelDispatchPreviewDto> PreviewToggleAsync(bool enableProtection)
    {
        var year = DateTime.Today.Year;
        var definition = await _repo.GetTriggerDefinitionAsync(year);
        if (string.IsNullOrEmpty(definition))
        {
            return new DelDispatchPreviewDto
            {
                TargetProtectionEnabled = enableProtection,
                CurrentProtectionEnabled = false,
                Summary = "触发器不存在，无法切换，请先创建触发器"
            };
        }

        var current = IsRaiserrorEnabled(definition);
        var (_, changedCount, changedLines) = ToggleRaiserrorLines(definition, enableProtection);

        var actionText = enableProtection ? "取消注释（启用禁止删除）" : "添加注释（允许删除）";
        var summary = changedCount == 0
            ? $"RAISERROR 行已是目标状态，无需修改"
            : $"将修改 {changedCount} 处 RAISERROR 行：{actionText}";

        return new DelDispatchPreviewDto
        {
            TargetProtectionEnabled = enableProtection,
            CurrentProtectionEnabled = current,
            ChangedCount = changedCount,
            ChangedLines = changedLines,
            Summary = summary
        };
    }

    // ==================== 切换 ====================

    public async Task<DelDispatchResult> ToggleAsync(bool enableProtection, long operatorId, string operatorName, string ipAddress)
    {
        var year = DateTime.Today.Year;
        var database = _repo.GetDatabaseName(year);
        try
        {
            var definition = await _repo.GetTriggerDefinitionAsync(year);
            if (string.IsNullOrEmpty(definition))
            {
                return DelDispatchResult.Fail($"触发器 {TriggerName} 不存在（数据库 {database}），请先创建触发器");
            }

            var (modifiedDef, changedCount, _) = ToggleRaiserrorLines(definition, enableProtection);
            if (changedCount == 0)
            {
                var stateText = enableProtection ? "禁止删除" : "允许删除";
                return DelDispatchResult.Fail($"触发器已是目标状态（{stateText}），无需切换");
            }

            // sys.sql_modules.definition 是完整 CREATE TRIGGER 语句，只需将 CREATE 替换为 ALTER
            var fullSql = Regex.Replace(modifiedDef, @"(?i)^\s*CREATE\s+TRIGGER", "ALTER TRIGGER");
            if (string.IsNullOrWhiteSpace(fullSql))
                fullSql = modifiedDef;

            var ok = await _repo.ExecuteAsync(fullSql, year);
            if (!ok)
                return DelDispatchResult.Fail("执行 ALTER TRIGGER 失败，请检查 ERP 连接与权限");

            await WriteLogAsync(operatorId, operatorName, ipAddress, enableProtection ? "ToggleOn" : "ToggleOff",
                $"{(enableProtection ? "启用" : "禁用")}发货单删除保护（{database}.{TriggerName}）",
                enableProtection ? "允许删除" : "禁止删除",
                enableProtection ? "禁止删除" : "允许删除");

            return DelDispatchResult.Ok(enableProtection ? "已启用发货单删除保护（禁止删除）" : "已禁用发货单删除保护（允许删除）");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DelDispatch.Toggle] 切换失败, 数据库={Database}", database);
            return DelDispatchResult.Fail($"切换失败: {ex.Message}");
        }
    }

    // ==================== 一键创建 ====================

    public async Task<DelDispatchResult> CreateTriggerAsync(long operatorId, string operatorName, string ipAddress)
    {
        var year = DateTime.Today.Year;
        var database = _repo.GetDatabaseName(year);
        try
        {
            // 跨库 INSERT 依赖 ufdata_history 库，先检查存在性，不做自动建库
            if (!await _repo.DatabaseExistsAsync(HistoryDatabase))
            {
                return DelDispatchResult.Fail($"未找到历史库 {HistoryDatabase}，无法创建触发器（触发器包含跨库 INSERT 到 {HistoryDatabase}.dbo.DispatchList_history）");
            }

            var definition = await _repo.GetTriggerDefinitionAsync(year);
            if (!string.IsNullOrEmpty(definition))
            {
                return DelDispatchResult.Fail($"触发器 {TriggerName} 已存在，无需创建");
            }

            var ok = await _repo.ExecuteAsync(BuildCreateTriggerSql(), year);
            if (!ok)
                return DelDispatchResult.Fail("执行 CREATE TRIGGER 失败，请检查 ERP 连接与权限");

            await WriteLogAsync(operatorId, operatorName, ipAddress, "Create",
                $"创建发货单删除保护触发器（{database}.{TriggerName}）",
                null, "禁止删除（RAISERROR 启用）");

            return DelDispatchResult.Ok("触发器创建成功，当前状态：禁止删除发货单");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "[DelDispatch.Create] 创建触发器失败, 数据库={Database}", database);
            return DelDispatchResult.Fail($"创建失败: {ex.Message}");
        }
    }

    // ==================== 内部实现 ====================

    /// <summary>
    /// 判断触发器中 RAISERROR 行是否处于启用状态（未被行首注释）
    /// </summary>
    private static bool IsRaiserrorEnabled(string definition)
    {
        foreach (var line in SplitLines(definition))
        {
            // 行首（允许空白）之后直接跟 RAISERROR，即未被注释
            if (Regex.IsMatch(line, @"^\s*RAISERROR"))
                return true;
        }
        return false;
    }

    /// <summary>
    /// 修改 RAISERROR 行的注释状态。
    /// 返回 (修改后的定义, 修改行数, 修改后的 RAISERROR 行内容列表)。
    /// 与 PowerShell 脚本逻辑一致：只切换行首的 --，保留行尾 /*-- */ 块注释。
    /// </summary>
    private static (string Modified, int ChangedCount, List<string> ChangedLines) ToggleRaiserrorLines(string definition, bool enable)
    {
        var lines = SplitLines(definition);
        var sb = new StringBuilder();
        var changedCount = 0;
        var changedLines = new List<string>();

        foreach (var rawLine in lines)
        {
            var line = rawLine;
            // 识别 RAISERROR 行：行首（允许空白）之后，可选的 -- 注释符，再跟 RAISERROR
            if (Regex.IsMatch(line, @"^\s*(--\s+)?RAISERROR"))
            {
                if (enable)
                {
                    // 启用模式：删除行首的 -- 注释符（只删行首那个，保留 /*-- */ 块注释）
                    if (Regex.IsMatch(line, @"^\s*--\s+RAISERROR"))
                    {
                        line = Regex.Replace(line, @"^(\s*)--\s*", "$1");
                        changedCount++;
                        changedLines.Add(line);
                    }
                }
                else
                {
                    // 禁用模式：在行首添加 -- 注释符（RAISERROR 前没有 -- 时才加）
                    if (Regex.IsMatch(line, @"^\s*RAISERROR"))
                    {
                        line = Regex.Replace(line, @"^(\s*)", "$1-- ");
                        changedCount++;
                        changedLines.Add(line);
                    }
                }
            }
            sb.Append(line).Append('\n');
        }

        return (sb.ToString(), changedCount, changedLines);
    }

    /// <summary>
    /// 按行拆分定义，兼容 \r\n 与 \n
    /// </summary>
    private static IEnumerable<string> SplitLines(string text)
        => text.Replace("\r\n", "\n").Replace('\r', '\n').Split('\n', StringSplitOptions.None);

    /// <summary>
    /// 内置完整 CREATE TRIGGER 定义（初始状态：RAISERROR 启用 = 禁止删除）。
    /// 来源于 Project_to_be_Imported/delDispatch/trigger_example.sql。
    /// </summary>
    private static string BuildCreateTriggerSql() => """
        CREATE TRIGGER [dbo].[dflTri_Dispatchlist_ToHistory_Delete]
        ON [dbo].[DispatchList]
        AFTER DELETE
        AS
        BEGIN
            SET NOCOUNT ON
            RAISERROR(N'发货单删除功能已禁用！',11,1) /*-- 抛出自定义的异常*/
            INSERT INTO [ufdata_history].[dbo].[DispatchList_history]
            (
                [DLID], [cDLCode], [cVouchType], [cSTCode], [dDate], [cRdCode], [cDepCode],
                [cPersonCode], [SBVID], [cSBVCode], [cSOCode], [cCusCode], [cPayCode],
                [cSCCode], [cShipAddress], [cexch_name], [iExchRate], [iTaxRate], [bFirst],
                [bReturnFlag], [bSettleAll], [cMemo], [cSaleOut], [cDefine1], [cDefine2],
                [cDefine3], [cDefine4], [cDefine5], [cDefine6], [cDefine7], [cDefine8],
                [cDefine9], [cDefine10], [cVerifier], [cMaker], [iNetLock], [iSale],
                [cCusName], [iVTid], [cBusType], [cCloser], [cAccounter], [cCreChpName],
                [cDefine11], [cDefine12], [cDefine13], [cDefine14], [cDefine15], [cDefine16],
                [bIAFirst], [ioutgolden], [cgatheringplan], [dCreditStart], [dGatheringDate],
                [icreditdays], [bCredit], [caddcode], [iverifystate], [ireturncount],
                [iswfcontrolled], [icreditstate], [bARFirst], [cmodifier], [dmoddate],
                [dverifydate], [ccusperson], [dcreatesystime], [dverifysystime],
                [dmodifysystime], [csvouchtype], [history_dinsertsystime],
                [history_ddeletesystime], [history_cAccId]
            )
            SELECT
                [DLID], [cDLCode], [cVouchType], [cSTCode], [dDate], [cRdCode], [cDepCode],
                [cPersonCode], [SBVID], [cSBVCode], [cSOCode], [cCusCode], [cPayCode],
                [cSCCode], [cShipAddress], [cexch_name], [iExchRate], [iTaxRate], [bFirst],
                [bReturnFlag], [bSettleAll], [cMemo], [cSaleOut], [cDefine1], [cDefine2],
                [cDefine3], [cDefine4], [cDefine5], [cDefine6], [cDefine7], [cDefine8],
                [cDefine9], [cDefine10], [cVerifier], [cMaker], [iNetLock], [iSale],
                [cCusName], [iVTid], [cBusType], [cCloser], [cAccounter], [cCreChpName],
                [cDefine11], [cDefine12], [cDefine13], [cDefine14], [cDefine15], [cDefine16],
                [bIAFirst], [ioutgolden], [cgatheringplan], [dCreditStart], [dGatheringDate],
                [icreditdays], [bCredit], [caddcode], [iverifystate], [ireturncount],
                [iswfcontrolled], [icreditstate], [bARFirst], [cmodifier], [dmoddate],
                [dverifydate], [ccusperson], [dcreatesystime], [dverifysystime],
                [dmodifysystime], [csvouchtype], [dcreatesystime], GETDATE(), 'ZT008'
            FROM deleted
        END
        """;

    private async Task WriteLogAsync(long operatorId, string operatorName, string ipAddress,
        string operationType, string description, string? oldValue, string? newValue)
    {
        try
        {
            await _logRepo.AddAsync(new OperationLog
            {
                UserId = operatorId,
                Username = operatorName,
                OperationType = operationType,
                Module = "ErpDelDispatch",
                EntityType = "Trigger",
                Description = description,
                OldValue = oldValue,
                NewValue = newValue,
                IpAddress = ipAddress
            });
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "[DelDispatch] 写入操作日志失败");
        }
    }
}
