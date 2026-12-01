using EAMS2026.Application.Common.Interfaces.Erp;
using EAMS2026.Application.Common.Interfaces.System;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using Microsoft.Extensions.Logging;
using System.Text.RegularExpressions;

namespace EAMS2026.Application.Services.Erp;

/// <summary>
/// 税票管理服务实现
/// 迁移自原税票查询系统 BLLTaxInvoice：备注解析、ERP关联、自动核销
/// </summary>
public partial class TaxInvoiceService : ITaxInvoiceService
{
    private readonly ITaxInvoiceRepository _taxRepo;
    private readonly ITaxErpRepository _erpRepo;
    private readonly ITaxExcelImportService _excelService;
    private readonly IDataPermissionContext _dataPermissionContext;
    private readonly ISalespersonInfoProvider _salespersonInfoProvider;
    private readonly ILogger<TaxInvoiceService> _logger;

    public TaxInvoiceService(
        ITaxInvoiceRepository taxRepo,
        ITaxErpRepository erpRepo,
        ITaxExcelImportService excelService,
        IDataPermissionContext dataPermissionContext,
        ISalespersonInfoProvider salespersonInfoProvider,
        ILogger<TaxInvoiceService> logger)
    {
        _taxRepo = taxRepo;
        _erpRepo = erpRepo;
        _excelService = excelService;
        _dataPermissionContext = dataPermissionContext;
        _salespersonInfoProvider = salespersonInfoProvider;
        _logger = logger;
    }

    // ==================== 导入 ====================

    public async Task<TaxImportResult> ImportInvoicesAsync(byte[] xlsxFile, long operatorId)
    {
        var invoices = _excelService.GetInvoices(xlsxFile);
        var result = new TaxImportResult { Total = invoices.Count };
        var notExistErp = new List<string>();

        foreach (var invoice in invoices)
        {
            try
            {
                // 1. 保存税票（存在则返回已有ID，IsNew=false）
                invoice.Main.CreatedBy = operatorId;  // 修复：应使用实际操作人而非硬编码 1
                var (id, isNew) = await _taxRepo.SaveInvoiceAsync(invoice);
                invoice.Main.Id = id;
                result.SavedCount++;

                // 已存在（重复导入）：
                //   - 已核销 → 跳过建关联/自动核销，避免重复写审计与重复核销
                //   - 未核销 → 仍执行下方建关联+自动核销（补核销）。
                //     背景：ODBC(@P1) 报错/ERP 不可达时导入成功的票未建关联/未核销，
                //     修复后重导同一文件应能补上；若一律 continue，这类票将永远无法
                //     通过重导触发自动核销（只能手工核销）。
                if (!isNew)
                {
                    var existingRefs = await _taxRepo.GetTaxRefErpsAsync(id);
                    if (existingRefs.Any(r => r.Verified)) continue;
                }

                // 2. 解析备注，建立税票-ERP关联
                var bzCodes = AnalyzeBz5(invoice.Main.Bz);
                notExistErp.AddRange(await InitTaxRefErpAsync(id, invoice.Main, bzCodes));

                // 3. 自动核销（多条候选无法唯一确认时标记待确认）
                var (verified, ambiguous) = await AutoVerificationAsync(id, invoice.Main, bzCodes, operatorId);
                if (verified)
                    result.VerifiedCount++;
                else
                {
                    result.UnverifiedSdphm.Add(invoice.Main.Sdphm);
                    if (ambiguous) result.AmbiguousSdphm.Add(invoice.Main.Sdphm);
                }
            }
            catch (Exception ex)
            {
                // 单张失败不中断整体导入：记录原因后继续处理后续税票
                var sdphm = invoice.Main.Sdphm;
                result.FailReasons[sdphm] = ex.Message;
                _logger.LogWarning(ex, "[TaxImport] 单张导入失败: 数电票={Sdphm}", sdphm);
            }
        }

        result.NotExistErp = notExistErp.Count > 0
            ? string.Join(";", notExistErp.Distinct())
            : string.Empty;

        _logger.LogInformation("[TaxImport] 导入完成: 总数={Total}, 保存={Saved}, 自动核销={Verified}",
            result.Total, result.SavedCount, result.VerifiedCount);
        return result;
    }

    // ==================== 备注解析 ====================

