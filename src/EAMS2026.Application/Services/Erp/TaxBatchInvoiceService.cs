using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using Microsoft.Extensions.Logging;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// 批量开票服务实现（未开票发货单查询/勾选批次/生成/导出/模板/基础数据）
/// 核心流程：勾选未开票发货单 → 建批次 → 写 U8 中间表 tax_CheckingLog → 调 U8 SP 生成开票数据 →
///          结果落库 → 按金税模板版本导出 xlsx（不向 U8 回写任何数据，cDefine12 由核销模块回写）
/// </summary>
public class TaxBatchInvoiceService : ITaxBatchInvoiceService
{
    private readonly ITaxBatchInvoiceRepository _repo;
    private readonly ITaxErpRepository _erpRepo;
    private readonly ITaxBatchExcelService _excel;
    private readonly ILogger<TaxBatchInvoiceService> _logger;

    public TaxBatchInvoiceService(
        ITaxBatchInvoiceRepository repo,
        ITaxErpRepository erpRepo,
        ITaxBatchExcelService excel,
        ILogger<TaxBatchInvoiceService> logger)
    {
        _repo = repo;
        _erpRepo = erpRepo;
        _excel = excel;
        _logger = logger;
    }

    // ==================== 未开票发货单查询 ====================

    public async Task<PagedResult<UninvoicedDispatchRowDto>> QueryDispatchForBatchAsync(TaxDispatchForBatchQueryParam param)
    {
        var (rows, total) = await _erpRepo.QueryDispatchForBatchAsync(param);
        var list = rows.ToList();

        // 补全本地开票基础信息：商品税收编码（按存货分类）+ 客户开票信息（按客户名称）
        if (list.Count > 0)
        {
            var goodsMap = await _repo.GetGoodsTaxCodesByCinvccodesAsync(list.Select(r => r.Cinvccode ?? string.Empty));
            var custMap = await _repo.GetCustomerInfosByNamesAsync(list.Select(r => r.Ccusname));

            foreach (var r in list)
            {
                if (!string.IsNullOrEmpty(r.Cinvccode) && goodsMap.TryGetValue(r.Cinvccode, out var g))
                {
                    r.GoodsTaxCode = string.IsNullOrEmpty(r.GoodsTaxCode) ? g.GoodsTaxCode : r.GoodsTaxCode;
                    r.Cinvcname = string.IsNullOrEmpty(r.Cinvcname) ? g.Cinvcname : r.Cinvcname;
                }
                if (custMap.TryGetValue(r.Ccusname, out var c))
                {
                    r.CustomerCategoryName = c.CustomerCategoryName;
                    r.CustomerName = c.CustomerName;
                    r.TaxpayerID = c.TaxpayerId;
                    r.ShortCode = c.ShortCode;
                    r.Address = c.Address;
                    r.Phone = c.Phone;
                    r.BankName = c.BankName;
                    r.BankAccountNumber = c.BankAccountNumber;
                    r.Email = c.Email;
                    r.IsDefaultAddress = c.IsDefaultAddress;
                }
            }
        }
        return new PagedResult<UninvoicedDispatchRowDto>(list, total, param.Page, param.PageSize);
    }

    public Task<List<long>> GetGeneratedIdlsidsAsync(DateTime? dateFrom, DateTime? dateTo)
        => _repo.GetGeneratedIdlsidsAsync(dateFrom, dateTo);

    // ==================== 批次 ====================

