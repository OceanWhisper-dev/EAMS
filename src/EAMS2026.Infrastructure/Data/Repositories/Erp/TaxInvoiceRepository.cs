using Dapper;
using EAMS2026.Domain.Common;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Entities.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 税票仓储实现（PostgreSQL 主库）
/// </summary>
public class TaxInvoiceRepository : ITaxInvoiceRepository
{
    private readonly DbConnectionFactory _db;

    public TaxInvoiceRepository(DbConnectionFactory db)
    {
        _db = db;
    }

    public async Task<bool> ExistsAsync(string sdphm, string? lbdm)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<bool>(
            @"SELECT EXISTS(SELECT 1 FROM erp_tax_bill_main
                WHERE sdphm = @Sdphm AND (@Lbdm IS NULL OR @Lbdm = '' OR lbdm = @Lbdm) AND is_deleted = FALSE)",
            new { Sdphm = sdphm, Lbdm = lbdm ?? string.Empty });
    }

    public async Task<(long Id, bool IsNew)> SaveInvoiceAsync(TaxInvoiceDto invoice)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();

        var existingId = await conn.ExecuteScalarAsync<long?>(
            @"SELECT id FROM erp_tax_bill_main
              WHERE sdphm = @Sdphm AND is_deleted = FALSE LIMIT 1",
            new { invoice.Main.Sdphm }, tx);
        if (existingId.HasValue && existingId.Value > 0)
        {
            tx.Commit();
            return (existingId.Value, false); // 已存在：调用方跳过建关联/自动核销，避免重复写审计
        }

        var main = invoice.Main;
        var mainId = await conn.ExecuteScalarAsync<long>(
            @"INSERT INTO erp_tax_bill_main
                (sdphm, fphm, djh, fpzl, lbdm, kprq, gfmc, gfsh, gfyhzh, gfdzdh,
                 xfmc, xfsh, xfyhzh, xfdzdh, hjje, hjse, jshj, bz, kpr, fhr, skr,
                 spbmbbh, hsbz, zfbz, fply, zsfp, fpfxdj, fpzt, created_by, updated_by)
              VALUES (@Sdphm, @Fphm, @Djh, @Fpzl, @Lbdm, @Kprq, @Gfmc, @Gfsh, @Gfyhzh, @Gfdzdh,
                 @Xfmc, @Xfsh, @Xfyhzh, @Xfdzdh, @Hjje, @Hjse, @Jshj, @Bz, @Kpr, @Fhr, @Skr,
                 @Spbmbbh, @Hsbz, @Zfbz, @Fply, @Zsfp, @Fpfxdj, @Fpzt, @CreatedBy, @UpdatedBy)
              RETURNING id",
            new
            {
                main.Sdphm, main.Fphm, main.Djh, main.Fpzl, main.Lbdm, main.Kprq, main.Gfmc,
                main.Gfsh, main.Gfyhzh, main.Gfdzdh, main.Xfmc, main.Xfsh, main.Xfyhzh, main.Xfdzdh,
                main.Hjje, main.Hjse, main.Jshj, main.Bz, main.Kpr, main.Fhr, main.Skr,
                main.Spbmbbh, main.Hsbz, main.Zfbz, main.Fply, main.Zsfp, main.Fpfxdj, main.Fpzt,
                // 操作人由 Service 层明确传入，不再静默兜底为 1（管理员）
                CreatedBy = main.CreatedBy,
                UpdatedBy = main.UpdatedBy
            }, tx);

        foreach (var d in invoice.Details)
        {
            d.BillId = mainId;
            await conn.ExecuteAsync(
                @"INSERT INTO erp_tax_bill_detail
                    (bill_id, xh, spmc, ggxh, jldw, dj, sl, je, slv, se, spbm, qyspbm,
                     syyhzcbz, lslbz, yhzcsm, jshj, tdywlx, sdphm)
                  VALUES (@BillId, @Xh, @Spmc, @Ggxh, @Jldw, @Dj, @Sl, @Je, @Slv, @Se, @Spbm, @Qyspbm,
                     @Syyhzcbz, @Lslbz, @Yhzcsm, @Jshj, @Tdywlx, @Sdphm)",
                d, tx);
        }

        tx.Commit();
        return (mainId, true); // 新建成功
    }

    public async Task<TaxBillMain?> GetMainBySdphmAsync(string sdphm, string? lbdm)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<TaxBillMain>(
            @"SELECT * FROM erp_tax_bill_main
              WHERE sdphm = @Sdphm AND (@Lbdm IS NULL OR @Lbdm = '' OR lbdm = @Lbdm) AND is_deleted = FALSE
              ORDER BY id DESC LIMIT 1",
            new { Sdphm = sdphm, Lbdm = lbdm ?? string.Empty });
    }

    public async Task<TaxBillMain?> GetMainAsync(long taxId)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<TaxBillMain>(
            "SELECT * FROM erp_tax_bill_main WHERE id = @TaxId AND is_deleted = FALSE", new { TaxId = taxId });
    }

    public async Task<List<TaxBillDetail>> GetDetailsAsync(long taxId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxBillDetail>(
            "SELECT * FROM erp_tax_bill_detail WHERE bill_id = @TaxId AND is_deleted = FALSE ORDER BY id",
            new { TaxId = taxId });
        return rows.ToList();
    }

    public async Task<PagedResult<TaxInvoiceViewRow>> QueryInvoicesAsync(TaxQueryParam param)
    {
        using var conn = _db.CreateConnection();
        var dp = new DynamicParameters();
        // 视图 v_erp_tax_invoice 已过滤 is_deleted（WHERE m.is_deleted = FALSE），无需再按视图列过滤
        var where = new List<string>();

        if (!string.IsNullOrEmpty(param.Sdphm)) { where.Add("v.sdphm ILIKE @Sdphm"); dp.Add("Sdphm", $"%{param.Sdphm}%"); }
        if (!string.IsNullOrEmpty(param.Fphm)) { where.Add("v.fphm ILIKE @Fphm"); dp.Add("Fphm", $"%{param.Fphm}%"); }
        if (!string.IsNullOrEmpty(param.Gfmc)) { where.Add("v.gfmc ILIKE @Gfmc"); dp.Add("Gfmc", $"%{param.Gfmc}%"); }
        if (param.KprqFrom.HasValue) { where.Add("v.kprq >= @KprqFrom"); dp.Add("KprqFrom", param.KprqFrom.Value); }
        if (param.KprqTo.HasValue) { where.Add("v.kprq < @KprqTo"); dp.Add("KprqTo", param.KprqTo.Value.AddDays(1)); }
        if (param.Verified.HasValue)
        {
            where.Add("v.b_verification = @Verified");
            dp.Add("Verified", param.Verified.Value);
        }
        // 数据权限：业务员仅看自己发货单（核销表冗余业务员姓名）关联的核销税票
        if (!string.IsNullOrEmpty(param.SalespersonName))
        {
            where.Add("v.tax_id IN (SELECT tax_id FROM erp_tax_ref_erp WHERE salesperson_name = @SalespersonName AND is_deleted = FALSE)");
            dp.Add("SalespersonName", param.SalespersonName);
        }
        if (param.SalespersonNames is { Length: > 0 })
        {
            where.Add("v.tax_id IN (SELECT tax_id FROM erp_tax_ref_erp WHERE salesperson_name = ANY(@SalespersonNames) AND is_deleted = FALSE)");
            dp.Add("SalespersonNames", param.SalespersonNames);
        }

        // 无过滤条件时不输出 WHERE（避免 "WHERE " 悬挂）
        var whereClause = where.Count > 0 ? "WHERE " + string.Join(" AND ", where) : "";
        var total = await conn.ExecuteScalarAsync<int>(
            $"SELECT COUNT(1) FROM (SELECT m.id FROM v_erp_tax_invoice v JOIN erp_tax_bill_main m ON m.id = v.tax_id {whereClause} GROUP BY m.id) t", dp);

        dp.Add("Offset", (param.Page - 1) * param.PageSize);
        dp.Add("PageSize", param.PageSize);
        // 每张税票取一行(取首条明细):xh 可能为 NULL,不能按 xh=MIN(xh) 匹配,改用 ROW_NUMBER 去重
        var items = await conn.QueryAsync<TaxInvoiceViewRow>(
            $@"SELECT t.* FROM (
                    SELECT v.*, v.b_verification AS Verified,
                           ROW_NUMBER() OVER (PARTITION BY v.tax_id ORDER BY v.xh NULLS LAST, v.tax_id) AS rn
                    FROM v_erp_tax_invoice v {whereClause}
                ) t
                WHERE t.rn = 1
                ORDER BY t.kprq DESC NULLS LAST, t.tax_id DESC
                OFFSET @Offset LIMIT @PageSize", dp);

        return new PagedResult<TaxInvoiceViewRow>(items, total, param.Page, param.PageSize);
    }

    public async Task<PagedResult<TaxVerificationViewRow>> QueryVerificationsAsync(TaxQueryParam param)
    {
        using var conn = _db.CreateConnection();
        var dp = new DynamicParameters();
        // 视图 v_erp_tax_invoice 已过滤 is_deleted（WHERE m.is_deleted = FALSE），无需再按视图列过滤
        var where = new List<string>();

        if (!string.IsNullOrEmpty(param.Sdphm)) { where.Add("v.sdphm ILIKE @Sdphm"); dp.Add("Sdphm", $"%{param.Sdphm}%"); }
        if (!string.IsNullOrEmpty(param.Fphm)) { where.Add("v.fphm ILIKE @Fphm"); dp.Add("Fphm", $"%{param.Fphm}%"); }
        if (!string.IsNullOrEmpty(param.Gfmc)) { where.Add("v.gfmc ILIKE @Gfmc"); dp.Add("Gfmc", $"%{param.Gfmc}%"); }
        if (param.KprqFrom.HasValue) { where.Add("v.kprq >= @KprqFrom"); dp.Add("KprqFrom", param.KprqFrom.Value); }
        if (param.KprqTo.HasValue) { where.Add("v.kprq < @KprqTo"); dp.Add("KprqTo", param.KprqTo.Value.AddDays(1)); }
        if (param.Verified.HasValue)
        {
            where.Add("(v.vm_verification_je IS NOT NULL) = @Verified");
            dp.Add("Verified", param.Verified.Value);
        }
        // 数据权限：业务员仅看自己发货单（核销表冗余业务员姓名）关联的核销税票
        if (!string.IsNullOrEmpty(param.SalespersonName))
        {
            where.Add("v.id IN (SELECT tax_id FROM erp_tax_ref_erp WHERE salesperson_name = @SalespersonName AND is_deleted = FALSE)");
            dp.Add("SalespersonName", param.SalespersonName);
        }
        if (param.SalespersonNames is { Length: > 0 })
        {
            where.Add("v.id IN (SELECT tax_id FROM erp_tax_ref_erp WHERE salesperson_name = ANY(@SalespersonNames) AND is_deleted = FALSE)");
            dp.Add("SalespersonNames", param.SalespersonNames);
        }

        // 无过滤条件时不输出 WHERE（避免 "WHERE " 悬挂）
        var whereClause = where.Count > 0 ? "WHERE " + string.Join(" AND ", where) : "";
        var total = await conn.ExecuteScalarAsync<int>(
            $"SELECT COUNT(1) FROM v_erp_tax_main_verification v {whereClause}", dp);

        dp.Add("Offset", (param.Page - 1) * param.PageSize);
        dp.Add("PageSize", param.PageSize);
        var items = await conn.QueryAsync<TaxVerificationViewRow>(
            $@"SELECT * FROM v_erp_tax_main_verification v {whereClause}
               ORDER BY v.kprq DESC NULLS LAST, v.id DESC
               OFFSET @Offset LIMIT @PageSize", dp);

        return new PagedResult<TaxVerificationViewRow>(items, total, param.Page, param.PageSize);
    }

    // ==================== 税票-ERP关联 ====================

    public async Task<bool> TaxRefErpExistsAsync(long taxId, long erpMainId, string vouchType)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<bool>(
            @"SELECT EXISTS(SELECT 1 FROM erp_tax_ref_erp
                WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId AND erp_vouch_type = @VouchType AND is_deleted = FALSE)",
            new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType });
    }

    public async Task<long> InsertTaxRefErpAsync(TaxRefErp item)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<long>(
            @"INSERT INTO erp_tax_ref_erp
                (tax_id, erp_code, erp_je, erp_cus_name, erp_date, erp_cus_abb_name, erp_cus_contact,
                 erp_vouch_type, tax_erp_code, erp_main_id, b_verification, tax_date, fphm, created_by, updated_by)
              VALUES (@TaxId, @ErpCode, @ErpJe, @ErpCusName, @ErpDate, @ErpCusAbbName, @ErpCusContact,
                 @ErpVouchType, @TaxErpCode, @ErpMainId, @Verified, @TaxDate, @Fphm, @CreatedBy, @UpdatedBy)
              RETURNING id",
            new
            {
                item.TaxId, item.ErpCode, item.ErpJe, item.ErpCusName, item.ErpDate, item.ErpCusAbbName,
                item.ErpCusContact, item.ErpVouchType, item.TaxErpCode, item.ErpMainId, item.Verified,
                item.TaxDate, item.Fphm,
                CreatedBy = item.CreatedBy > 0 ? item.CreatedBy : 1,
                UpdatedBy = item.UpdatedBy > 0 ? item.UpdatedBy : 1
            });
    }

    public async Task<bool> UpdateTaxRefErpVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            @"UPDATE erp_tax_ref_erp SET b_verification = @Verification, updated_at = NOW()
              WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId AND erp_vouch_type = @VouchType AND is_deleted = FALSE",
            new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType, Verification = verification }) > 0;
    }

    public async Task<TaxRefErp?> GetTaxRefErpAsync(long taxId, long erpMainId, string vouchType)
    {
        using var conn = _db.CreateConnection();
        return await conn.QueryFirstOrDefaultAsync<TaxRefErp>(
            @"SELECT *, b_verification AS Verified FROM erp_tax_ref_erp
              WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId AND erp_vouch_type = @VouchType AND is_deleted = FALSE",
            new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType });
    }

    public async Task<bool> DeleteTaxRefErpAsync(long taxId)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "UPDATE erp_tax_ref_erp SET is_deleted = TRUE, updated_at = NOW() WHERE tax_id = @TaxId",
            new { TaxId = taxId }) > 0;
    }

    public async Task<bool> DeleteTaxRefErpAsync(long taxId, long erpMainId)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            "UPDATE erp_tax_ref_erp SET is_deleted = TRUE, updated_at = NOW() WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId",
            new { TaxId = taxId, ErpMainId = erpMainId }) > 0;
    }

    public async Task<List<TaxRefErp>> GetTaxRefErpsAsync(long taxId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxRefErp>(
            "SELECT *, b_verification AS Verified FROM erp_tax_ref_erp WHERE tax_id = @TaxId AND is_deleted = FALSE", new { TaxId = taxId });
        return rows.ToList();
    }

    public async Task<List<TaxRefErp>> GetTaxRefErpsByTaxIdsAsync(IEnumerable<long> taxIds)
    {
        var ids = taxIds?.Distinct().ToList() ?? new List<long>();
        if (ids.Count == 0) return new List<TaxRefErp>();
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxRefErp>(
            @"SELECT *, b_verification AS Verified FROM erp_tax_ref_erp
              WHERE tax_id = ANY(@Ids) AND is_deleted = FALSE",
            new { Ids = ids });
        return rows.ToList();
    }

    public async Task<List<TaxRefErp>> GetTaxRefErpsByErpMainIdAsync(long erpMainId)
    {
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxRefErp>(
            "SELECT *, b_verification AS Verified FROM erp_tax_ref_erp WHERE erp_main_id = @ErpMainId AND is_deleted = FALSE", new { ErpMainId = erpMainId });
        return rows.ToList();
    }

    public async Task<List<TaxRefErp>> GetTaxRefErpsByErpMainIdsAsync(IEnumerable<long> erpMainIds)
    {
        var ids = erpMainIds?.Distinct().ToList() ?? new List<long>();
        if (ids.Count == 0) return new List<TaxRefErp>();
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxRefErp>(
            @"SELECT *, b_verification AS Verified FROM erp_tax_ref_erp
              WHERE erp_main_id = ANY(@Ids) AND is_deleted = FALSE",
            new { Ids = ids });
        return rows.ToList();
    }

    public async Task<List<TaxBillMain>> GetMainsByIdsAsync(IEnumerable<long> ids)
    {
        var idList = ids?.Distinct().ToList() ?? new List<long>();
        if (idList.Count == 0) return new List<TaxBillMain>();
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<TaxBillMain>(
            @"SELECT * FROM erp_tax_bill_main
              WHERE id = ANY(@Ids) AND is_deleted = FALSE",
            new { Ids = idList });
        return rows.ToList();
    }

    public async Task<HashSet<long>> GetVerifiedErpMainIdsAsync(IEnumerable<long> erpMainIds)
    {
        var ids = erpMainIds?.Distinct().ToList() ?? new List<long>();
        if (ids.Count == 0) return new HashSet<long>();
        using var conn = _db.CreateConnection();
        var rows = await conn.QueryAsync<long>(
            @"SELECT erp_main_id FROM erp_tax_ref_erp
              WHERE erp_main_id = ANY(@Ids) AND b_verification = TRUE AND is_deleted = FALSE",
            new { Ids = ids });
        return rows.ToHashSet();
    }

    // ==================== 核销审计 ====================

    public async Task SaveVerificationAsync(TaxVerificationMain main, List<TaxVerificationDetail> details)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();

        // 已存在同源同目标核销则更新，否则新建
        var existingId = await conn.ExecuteScalarAsync<long?>(
            @"SELECT v_mid FROM erp_tax_verification_main
              WHERE vm_tax_veri_src_mid = @SrcMid AND vm_tax_veri_dest_id = @DestId
                AND vm_tax_veri_dest_vouch_type = @VouchType
              LIMIT 1",
            new { SrcMid = main.VmTaxVeriSrcMid, DestId = main.VmTaxVeriDestId, VouchType = main.VmTaxVeriDestVouchType }, tx);

        long vmid;
        if (existingId.HasValue && existingId.Value > 0)
        {
            vmid = existingId.Value;
            await conn.ExecuteAsync(
                @"UPDATE erp_tax_verification_main SET vm_tax_veri_src_fphm = @SrcFphm,
                    vm_tax_veri_src_bzcode = @SrcBzcode, vm_tax_veri_dest_code = @DestCode,
                    vm_tax_veri_dest_je = @DestJe, vm_verification_je = @VerificationJe,
                    vm_tax_veri_src_je = @SrcJe, created_by = @CreatedBy
                  WHERE v_mid = @Vmid",
                new
                {
                    SrcFphm = main.VmTaxVeriSrcFphm,
                    SrcBzcode = main.VmTaxVeriSrcBzcode,
                    DestCode = main.VmTaxVeriDestCode,
                    DestJe = main.VmTaxVeriDestJe,
                    VerificationJe = main.VmVerificationJe,
                    SrcJe = main.VmTaxVeriSrcJe,
                    CreatedBy = main.CreatedBy,
                    Vmid = vmid
                }, tx);
            await conn.ExecuteAsync("DELETE FROM erp_tax_verification_detail WHERE v_mid = @Vmid", new { Vmid = vmid }, tx);
        }
        else
        {
            vmid = await conn.ExecuteScalarAsync<long>(
                @"INSERT INTO erp_tax_verification_main
                    (vm_tax_veri_src_mid, vm_tax_veri_src_fphm, vm_tax_veri_src_bzcode,
                     vm_tax_veri_dest_id, vm_tax_veri_dest_code, vm_tax_veri_dest_je,
                     vm_tax_veri_dest_vouch_type, vm_verification_je, vm_tax_veri_src_je, created_by)
                  VALUES (@SrcMid, @SrcFphm, @SrcBzcode, @DestId, @DestCode, @DestJe,
                     @VouchType, @VerificationJe, @SrcJe, @CreatedBy)
                  RETURNING v_mid",
                new
                {
                    SrcMid = main.VmTaxVeriSrcMid,
                    SrcFphm = main.VmTaxVeriSrcFphm,
                    SrcBzcode = main.VmTaxVeriSrcBzcode,
                    DestId = main.VmTaxVeriDestId,
                    DestCode = main.VmTaxVeriDestCode,
                    DestJe = main.VmTaxVeriDestJe,
                    VouchType = main.VmTaxVeriDestVouchType,
                    VerificationJe = main.VmVerificationJe,
                    SrcJe = main.VmTaxVeriSrcJe,
                    CreatedBy = main.CreatedBy
                }, tx);
        }

        foreach (var d in details)
        {
            d.VerificationMainId = vmid;
            await conn.ExecuteAsync(
                @"INSERT INTO erp_tax_verification_detail
                    (v_mid, vd_tax_veri_src_did, vd_tax_veri_dest_dlsid, vd_verification_quantity,
                     vd_verification_date, vd_tax_veri_dest_id, vd_tax_veri_src_mid)
                  VALUES (@VerificationMainId, @VdTaxVeriSrcDid, @VdTaxVeriDestDlsid, @VdVerificationQuantity,
                     @VdVerificationDate, @VdTaxVeriDestId, @VdTaxVeriSrcMid)",
                d, tx);
        }

        tx.Commit();
    }

    public async Task<bool> DeleteVerificationAsync(long taxId, long erpMainId, string vouchType)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();

        var vmid = await conn.ExecuteScalarAsync<long?>(
            @"SELECT v_mid FROM erp_tax_verification_main
              WHERE vm_tax_veri_src_mid = @TaxId AND vm_tax_veri_dest_id = @ErpMainId
                AND vm_tax_veri_dest_vouch_type = @VouchType
              LIMIT 1",
            new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType }, tx);

        if (!vmid.HasValue)
        {
            tx.Rollback();
            return false;
        }

        await conn.ExecuteAsync("DELETE FROM erp_tax_verification_detail WHERE v_mid = @Vmid", new { Vmid = vmid.Value }, tx);
        var deleted = await conn.ExecuteAsync(
            "DELETE FROM erp_tax_verification_main WHERE v_mid = @Vmid", new { Vmid = vmid.Value }, tx);
        tx.Commit();
        return deleted > 0;
    }

    /// <summary>原子核销/取消核销：同一事务内更新关联核销状态 + 写审计(核销)/删审计(取消)，消除中间态</summary>
    public async Task<bool> ApplyVerificationAsync(long taxId, long erpMainId, string vouchType, bool verification,
        TaxVerificationMain? auditMain, List<TaxVerificationDetail> auditDetails)
    {
        using var conn = _db.CreateConnection();
        conn.Open();
        using var tx = conn.BeginTransaction();

        // 1. 更新关联核销状态
        var updated = await conn.ExecuteAsync(
            @"UPDATE erp_tax_ref_erp SET b_verification = @Verification, updated_at = NOW()
              WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId AND erp_vouch_type = @VouchType AND is_deleted = FALSE",
            new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType, Verification = verification }, tx);
        if (updated == 0)
        {
            // 幂等重试：取消核销时关联可能已是 false（上次 ERP 回写失败后重试）。
            // 若记录仍存在则视为目标状态已满足，继续向下（删除审计 + ERP 回写重算）；
            // 仅记录不存在才返回 false。
            if (verification)
            {
                tx.Rollback();
                return false;
            }
            var stillExists = await conn.ExecuteScalarAsync<int>(
                @"SELECT 1 FROM erp_tax_ref_erp
                  WHERE tax_id = @TaxId AND erp_main_id = @ErpMainId AND erp_vouch_type = @VouchType AND is_deleted = FALSE",
                new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType }, tx);
            if (stillExists == 0)
            {
                tx.Rollback();
                return false;
            }
            // 记录存在且已是取消状态：跳过本地状态更新（已是目标值），
            // 不在此 return，继续执行下方「删除审计」分支后提交，保证事务一致。
        }

        if (verification && auditMain != null)
        {
            // 核销 → 写审计（主表 upsert + 明细）
            var existingId = await conn.ExecuteScalarAsync<long?>(
                @"SELECT v_mid FROM erp_tax_verification_main
                  WHERE vm_tax_veri_src_mid = @SrcMid AND vm_tax_veri_dest_id = @DestId
                    AND vm_tax_veri_dest_vouch_type = @VouchType
                  LIMIT 1",
                new { SrcMid = auditMain.VmTaxVeriSrcMid, DestId = auditMain.VmTaxVeriDestId, VouchType = auditMain.VmTaxVeriDestVouchType }, tx);

            long vmid;
            if (existingId.HasValue && existingId.Value > 0)
            {
                vmid = existingId.Value;
                await conn.ExecuteAsync(
                    @"UPDATE erp_tax_verification_main SET vm_tax_veri_src_fphm = @SrcFphm,
                        vm_tax_veri_src_bzcode = @SrcBzcode, vm_tax_veri_dest_code = @DestCode,
                        vm_tax_veri_dest_je = @DestJe, vm_verification_je = @VerificationJe,
                        vm_tax_veri_src_je = @SrcJe, created_by = @CreatedBy
                      WHERE v_mid = @Vmid",
                    new
                    {
                        SrcFphm = auditMain.VmTaxVeriSrcFphm,
                        SrcBzcode = auditMain.VmTaxVeriSrcBzcode,
                        DestCode = auditMain.VmTaxVeriDestCode,
                        DestJe = auditMain.VmTaxVeriDestJe,
                        VerificationJe = auditMain.VmVerificationJe,
                        SrcJe = auditMain.VmTaxVeriSrcJe,
                        CreatedBy = auditMain.CreatedBy,
                        Vmid = vmid
                    }, tx);
                await conn.ExecuteAsync("DELETE FROM erp_tax_verification_detail WHERE v_mid = @Vmid", new { Vmid = vmid }, tx);
            }
            else
            {
                vmid = await conn.ExecuteScalarAsync<long>(
                    @"INSERT INTO erp_tax_verification_main
                        (vm_tax_veri_src_mid, vm_tax_veri_src_fphm, vm_tax_veri_src_bzcode,
                         vm_tax_veri_dest_id, vm_tax_veri_dest_code, vm_tax_veri_dest_je,
                         vm_tax_veri_dest_vouch_type, vm_verification_je, vm_tax_veri_src_je, created_by)
                      VALUES (@SrcMid, @SrcFphm, @SrcBzcode, @DestId, @DestCode, @DestJe,
                         @VouchType, @VerificationJe, @SrcJe, @CreatedBy)
                      RETURNING v_mid",
                    new
                    {
                        SrcMid = auditMain.VmTaxVeriSrcMid,
                        SrcFphm = auditMain.VmTaxVeriSrcFphm,
                        SrcBzcode = auditMain.VmTaxVeriSrcBzcode,
                        DestId = auditMain.VmTaxVeriDestId,
                        DestCode = auditMain.VmTaxVeriDestCode,
                        DestJe = auditMain.VmTaxVeriDestJe,
                        VouchType = auditMain.VmTaxVeriDestVouchType,
                        VerificationJe = auditMain.VmVerificationJe,
                        SrcJe = auditMain.VmTaxVeriSrcJe,
                        CreatedBy = auditMain.CreatedBy
                    }, tx);
            }

            if (auditDetails != null)
            {
                foreach (var d in auditDetails)
                {
                    d.VerificationMainId = vmid;
                    await conn.ExecuteAsync(
                        @"INSERT INTO erp_tax_verification_detail
                            (v_mid, vd_tax_veri_src_did, vd_tax_veri_dest_dlsid, vd_verification_quantity,
                             vd_verification_date, vd_tax_veri_dest_id, vd_tax_veri_src_mid)
                          VALUES (@VerificationMainId, @VdTaxVeriSrcDid, @VdTaxVeriDestDlsid, @VdVerificationQuantity,
                             @VdVerificationDate, @VdTaxVeriDestId, @VdTaxVeriSrcMid)",
                        d, tx);
                }
            }
        }
        else if (!verification)
        {
            // 取消核销 → 删除审计（含明细）
            var vmid = await conn.ExecuteScalarAsync<long?>(
                @"SELECT v_mid FROM erp_tax_verification_main
                  WHERE vm_tax_veri_src_mid = @TaxId AND vm_tax_veri_dest_id = @ErpMainId
                    AND vm_tax_veri_dest_vouch_type = @VouchType
                  LIMIT 1",
                new { TaxId = taxId, ErpMainId = erpMainId, VouchType = vouchType }, tx);
            if (vmid.HasValue)
            {
                await conn.ExecuteAsync("DELETE FROM erp_tax_verification_detail WHERE v_mid = @Vmid", new { Vmid = vmid.Value }, tx);
                await conn.ExecuteAsync("DELETE FROM erp_tax_verification_main WHERE v_mid = @Vmid", new { Vmid = vmid.Value }, tx);
            }
        }

        tx.Commit();
        return true;
    }

    public async Task<List<(long Id, long ErpMainId)>> GetRefErpMissingSalespersonAsync(int limit = 5000)
    {
        using var conn = _db.CreateConnection();
        // 仅处理 NULL（新加列全为 NULL）；回填工具查不到 U8 业务员时写空串，避免死循环重复命中
        var rows = await conn.QueryAsync<(long Id, long ErpMainId)>(
            @"SELECT id AS Id, erp_main_id AS ErpMainId
              FROM erp_tax_ref_erp
              WHERE is_deleted = FALSE AND erp_vouch_type = 'F'
                AND salesperson_name IS NULL
              ORDER BY id
              LIMIT @Limit",
            new { Limit = limit });
        return rows.ToList();
    }

    /// <summary>取某税票关联的全部业务员姓名集合（用于按 id 查询的数据权限校验，CR-10 修复）</summary>
    public async Task<HashSet<string>> GetRefErpSalespersonNamesAsync(long taxId)
    {
        using var conn = _db.CreateConnection();
        var names = await conn.QueryAsync<string>(
            @"SELECT DISTINCT salesperson_name FROM erp_tax_ref_erp
              WHERE tax_id = @TaxId AND is_deleted = FALSE AND salesperson_name IS NOT NULL",
            new { TaxId = taxId });
        return names.ToHashSet(StringComparer.Ordinal);
    }

    public async Task<bool> UpdateRefErpSalespersonNameAsync(long refId, string? salespersonName)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            @"UPDATE erp_tax_ref_erp SET salesperson_name = @SalespersonName, updated_at = NOW()
              WHERE id = @RefId AND is_deleted = FALSE",
            new { RefId = refId, SalespersonName = salespersonName }) > 0;
    }
}