    /// <summary>解析税票备注：F=ERP发货单, D=销售订单(废弃), T=税票红冲(被红冲蓝字数电票号码)</summary>
    public static Dictionary<string, List<string>> AnalyzeBz5(string bz)
    {
        var res = new Dictionary<string, List<string>>();
        var erpBz = BzErp(bz);
        foreach (var kv in erpBz)
        {
            if (res.ContainsKey(kv.Key)) res[kv.Key].AddRange(kv.Value);
            else res.Add(kv.Key, kv.Value);
        }
        var taxBz = BzTax(bz);
        foreach (var kv in taxBz)
        {
            if (res.ContainsKey(kv.Key)) res[kv.Key].AddRange(kv.Value);
            else res.Add(kv.Key, kv.Value);
        }
        return res;
    }

    /// <summary>解析备注中的 ERP 单据（F发货单/D订单），支持 / \ | 分隔多单号</summary>
    private static Dictionary<string, List<string>> BzErp(string bz)
    {
        var erp = new Dictionary<string, List<string>>();
        var matches = BzErpRegex().Matches(bz.ToUpperInvariant());
        foreach (Match s in matches)
        {
            var dlcodes = s.Value;
            var bzH = dlcodes[..1];
            var bzS = dlcodes[1..];
            var bzs = bzS.Split(new[] { '/', '\\', '|' }, StringSplitOptions.RemoveEmptyEntries);
            var list = bzs.Select(b => b.Trim()).Where(b => b.Length > 0).ToList();
            if (list.Count == 0) continue;
            if (erp.ContainsKey(bzH)) erp[bzH].AddRange(list);
            else erp.Add(bzH, list);
        }
        return erp;
    }

    /// <summary>解析备注中的红冲税票（T：被红冲蓝字数电票号码：20位）</summary>
    private static Dictionary<string, List<string>> BzTax(string bz)
    {
        var tax = new Dictionary<string, List<string>>();
        var matches = BzTaxRegex().Matches(bz.ToUpperInvariant());
        foreach (Match s in matches)
        {
            var sdphm = s.Groups[1].Value;
            if (tax.ContainsKey("T")) tax["T"].Add(sdphm);
            else tax.Add("T", new List<string> { sdphm });
        }
        return tax;
    }

    [GeneratedRegex(@"[FD]{1}\d*([\\|/]{1}\d*)*")]
    private static partial Regex BzErpRegex();

    [GeneratedRegex(@"被红冲蓝字数电票号码：(\d{20})")]
    private static partial Regex BzTaxRegex();

    // ==================== 建立税票-ERP关联 ====================

    /// <summary>根据备注解析结果建立税票-ERP关联，返回ERP中不存在的单据号</summary>
    private async Task<List<string>> InitTaxRefErpAsync(long taxId, TaxBillMain main, Dictionary<string, List<string>> bzCodes)
    {
        var notExist = new List<string>();

        foreach (var kv in bzCodes)
        {
            switch (kv.Key)
            {
                case "F": // 发货单
                    foreach (var code in kv.Value)
                    {
                        var refs = await FillTaxRefErpModelAsync(taxId, main, "F" + code);
                        var valid = refs.Where(r => !string.IsNullOrEmpty(r.ErpCode)).ToList();
                        if (valid.Count == 0) notExist.Add(code);
                        foreach (var r in valid)
                        {
                            if (!await _taxRepo.TaxRefErpExistsAsync(r.TaxId, r.ErpMainId, r.ErpVouchType))
                                await _taxRepo.InsertTaxRefErpAsync(r);
                        }
                    }
                    break;
                case "T": // 红冲票
                    foreach (var sdphm in kv.Value)
                    {
                        var refs = await FillTaxRefErpModelAsync(taxId, main, "T" + sdphm);
                        var valid = refs.Where(r => !string.IsNullOrEmpty(r.ErpCode)).ToList();
                        if (valid.Count == 0) notExist.Add(sdphm);
                        foreach (var r in valid)
                        {
                            if (!await _taxRepo.TaxRefErpExistsAsync(r.TaxId, r.ErpMainId, r.ErpVouchType))
                                await _taxRepo.InsertTaxRefErpAsync(r);
                        }
                    }
                    break;
                default:
                    break;
            }
        }
        return notExist;
    }