    public async Task<long> CreateBatchAsync(TaxBatchCreateRequest request, long userId)
    {
        // 勾选行 = 手工录入了发票流水号的行（金税平台按流水号归并开票）
        var checkedItems = request.Items?
            .Where(i => !string.IsNullOrWhiteSpace(i.TaxAutoid))
            .ToList() ?? new List<TaxBatchItemDto>();
        if (checkedItems.Count == 0)
            throw new ArgumentException("请至少为一行录入发票流水号（有流水号的行即勾选行）");

        var checkTime = DateTime.Now;
        var batch = new TaxBatchDto
        {
            CheckTime = checkTime,
            BatchNo = checkTime.ToString("yyyyMMddHHmmss"),
            DateFrom = request.DateFrom,
            DateTo = request.DateTo,
            TotalCount = checkedItems.Count,
            ResultCount = 0,
            ZkWarnCount = checkedItems.Count(i => i.Cinvccode == "0002" && i.Sum.HasValue && i.Sum.Value > 0),
            Status = "GENERATED",
            CreatedBy = userId
        };
        var batchId = await _repo.CreateBatchAsync(batch);
        await _repo.SaveBatchDetailsAsync(batchId, checkedItems);
        return batchId;
    }

    public async Task<TaxBatchGenerateResult> GenerateAsync(long batchId)
    {
        var batch = await _repo.GetBatchAsync(batchId);
        if (batch == null) throw new ArgumentException($"批次不存在: {batchId}");
        if (batch.Details.Count == 0) throw new ArgumentException("批次无勾选明细");

        // 幂等防双击/并发：原子抢占生成锁（仅 GENERATED 可抢占为 GENERATING）
        var locked = await _repo.TryBeginGenerateAsync(batchId);
        if (!locked)
            throw new InvalidOperationException("该批次正在生成中或状态不可生成，请勿重复点击");

        try
        {
            // 1. 写 U8 中间表 tax_CheckingLog（checkTime=批次时间；开发=ufdata_008.dbo，生产=本库 dbo）
            var items = batch.Details.Select(d => new TaxBatchItemDto
            {
                Idlsid = d.Idlsid,
                TaxAutoid = d.TaxAutoid,
                Cdlcode = d.Cdlcode,
                Ddate = d.Ddate,
                Ccuscode = d.Ccuscode,
                Ccusname = d.Ccusname,
                Cinvcode = d.Cinvcode,
                Cinvname = d.Cinvname,
                Cinvstd = d.Cinvstd,
                Quantity = d.Quantity,
                UnitPrice = d.UnitPrice,
                Sum = d.Sum,
                TaxRate = d.TaxRate,
                Cinvccode = d.Cinvccode,
                Memo = d.Memo
            }).ToList();
            var written = await _erpRepo.WriteCheckingLogAsync(batch.CheckTime, items);
            if (!written) throw new InvalidOperationException("写入 U8 勾选中间表失败");

            // 2. 调 U8 SP 生成开票数据（多结果集）；ERP 连接/执行失败返回 null
            var resultSets = await _erpRepo.CallGenerateTaxInvoiceDataAsync(batch.CheckTime);
            if (resultSets == null)
                throw new InvalidOperationException("调用 U8 生成存储过程失败（ERP 连接异常），请检查 ERP 数据库连接");

            // 3. 结果落库
            await _repo.SaveBatchResultsAsync(batchId, resultSets);

            // 4. 更新批次统计：结果行数取发票基本信息（结果集2）行数，折扣质疑数取勾选明细标记
            var resultCount = resultSets.FirstOrDefault(r => r.ResultSet == 2)?.Rows.Count ?? 0;
            // 生成成功 → 置回 GENERATED（已生成，可导出）
            await _repo.UpdateBatchStatsAsync(batchId, resultCount, batch.ZkWarnCount, "GENERATED");

            _logger.LogInformation("[TaxBatchInvoice] 生成完成: batchId={BatchId}, 结果行数={ResultCount}",
                batchId, resultCount);
            return new TaxBatchGenerateResult
            {
                BatchId = batchId,
                ResultCount = resultCount,
                ZkWarnCount = batch.ZkWarnCount
            };
        }
        catch (Exception ex)
        {
            // 生成失败 → 释放生成锁（回退 GENERATED 允许重试）+ 清理中间表
            try
            {
                var cleaned = await _erpRepo.DeleteCheckingLogAsync(batch.CheckTime);
                _logger.LogWarning("[TaxBatchInvoice] 生成失败已清理中间表: batchId={BatchId}, cleaned={Cleaned}, error={Message}",
                    batchId, cleaned, ex.Message);
            }
            catch (Exception cleanEx)
            {
                _logger.LogWarning(cleanEx, "[TaxBatchInvoice] 清理中间表失败: batchId={BatchId}", batchId);
            }
            try
            {
                await _repo.UnlockGenerateAsync(batchId);
            }
            catch (Exception unlockEx)
            {
                _logger.LogWarning(unlockEx, "[TaxBatchInvoice] 释放生成锁失败: batchId={BatchId}，状态可能停留在 GENERATING", batchId);
            }
            throw;
        }
    }