    /// <summary>根据税票备注代码填充 TaxRefErp 模型（F:查ERP发货单；T:查被冲红税票）</summary>
    private async Task<List<TaxRefErp>> FillTaxRefErpModelAsync(long taxId, TaxBillMain main, string taxErpCode)
    {
        var list = new List<TaxRefErp>();
        var codeType = Regex.Match(taxErpCode, "^[a-zA-Z]*").Value;
        var codeNum = Regex.Match(taxErpCode, "[0-9]*$").Value;

        switch (codeType)
        {
            case "F": // 发货单号
                var dispatches = await _erpRepo.QueryDispatchByCodeAsync(codeNum);
                foreach (var dl in dispatches)
                {
                    list.Add(new TaxRefErp
                    {
                        TaxId = taxId,
                        TaxDate = main.Kprq,
                        Fphm = main.Sdphm,
                        TaxErpCode = taxErpCode,
                        Verified = false,
                        ErpVouchType = "F",
                        ErpCode = dl.CDLCode,
                        ErpCusName = dl.CCusName,
                        ErpCusContact = dl.CCusPerson ?? string.Empty,
                        ErpCusAbbName = dl.CCusCode,
                        ErpDate = dl.DDate,
                        ErpJe = dl.ErpJe,
                        ErpMainId = dl.Dlid
                    });
                }
                break;
            case "T": // 冲红税票
                var source = await _taxRepo.GetMainBySdphmAsync(codeNum, null);
                if (source != null)
                {
                    list.Add(new TaxRefErp
                    {
                        TaxId = taxId,
                        TaxDate = main.Kprq,
                        Fphm = main.Sdphm,
                        TaxErpCode = taxErpCode,
                        Verified = false,
                        ErpVouchType = "T",
                        ErpCode = source.Sdphm,
                        ErpCusName = source.Gfmc,
                        ErpDate = source.Kprq,
                        ErpJe = source.Jshj ?? source.Hjje + source.Hjse,
                        ErpMainId = source.Id
                    });
                }
                break;
            default:
                break;
        }
        return list;
    }

    // ==================== 自动核销 ====================

    /// <summary>
    /// 自动核销：
    /// F发货单 — 税票金额 == 发货单明细金额之和；
    ///          多条候选时仅当「客户名称+金额」同时完全匹配的唯一单据才自动核销，否则待确认
    /// T红冲   — 红冲票金额 == 被冲票金额
    /// 核销成功保存核销记录并回写ERP字段（仅回写实际核销的单据）
    /// </summary>
    private async Task<(bool Verified, bool Ambiguous)> AutoVerificationAsync(long taxId, TaxBillMain main, Dictionary<string, List<string>> bzCodes, long operatorId)
    {
        var taxFphm = main.Sdphm ?? main.Fphm;
        decimal? taxJe = main.Jshj ?? main.Hjje + main.Hjse;
        var verifiedTargets = new List<(long ErpMainId, string VouchType)>();
        var ambiguous = false;

        foreach (var kv in bzCodes)
        {
            switch (kv.Key)
            {
                case "T": // 红冲票验证
                    var sourceInvoices = new List<TaxBillMain>();
                    foreach (var fphm in kv.Value)
                    {
                        if (!sourceInvoices.Any(e => e.Sdphm == fphm))
                        {
                            var src = await _taxRepo.GetMainBySdphmAsync(fphm, null);
                            if (src != null) sourceInvoices.Add(src);
                        }
                    }
                    var erpJeT = sourceInvoices.Sum(s => s.Jshj ?? s.Hjje + s.Hjse);
                    if (taxJe == erpJeT && sourceInvoices.Count > 0)
                    {
                        foreach (var src in sourceInvoices)
                        {
                            await _taxRepo.SaveVerificationAsync(new TaxVerificationMain
                            {
                                VmTaxVeriSrcMid = taxId,
                                VmTaxVeriSrcFphm = taxFphm,
                                VmTaxVeriSrcBzcode = src.Sdphm ?? src.Fphm,
                                VmTaxVeriDestCode = src.Sdphm ?? src.Fphm,
                                VmTaxVeriDestId = src.Id,
                                VmTaxVeriDestVouchType = "T",
                                VmTaxVeriDestJe = src.Jshj ?? src.Hjje + src.Hjse,
                                VmVerificationJe = erpJeT,
                                VmTaxVeriSrcJe = taxJe,
                                CreatedBy = operatorId
                            }, new List<TaxVerificationDetail>());
                            verifiedTargets.Add((src.Id, "T"));
                        }
                    }
                    break;
                case "F": // 发货单验证
                    // 1. 汇总候选并按发货单号去重（避免同一单据重复计入）
                    var candidates = new List<ErpDispatchDto>();
                    foreach (var dlc in kv.Value)
                    {
                        var found = await _erpRepo.QueryDispatchByCodeAsync(dlc);
                        foreach (var c in found)
                        {
                            if (!candidates.Any(e => e.CDLCode == c.CDLCode))
                                candidates.Add(c);
                        }
                    }

                    // 2. 判定核销（先按客户名称过滤，再判金额）：
                    //    - 单条候选 ErpJe == taxJe → 核销该条（原逻辑，唯一匹配）
                    //    - 多条候选「客户名一致子集」金额总计 == taxJe → 整组核销（一票对多单）
                    //    - 其余（客户名不一致 / 金额总计不匹配）→ 待人工确认（ambiguous）
                    var cusMatched = candidates.Where(d =>
                        string.Equals(d.CCusName, main.Gfmc, StringComparison.OrdinalIgnoreCase)).ToList();
                    var single = cusMatched.Where(d => d.ErpJe == taxJe).ToList();
                    var verified = single.Count == 1
                        ? single
                        : (cusMatched.Count > 1 && cusMatched.Sum(d => d.ErpJe) == taxJe
                            ? cusMatched
                            : new List<ErpDispatchDto>());

                    if (candidates.Count > 1 && verified.Count == 0)
                        ambiguous = true; // 多条候选无法唯一确认 → 待确认

                    if (verified.Count > 0 && taxJe == verified.Sum(d => d.ErpJe))
                    {
                        foreach (var dl in verified)
                        {
                            await _taxRepo.SaveVerificationAsync(new TaxVerificationMain
                            {
                                VmTaxVeriSrcMid = taxId,
                                VmTaxVeriSrcFphm = taxFphm,
                                VmTaxVeriSrcBzcode = dl.CDLCode,
                                VmTaxVeriDestCode = dl.CDLCode,
                                VmTaxVeriDestId = dl.Dlid,
                                VmTaxVeriDestVouchType = "F",
                                VmTaxVeriDestJe = dl.ErpJe,
                                VmVerificationJe = verified.Sum(d2 => d2.ErpJe),
                                VmTaxVeriSrcJe = taxJe,
                                CreatedBy = operatorId
                            }, dl.Details.Select(dls => new TaxVerificationDetail
                            {
                                VdTaxVeriDestId = dls.Dlid,
                                VdTaxVeriDestDlsid = dls.IDLsID,
                                VdTaxVeriSrcMid = taxId,
                                VdVerificationDate = DateTime.Now,
                                VdVerificationQuantity = dls.IQuantity
                            }).ToList());

                            try
                            {
                                // 回写ERP发货单：税票号追加到cdefine12（写失败已由 SafeErpWriteAsync 抛异常，不再静默）
                                var erpFphm = string.IsNullOrEmpty(dl.CDefine12) ? string.Empty : dl.CDefine12;
                                var newTaxNo = erpFphm.Contains(taxFphm) ? erpFphm :
                                    string.IsNullOrEmpty(erpFphm) ? taxFphm : erpFphm + "," + taxFphm;
                                var taxNoWritten = await _erpRepo.UpdateDispatchTaxNoAsync(dl.Dlid, newTaxNo);
                                if (!taxNoWritten)
                                    throw new InvalidOperationException($"自动核销写入 ERP 发货单税票号失败（影响 0 行）: dlid={dl.Dlid}");

                                // 回写ERP发货单明细：验证金额/数量到cdefine26/27
                                foreach (var dls in dl.Details)
                                {
                                    var written = await _erpRepo.UpdateDispatchDetailVerificationAsync(dls.IDLsID, dls.IQuantity, dls.ISum);
                                    if (!written)
                                        throw new InvalidOperationException($"自动核销写入 ERP 发货单明细失败（影响 0 行）: idlsid={dls.IDLsID}");
                                }
                            }
                            catch
                            {
                                // P1-3 补偿：U8 回写失败时删除本条刚写入的 PG 核销审计，避免孤儿审计记录；
                                // 异常继续上抛中止本次自动核销（已成功条目两侧一致，保留）
                                await _taxRepo.DeleteVerificationAsync(taxId, dl.Dlid, "F");
                                throw;
                            }
                            verifiedTargets.Add((dl.Dlid, "F"));
                        }
                    }
                    break;
                default:
                    break;
            }
        }

        // 仅将实际核销的关联标记为已核销（避免多条候选时误标无关单据）
        foreach (var (erpMainId, vouchType) in verifiedTargets)
        {
            await _taxRepo.UpdateTaxRefErpVerificationAsync(taxId, erpMainId, vouchType, true);
        }
        return (verifiedTargets.Count > 0, ambiguous);
    }

    // ==================== 查询 ====================

    public async Task<PagedResult<TaxInvoiceViewRow>> QueryInvoicesAsync(TaxQueryParam param, long? userId = null)
    {
        if (userId.HasValue)
            await ApplyTaxDataScopeAsync(param, userId.Value);
        return await _taxRepo.QueryInvoicesAsync(param);
    }