    public Task<TaxBatchDto?> GetBatchAsync(long batchId) => _repo.GetBatchAsync(batchId);

    public Task<PagedResult<TaxBatchDto>> ListBatchesAsync(int page, int pageSize)
        => _repo.ListBatchesAsync(page, pageSize);

    // ==================== 导出 ====================

    public async Task<byte[]> ExportBatchAsync(long batchId, long templateId)
    {
        var batch = await _repo.GetBatchAsync(batchId);
        if (batch == null) throw new ArgumentException($"批次不存在: {batchId}");

        var template = await _repo.GetTemplateAsync(templateId);
        if (template == null) throw new ArgumentException($"模板不存在: {templateId}");

        return await _excel.ExportBatchAsync(template, batch.ResultSets);
    }

    // ==================== 模板 ====================

    public async Task<TaxTemplateDto> UploadTemplateAsync(byte[] fileBytes, string fileName, long userId)
    {
        var draft = await _excel.ParseTemplateAsync(fileBytes, fileName);

        // 自动映射：按字段字典匹配表头（精确/包含匹配）
        var fieldDict = await _repo.ListFieldDictAsync();
        foreach (var m in draft.ColumnMaps)
        {
            var match = fieldDict.FirstOrDefault(f =>
                string.Equals(f.FieldName, m.TemplateCol, StringComparison.OrdinalIgnoreCase) ||
                string.Equals(f.Label, m.TemplateCol, StringComparison.OrdinalIgnoreCase) ||
                (m.TemplateCol.Contains(f.Label) && f.Label.Length >= 2));
            if (match != null)
            {
                m.ResultSet = match.ResultSet;
                m.SourceField = match.FieldName;
                m.MapStatus = "AUTO";
            }
        }

        // 保存为版本（含模板原始字节，导出时以模板为底填充）
        draft.FileBytes = fileBytes;
        var templateId = await _repo.SaveTemplateAsync(draft);
        draft.Id = templateId;
        return draft;
    }

    public async Task SaveTemplateMappingsAsync(long templateId, List<TaxTemplateColumnMapDto> mappings)
    {
        await _repo.UpdateTemplateMappingsAsync(templateId, mappings);
    }

    public Task<List<TaxTemplateDto>> ListTemplatesAsync() => _repo.ListTemplatesAsync();

    public Task DeleteTemplateAsync(long templateId) => _repo.DeleteTemplateAsync(templateId);

    public Task ActivateTemplateAsync(long templateId) => _repo.ActivateTemplateAsync(templateId);

    public Task<List<TaxFieldDictDto>> ListFieldDictAsync() => _repo.ListFieldDictAsync();

    // ==================== 基础数据 ====================

    public Task<PagedResult<TaxGoodsTaxCodeDto>> ListGoodsTaxCodesAsync(string? keyword, int page, int pageSize)
        => _repo.ListGoodsTaxCodesAsync(keyword, page, pageSize);