    public async Task<PagedResult<TaxVerificationViewRow>> QueryVerificationsAsync(TaxQueryParam param, long? userId = null)
    {
        if (userId.HasValue)
            await ApplyTaxDataScopeAsync(param, userId.Value);
        return await _taxRepo.QueryVerificationsAsync(param);
    }

    /// <summary>
    /// 税票数据权限（推翻 Q11A，管理员可配置，走 DataPermissionContext，模块标识 tax_invoice）：
    /// 解析出的目标（部门/员工/销售员）映射为业务员姓名集合；ALL 或无可视目标时不限（ALL 含未核销）。
    /// 默认无配置时 Context 返回 SELF（本人销售员）；未映射销售员的用户 → 空结果。
    /// </summary>
    private async Task ApplyTaxDataScopeAsync(TaxQueryParam param, long userId)
    {
        var result = await _dataPermissionContext.ResolveAsync(userId, "tax_invoice");
        if (result.IsAll)
            return; // 全部税票（含未核销），不加限制

        // 非 ALL → 强制已核销
        param.Verified = true;

        // 目标（部门/员工/销售员）→ 业务员姓名集合（核销表 salesperson_name 冗余列直连过滤）
        var names = await ResolveVisibleSalespersonNamesAsync(userId, result);

        if (names is { Count: > 0 })
            param.SalespersonNames = names.ToArray();
        else
            param.SalespersonNames = new[] { "__NO_SALESPERSON__" }; // 无可视业务员 → 空结果
    }

    /// <summary>
    /// 解析当前用户可见业务员姓名集合（数据权限 → 部门/员工/销售员 → 业务员姓名）。
    /// 返回 null = ALL（不限）；返回空集合 = 无可见目标。供列表查询与按 id 查询共用（CR-10）。
    /// </summary>
    private async Task<HashSet<string>?> ResolveVisibleSalespersonNamesAsync(
        long userId, EAMS2026.Application.Common.Interfaces.System.DataPermissionResult result)
    {
        if (result.IsAll) return null;

        var names = new HashSet<string>(StringComparer.Ordinal);

        if (result.DepartmentIds is { Count: > 0 })
        {
            var deptNames = await _salespersonInfoProvider.GetSalespersonNamesByDepartmentIdsAsync(result.DepartmentIds);
            foreach (var n in deptNames)
                if (!string.IsNullOrWhiteSpace(n)) names.Add(n);
        }

        if (result.EmployeeIds is { Count: > 0 })
        {
            var empNames = await _salespersonInfoProvider.GetSalespersonNamesByEmployeeIdsAsync(result.EmployeeIds);
            foreach (var n in empNames.Values)
                if (!string.IsNullOrWhiteSpace(n)) names.Add(n);
        }

        if (result.SalespersonCodes is { Count: > 0 })
        {
            var codeNames = await _salespersonInfoProvider.GetSalespersonNamesByCodesAsync(result.SalespersonCodes);
            foreach (var n in codeNames.Values)
                if (!string.IsNullOrWhiteSpace(n)) names.Add(n);
        }

        return names;
    }

    public async Task<PagedResult<DispatchForTaxDto>> QueryDispatchForTaxAsync(TaxDispatchQueryParam param)
    {
        var (rows, total) = await _erpRepo.QueryDispatchForTaxAsync(param);
        return new PagedResult<DispatchForTaxDto>(rows, total, param.Page, param.PageSize);
    }

    public async Task<PagedResult<TaxDispatchSearchRowDto>> SearchDispatchesAsync(TaxDispatchSearchParam param)
    {
        var (rows, total) = await _erpRepo.QueryDispatchSearchAsync(param);
        var list = rows.ToList();
        // 批量标记已核销：发货单搜索列表禁用勾选用（已开票 cDefine12 前端判，已核销这里补）
        if (list.Count > 0)
        {
            var verified = await _taxRepo.GetVerifiedErpMainIdsAsync(list.Select(r => r.Dlid));
            foreach (var r in list)
                r.Verified = verified.Contains(r.Dlid);
        }
        return new PagedResult<TaxDispatchSearchRowDto>(list, total, param.Page, param.PageSize);
    }

    public async Task<TaxInvoiceDetailDto?> GetTaxInvoiceAsync(long taxId, long userId)
    {
        await EnsureTaxViewableAsync(taxId, userId);  // CR-10：按 id 查询同样受数据权限约束
        var main = await _taxRepo.GetMainAsync(taxId);
        if (main == null) return null;
        return new TaxInvoiceDetailDto
        {
            Main = main,
            Details = await _taxRepo.GetDetailsAsync(taxId),
            TaxRefErps = await _taxRepo.GetTaxRefErpsAsync(taxId)
        };
    }

    public async Task<List<TaxRefErp>> GetTaxRefErpsAsync(long taxId, long userId)
    {
        await EnsureTaxViewableAsync(taxId, userId);  // CR-10
        return await _taxRepo.GetTaxRefErpsAsync(taxId);
    }

    /// <summary>
    /// CR-10 修复：按 id 查询税票/发货单前做数据权限校验。
    /// 数据权限解析复用列表查询同一套逻辑（Context 模块标识 tax_invoice）：
    /// ALL → 放行（super_admin / 集中核销岗配置为 ALL 档）；非 ALL → 该税票关联的
    /// 任一业务员姓名须在可见业务员集合内，否则视同不存在。
    /// </summary>
    private async Task EnsureTaxViewableAsync(long taxId, long userId)
    {
        var result = await _dataPermissionContext.ResolveAsync(userId, "tax_invoice");
        if (result.IsAll) return;

        var allowedNames = await ResolveVisibleSalespersonNamesAsync(userId, result);
        if (allowedNames == null) return;          // 可见目标为空 → 视为全部（与列表查询一致）
        if (allowedNames.Count == 0)
            throw new UnauthorizedAccessException("无权限查看该税票");

        var refNames = await _taxRepo.GetRefErpSalespersonNamesAsync(taxId);
        if (refNames.Count == 0)
            throw new UnauthorizedAccessException("无权限查看该税票");
        if (!refNames.Overlaps(allowedNames))
            throw new UnauthorizedAccessException("无权限查看该税票");
    }

    /// <summary>全连通聚合：从指定税票出发 BFS，聚合相互关联的全部税票与发货单（批量查询，避免 N+1）</summary>
    public async Task<TaxVerifyGroupDto?> GetVerifyGroupAsync(long taxId, long userId)
    {
        await EnsureTaxViewableAsync(taxId, userId);  // CR-10：按 id 聚合查询同样受数据权限约束
        var start = await _taxRepo.GetMainAsync(taxId);
        if (start == null) return null;

        var visitedTax = new HashSet<long> { taxId };
        var visitedErp = new HashSet<long>();
        var allRefs = new List<TaxRefErp>();
        var refKey = new HashSet<(long TaxId, long ErpMainId, string VouchType)>();

        // BFS 逐层扩展：本层已访问税票 → 批量查其关联 → 新发货单 → 批量查其关联 → 新税票
        var layerTaxIds = new List<long> { taxId };
        while (layerTaxIds.Count > 0)
        {
            var refs = await _taxRepo.GetTaxRefErpsByTaxIdsAsync(layerTaxIds);
            var newErpIds = new List<long>();
            foreach (var r in refs)
            {
                var key = (r.TaxId, r.ErpMainId, r.ErpVouchType);
                if (!refKey.Add(key)) continue;
                allRefs.Add(r);
                if (visitedErp.Add(r.ErpMainId))
                    newErpIds.Add(r.ErpMainId);
            }
            if (newErpIds.Count == 0) break;

            var erRefs = await _taxRepo.GetTaxRefErpsByErpMainIdsAsync(newErpIds);
            var nextTaxIds = new List<long>();
            foreach (var er in erRefs)
            {
                var key = (er.TaxId, er.ErpMainId, er.ErpVouchType);
                if (!refKey.Add(key)) continue;
                allRefs.Add(er);
                if (visitedTax.Add(er.TaxId))
                    nextTaxIds.Add(er.TaxId);
            }
            layerTaxIds = nextTaxIds;
        }

        // 批量取全部关联税票主表
        var mains = (await _taxRepo.GetMainsByIdsAsync(visitedTax)).ToDictionary(m => m.Id);
        var taxes = new List<TaxVerifyGroupTaxDto>();
        foreach (var tid in visitedTax)
        {
            if (!mains.TryGetValue(tid, out var m)) continue;
            taxes.Add(new TaxVerifyGroupTaxDto
            {
                TaxId = m.Id, Sdphm = m.Sdphm, Fphm = m.Fphm, Kprq = m.Kprq,
                Gfmc = m.Gfmc, Jshj = m.Jshj ?? m.Hjje + m.Hjse, Bz = m.Bz
            });
        }
        var taxById = taxes.ToDictionary(t => t.TaxId);

        // 批量取全部发货单明细（F 类型）
        var fErpIds = visitedErp.Where(e => allRefs.Any(r => r.ErpMainId == e && r.ErpVouchType == "F")).ToList();
        var detailsByErp = (await _erpRepo.QueryDispatchDetailsByDlidsAsync(fErpIds))
            .GroupBy(d => d.Dlid)
            .ToDictionary(g => g.Key, g => g.ToList());

        var dispatches = new List<TaxVerifyGroupDispatchDto>();
        foreach (var erpMainId in visitedErp)
        {
            var refs = allRefs.Where(r => r.ErpMainId == erpMainId).ToList();
            var first = refs.FirstOrDefault();
            if (first == null) continue;
            dispatches.Add(new TaxVerifyGroupDispatchDto
            {
                ErpMainId = erpMainId,
                ErpCode = first.ErpCode,
                ErpVouchType = first.ErpVouchType,
                ErpCusName = first.ErpCusName,
                ErpJe = first.ErpJe,
                ErpDate = first.ErpDate,
                VerifiedJe = refs.Where(r => r.Verified).Sum(r => r.ErpJe),
                Relations = refs.Select(r => new TaxVerifyGroupRelationDto
                {
                    TaxId = r.TaxId,
                    TaxSdphm = taxById.TryGetValue(r.TaxId, out var t) ? t.Sdphm : string.Empty,
                    TaxJshj = taxById.TryGetValue(r.TaxId, out var tj) ? tj.Jshj : null,
                    Verified = r.Verified
                }).ToList(),
                // 发货单明细（含存货型号 cinvstd）
                Details = first.ErpVouchType == "F" && detailsByErp.TryGetValue(erpMainId, out var dets)
                    ? dets
                    : new List<ErpDispatchDetailDto>()
            });
        }

        return new TaxVerifyGroupDto { Taxes = taxes, Dispatches = dispatches };
    }