    public async Task<bool> SaveGoodsTaxCodeAsync(TaxGoodsTaxCodeDto item)
    {
        // 增加/编辑：先回填 U8 inventory.cinvdefine5（空值跳过；写失败/分类不存在抛异常中止），
        // 并同步 U8 基准表（定时修复取数源），成功后再写本地，避免"本地已保存而 U8 未回填"的静默不一致。
        await _erpRepo.BackfillInventoryTaxCodeAsync(new[] { (item.Cinvccode, item.GoodsTaxCode) });
        await _erpRepo.UpsertGoodsTaxCodeBaselinesAsync(new[] { (item.Cinvccode, item.Cinvcname, item.GoodsTaxCode) });
        return await _repo.SaveGoodsTaxCodeAsync(item);
    }

    public Task<bool> DeleteGoodsTaxCodeAsync(string cinvccode)
        => _repo.DeleteGoodsTaxCodeAsync(cinvccode);

    public Task<PagedResult<TaxCustomerInfoDto>> ListCustomerInfosAsync(string? keyword, int page, int pageSize)
        => _repo.ListCustomerInfosAsync(keyword, page, pageSize);

    public async Task<bool> SaveCustomerInfoAsync(TaxCustomerInfoDto item)
    {
        // 客户开票信息回写 U8 Customer（参照商品税收编码逻辑）：
        // 先回填 U8 成功后再写本地，避免"本地已保存而 U8 未回写"的静默不一致。
        // 单条保存：U8 未找到该客户仍抛异常中止（单条操作可立即修正）；同名多行全部更新（与"检查修复 U8"原则一致）。
        var notFound = await _erpRepo.BackfillCustomerInfoAsync(new[] { item });
        if (notFound.Count > 0)
            throw new InvalidOperationException($"U8 中未找到客户 {notFound[0]}，未回写客户开票信息");
        // 同步 U8 基准表（定时修复 dflproc_taxRepairCustomerU8 的取数源），与客户档案回写同批完成
        await _erpRepo.UpsertCustomerInfoBaselinesAsync(new[] { item });
        return await _repo.SaveCustomerInfoAsync(item);
    }

    public Task<bool> DeleteCustomerInfoAsync(int autoid)
        => _repo.DeleteCustomerInfoAsync(autoid);

    public async Task<TaxBaseDataImportResult> ImportBaseDataAsync(byte[] fileBytes, string type)
    {
        var result = new TaxBaseDataImportResult();
        var (goods, customers, errors) = await _excel.ParseBaseDataAsync(fileBytes, type);
        result.Errors.AddRange(errors);

        // TD-IMPORT 修复：区分「成功新增 / 已有更新 / 失败」，供前端详细提示。
        // 文件级失败（格式无效/加密/损坏）时 errors 非空且记录数为 0 → Failed 保持 0，Errors 承载原因。
        if (type == "goods")
        {
            result.Total = goods.Count;
            if (goods.Count > 0)
            {
                // 导入：先批量回填 U8 inventory.cinvdefine5（空值跳过；任一条写失败/分类不存在抛异常中止，
                // 本地不落库，前端可据错误修正后重导），再同步 U8 基准表（定时修复取数源），最后 upsert 本地。
                await _erpRepo.BackfillInventoryTaxCodeAsync(
                    goods.Select(g => (g.Cinvccode, g.GoodsTaxCode)).ToList());
                await _erpRepo.UpsertGoodsTaxCodeBaselinesAsync(
                    goods.Select(g => (g.Cinvccode, g.Cinvcname, g.GoodsTaxCode)).ToList());
                (result.Inserted, result.Updated) = await _repo.UpsertGoodsTaxCodesAsync(goods);
                result.Success = result.Inserted + result.Updated;
            }
        }
        else if (type == "customer")
        {
            result.Total = customers.Count;
            if (customers.Count > 0)
            {
                // 导入：先批量回填 U8 Customer（客户名称空跳过；同名多行全部更新）。
                // U8 中未找到的客户跳过回写并计入失败明细（不中止导入），本地照常 upsert，
                // 待 U8 建客户后再用"检查修复 U8"补齐。
                var notFound = await _erpRepo.BackfillCustomerInfoAsync(customers);
                foreach (var name in notFound)
                    result.Errors.Add($"U8 中未找到客户 {name}，已跳过 U8 回写（本地已保存）");
                // 同步 U8 基准表（定时修复取数源）：与本地 upsert 同批，U8 中未找到的客户也同步基准，
                // 待 U8 建客户后由计划任务 dflproc_taxRepairCustomerU8 自动补齐
                await _erpRepo.UpsertCustomerInfoBaselinesAsync(customers);
                (result.Inserted, result.Updated) = await _repo.UpsertCustomerInfosAsync(customers);
                result.Success = result.Inserted + result.Updated;
            }
        }
        result.Failed = result.Total - result.Success;
        if (result.Failed < 0) result.Failed = 0;
        return result;
    }