    /// <summary>批量核销/取消核销（逐项执行，含审计写删与ERP回写）</summary>
    public async Task<TaxVerifyBatchResult> BatchVerifyAsync(TaxVerifyBatchRequest request, long operatorId)
    {
        var result = new TaxVerifyBatchResult { Total = request.Items.Count };
        foreach (var item in request.Items)
        {
            try
            {
                var ok = await UpdateVerificationAsync(item.TaxId, item.ErpMainId, item.VouchType, item.Verification, operatorId);
                if (ok) result.Success++;
                else { result.Fail++; result.Errors.Add($"税票{item.TaxId}×单据{item.ErpMainId}: 核销状态更新失败"); }
            }
            catch (Exception ex)
            {
                result.Fail++;
                result.Errors.Add($"税票{item.TaxId}×单据{item.ErpMainId}: {ex.Message}");
            }
        }
        return result;
    }

    public async Task<bool> UpdateVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification, long operatorId)
    {
        var taxMain = await _taxRepo.GetMainAsync(taxId);
        // 勾选核销场景：搜索出的发货单尚未与当前税票建立关联时，自动建关联（仅 F 发货单）再核销
        if (verification && !await _taxRepo.TaxRefErpExistsAsync(taxId, erpMainId, vouchType))
        {
            if (vouchType != "F") return false;
            var dl = await _erpRepo.QueryDispatchByDlidAsync(erpMainId);
            if (dl == null) return false;
            await _taxRepo.InsertTaxRefErpAsync(new TaxRefErp
            {
                TaxId = taxId,
                TaxDate = taxMain?.Kprq,
                Fphm = taxMain?.Sdphm ?? string.Empty,
                TaxErpCode = $"F{dl.CDLCode}",
                Verified = false, // 先插入未核销，走下方统一更新置为 true
                ErpVouchType = "F",
                ErpCode = dl.CDLCode,
                ErpCusName = dl.CCusName,
                ErpCusContact = dl.CCusPerson ?? string.Empty,
                ErpCusAbbName = dl.CCusCode,
                ErpDate = dl.DDate,
                ErpJe = dl.ErpJe,
                ErpMainId = erpMainId
            });
        }

        // 构造审计参数（核销时；取消核销时忽略）
        TaxVerificationMain? auditMain = null;
        List<TaxVerificationDetail> auditDetails = new();
        if (verification)
        {
            var taxFphm = taxMain?.Sdphm ?? taxMain?.Fphm ?? string.Empty;
            decimal? taxJe = taxMain?.Jshj ?? (taxMain?.Hjje + taxMain?.Hjse);
            var refErp = await _taxRepo.GetTaxRefErpAsync(taxId, erpMainId, vouchType);
            auditMain = new TaxVerificationMain
            {
                VmTaxVeriSrcMid = taxId,
                VmTaxVeriSrcFphm = taxFphm,
                VmTaxVeriSrcBzcode = refErp?.TaxErpCode ?? refErp?.ErpCode ?? string.Empty,
                VmTaxVeriDestId = erpMainId,
                VmTaxVeriDestCode = refErp?.ErpCode ?? string.Empty,
                VmTaxVeriDestJe = refErp?.ErpJe,
                VmTaxVeriDestVouchType = vouchType,
                VmVerificationJe = taxJe,
                VmTaxVeriSrcJe = taxJe,
                CreatedBy = operatorId
            };
        }

        // 原子核销/取消核销：同一事务内更新关联状态 + 写审计/删审计，消除中间态
        var ok = await _taxRepo.ApplyVerificationAsync(taxId, erpMainId, vouchType, verification, auditMain, auditDetails);
        if (!ok) return false;

        // 回写ERP发货单税票号：按该发货单当前全部已核销关联重算（多票一单时追加/移除，避免单票覆盖）
        if (vouchType == "F")
        {
            try
            {
                var verifiedRefs = await _taxRepo.GetTaxRefErpsByErpMainIdAsync(erpMainId);
                var verifiedList = verifiedRefs.Where(r => r.Verified).ToList();
                // C1 修复：批量加载其它税票主表（N+1 → 单次 IN 查询），避免逐条 GetMainAsync
                var otherTaxIds = verifiedList
                    .Where(r => r.TaxId != taxId)
                    .Select(r => r.TaxId)
                    .Distinct()
                    .ToList();
                var otherMains = otherTaxIds.Count > 0
                    ? (await _taxRepo.GetMainsByIdsAsync(otherTaxIds)).ToDictionary(m => m.Id)
                    : new Dictionary<long, TaxBillMain>();

                var taxNos = new List<string>();
                foreach (var r in verifiedList)
                {
                    var m = r.TaxId == taxId ? taxMain : (otherMains.TryGetValue(r.TaxId, out var om) ? om : null);
                    var no = m?.Sdphm ?? m?.Fphm;
                    if (!string.IsNullOrEmpty(no) && !taxNos.Contains(no))
                        taxNos.Add(no);
                }
                var newTaxNo = taxNos.Count > 0 ? string.Join(",", taxNos) : null;
                await _erpRepo.UpdateDispatchTaxNoAsync(erpMainId, newTaxNo);

                // 明细核销标记清理（防回归：勿移除）——取消核销后若该发货单不再有任何
                // 已核销票，则反向清除 cdefine26/27 明细标记，避免"单已取消核销但明细仍标注已核实"。
                // 若仍有其他票核销（多票一单），保留明细标记（核销金额仍有效）。
                if (taxNos.Count == 0)
                {
                    var dl = await _erpRepo.QueryDispatchByDlidAsync(erpMainId);
                    if (dl?.Details != null)
                    {
                        foreach (var dls in dl.Details)
                        {
                            await _erpRepo.UpdateDispatchDetailVerificationAsync(dls.IDLsID, null, null);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                // 本地核销已保存，ERP 回写失败：记录日志并明确报错，避免静默不一致
                _logger.LogWarning(ex, "[TaxVerify] ERP 税票号回写失败: dlid={ErpMainId}, taxId={TaxId}", erpMainId, taxId);
                throw new InvalidOperationException(
                    "本地核销已保存，但 ERP 发货单税票号回写失败，请检查 ERP 连接后重新核销", ex);
            }
        }
        return true;
    }

    public async Task<bool> DeleteTaxRefErpAsync(long taxId, long? erpMainId, long operatorId)
    {
        // 数据一致性（防回归：勿移除）——删除「已核销关联」前必须先取消核销并回写 ERP，
        // 否则 ERP 发货单 cdefine12 会残留已删除的税票号且本地/ERP 永久不一致。
        if (erpMainId.HasValue)
        {
            // vouchType 仅 'F'（发货单）/'Y'；优先查 F（税票-发货单主场景）
            var ref_ = await _taxRepo.GetTaxRefErpAsync(taxId, erpMainId.Value, "F")
                ?? await _taxRepo.GetTaxRefErpAsync(taxId, erpMainId.Value, "Y");
            if (ref_ != null && ref_.Verified)
            {
                await UpdateVerificationAsync(taxId, erpMainId.Value, ref_.ErpVouchType, false, operatorId);
            }
            return await _taxRepo.DeleteTaxRefErpAsync(taxId, erpMainId.Value);
        }
        else
        {
            // 整票删除：逐条取消已核销关联后软删（多条发货单）
            var refs = await _taxRepo.GetTaxRefErpsAsync(taxId);
            foreach (var r_ in refs.Where(r => r.Verified))
            {
                await UpdateVerificationAsync(taxId, r_.ErpMainId, r_.ErpVouchType, false, operatorId);
            }
            return await _taxRepo.DeleteTaxRefErpAsync(taxId);
        }
    }
}