    public Task<Dictionary<string, string>> GetBaseDataColumnMapAsync(string type)
        => _excel.GetColumnMapAsync(type);

    public Task<bool> SaveBaseDataColumnMapAsync(string type, Dictionary<string, string> map, long? userId)
        => _excel.SaveColumnMapAsync(type, map, userId);

    public async Task<int> ClearBaseDataAsync(string type, string confirmToken, long? userId)
    {
        // 二次确认标记：前端弹窗要求输入 CLEAR 才能执行，防止误触
        if (confirmToken != "CLEAR")
            throw new InvalidOperationException("清空确认标记不正确，请输入 CLEAR 后重试");
        _logger.LogWarning("[ClearBaseData] 用户 {UserId} 清空基础数据 type={Type}", userId, type);
        // 先清空 U8 基准表（定时修复取数源）再清本地 PG：若本地已清空而基准残留，
        // 计划任务 dflproc_taxRepairBaseData 会用旧基准把已清空的数据回写 U8
        switch (type)
        {
            case "goods":
                await _erpRepo.ClearGoodsTaxCodeBaselinesAsync();
                return await _repo.ClearGoodsTaxCodesAsync();
            case "customer":
                await _erpRepo.ClearCustomerInfoBaselinesAsync();
                return await _repo.ClearCustomerInfosAsync();
            default:
                throw new ArgumentException($"不支持的基础数据类型: {type}");
        }
    }

    public async Task<TaxU8RepairResult> RepairGoodsU8Async()
    {
        // 以本地商品税收编码为准（空值分类不参与修复，避免把 U8 值写空）
        var all = await _repo.GetAllGoodsTaxCodesAsync();
        var map = all
            .Where(g => !string.IsNullOrWhiteSpace(g.Cinvccode) && !string.IsNullOrWhiteSpace(g.GoodsTaxCode))
            .GroupBy(g => g.Cinvccode)
            .ToDictionary(g => g.Key, g => g.First().GoodsTaxCode);
        if (map.Count == 0)
            return new TaxU8RepairResult { Repaired = 0, Mismatch = 0 };

        var result = await _erpRepo.RepairInventoryTaxCodesAsync(map);
        _logger.LogInformation("[RepairGoodsU8] 完成：回填 {Repaired} 条，未修复 {Mismatch} 条",
            result.Repaired, result.Mismatch);
        return result;
    }

    public async Task<TaxU8RepairResult> RepairCustomerU8Async()
    {
        // 以本地客户开票信息为准（客户名称空不参与修复，避免无法定位 U8 客户行）
        var all = await _repo.GetAllCustomerInfosAsync();
        var valid = all
            .Where(c => !string.IsNullOrWhiteSpace(c.CustomerName))
            .ToList();
        if (valid.Count == 0)
            return new TaxU8RepairResult { Repaired = 0, Mismatch = 0 };

        var result = await _erpRepo.RepairCustomerInfosAsync(valid);
        _logger.LogInformation("[RepairCustomerU8] 完成：回填 {Repaired} 条，未修复 {Mismatch} 条",
            result.Repaired, result.Mismatch);
        return result;
    }
}
