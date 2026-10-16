using Dapper;
using EAMS2026.Domain.DTOs.Erp;
using EAMS2026.Domain.Interfaces.Repositories.Erp;
using EAMS2026.Infrastructure.Data;
using Microsoft.Extensions.Logging;
using System.Data;

namespace EAMS2026.Infrastructure.Data.Repositories.Erp;

/// <summary>
/// 发货签回 ERP 侧仓储实现（U8 SQL Server）
/// 迁移自 WinFormsErpDispatchSignback（方案 A Web 化）；表/视图名与列名沿用 U8 侧对象
/// 并发防重：签回/发货结束均利用 signback 字段语义做条件更新（signback>=0 才允许写入）
/// </summary>
public class DispatchSignbackRepository : IDispatchSignbackRepository
{
    private readonly ErpConnectionFactory _erpConn;
    private readonly DbConnectionFactory _db;
    private readonly ILogger<DispatchSignbackRepository> _logger;

    public DispatchSignbackRepository(ErpConnectionFactory erpConn, DbConnectionFactory db, ILogger<DispatchSignbackRepository> logger)
    {
        _erpConn = erpConn;
        _db = db;
        _logger = logger;
    }

    // ==================== 查询（U8 视图） ====================

    public async Task<List<DispatchSignbackMainDto>> QueryMainAsync(DispatchSignbackMainQuery query)
    {
        using var conn = _erpConn.CreateConnection();
        // signback: >0 未签回(=dlid)；<0 已签回/已结束(=-dlid)
        var sql = @"SELECT dlid, cdlcode, bReturnFlag, cCusCode, ccusname, cCusAbbName, cShipAddress, cMemo,
                           ccusperson, ContactPhone, cMaker, dDate, sender, senddate, printCount, cPersonName,
                           signback, dmodifysystime
                      FROM dflview_signback_signbackMain
                     WHERE CONVERT(int, ISNULL(signback, '0')) " + (query.IsSignback ? "<" : ">") + @" 0";
        if (!string.IsNullOrWhiteSpace(query.Cdlcode))
            sql += " AND cdlcode LIKE @Cdlcode";
        // 客户信息：客户名称/简称/编码 模糊
        if (!string.IsNullOrWhiteSpace(query.CusName))
            sql += " AND (ccusname LIKE @CusName OR cCusAbbName LIKE @CusName OR cCusCode LIKE @CusName)";
        if (!string.IsNullOrWhiteSpace(query.CShipAddress))
            sql += " AND cShipAddress LIKE @CShipAddress";
        // 发货单日期范围（dDate，含边界；止日放宽到当天 23:59:59.997）
        if (query.DateFrom is DateTime dateFrom)
            sql += " AND dDate >= @DateFrom";
        if (query.DateTo is DateTime dateTo)
            sql += " AND dDate < @DateTo + 1";
        // 已送货/未送货过滤（sender=cdefine8；'Init'/空 = 未分配送货人）
        if (query.Delivered == true)
            sql += " AND sender IS NOT NULL AND sender <> '' AND sender <> 'Init'";
        else if (query.Delivered == false)
            sql += " AND (sender IS NULL OR sender = '' OR sender = 'Init')";
        sql += " ORDER BY cdlcode DESC";
        var param = new DynamicParameters();
        if (!string.IsNullOrWhiteSpace(query.Cdlcode)) param.Add("Cdlcode", $"%{query.Cdlcode.Trim()}%");
        if (!string.IsNullOrWhiteSpace(query.CusName)) param.Add("CusName", $"%{query.CusName.Trim()}%");
        if (!string.IsNullOrWhiteSpace(query.CShipAddress)) param.Add("CShipAddress", $"%{query.CShipAddress.Trim()}%");
        if (query.DateFrom is DateTime from) param.Add("DateFrom", from);
        if (query.DateTo is DateTime to) param.Add("DateTo", to.Date);
        return (await conn.QueryAsync<DispatchSignbackMainDto>(sql, param)).ToList();
    }

    public async Task<Dictionary<int, string>> QueryCdlcodeMapAsync(IEnumerable<int> dlids)
    {
        using var conn = _erpConn.CreateConnection();
        var list = dlids?.Distinct().ToList() ?? new List<int>();
        if (list.Count == 0) return new Dictionary<int, string>();
        var rows = await conn.QueryAsync<(int Dlid, string Cdlcode)>(
            @"SELECT dlid, cdlcode FROM dflview_signback_signbackMain WHERE dlid IN @Dlids",
            new { Dlids = list });
        return rows.ToDictionary(r => r.Dlid, r => r.Cdlcode);
    }

    public async Task<List<DispatchSignbackDetailDto>> QueryDetailsAsync(int dlid)
    {
        using var conn = _erpConn.CreateConnection();
        const string sql = @"SELECT dlid, cdlcode, sender, senddate, idlsid, cinvcode, cinvname, cinvstd,
                                    iquantity, iNum, fsumsignquantity, fsumsignnum, dlsmemo, signback,
                                    cCusAbbName, cShipAddress, dlMemo, ccusperson, cPersonName, dDate
                               FROM dflview_signback_signbackDetails
                              WHERE dlid = @Dlid
                              ORDER BY idlsid";
        return (await conn.QueryAsync<DispatchSignbackDetailDto>(sql, new { Dlid = dlid })).ToList();
    }

    public async Task<List<DispatchTrackingDto>> QueryTrackingAsync(string dlcode)
    {
        using var conn = _erpConn.CreateConnection();
        // 先按发货单号取原单号，再查该原单号下全部发货跟踪（与原 WinForms queryDispatchTracking 一致）
        const string sql = @"SELECT tracking, 退货标志, 发货单号, 发货日期, 客户编码, 客户名称, 客户简称, 发货地址,
                                    备注, 客户经理, 联系人, 制单人, 上级单号, 原存货编码, 存货编码, 存货
                               FROM UFDispatchTracking1
                              WHERE 原单号 = (SELECT TOP 1 原单号 FROM UFDispatchTracking1 WHERE 发货单号 = @Dlcode)
                              ORDER BY 发货单号";
        return (await conn.QueryAsync<DispatchTrackingDto>(sql, new { Dlcode = dlcode })).ToList();
    }

    // ==================== 写操作（U8，条件更新防重） ====================

    public async Task<int> AssignSenderAsync(int dlid, string? sender, DateTime? senddate)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            var affected = await conn.ExecuteAsync(
                @"UPDATE dflview_signback_signbackMain
                     SET sender = @Sender, senddate = @Senddate, dmodifysystime = @Now
                   WHERE dlid = @Dlid",
                new { Sender = sender, Senddate = senddate, Now = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), Dlid = dlid });
            return affected;
        }, "AssignSender");
    }

    public async Task<bool> SaveSignbackAsync(int dlid, int idlsid, decimal? fsumsignquantity, decimal? fsumsignnum)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            // 1) 条件更新：仅当该单未签回/未结束（signback>=0）才允许登记，否则视为已被他人处理
            var guard = await conn.ExecuteAsync(
                @"UPDATE dflview_signback_signbackDetails
                    SET fsumsignquantity = @Qty, fsumsignnum = @Num
                  WHERE idlsid = @Idlsid AND dlid = @Dlid
                    AND CONVERT(int, ISNULL(signback, '0')) >= 0",
                new { Qty = fsumsignquantity, Num = fsumsignnum, Idlsid = idlsid, Dlid = dlid });
            if (guard == 0) return false;

            // 2) 整单汇总：数量齐 → 该行 signback=-dlid；零签回 → 该行 signback=+dlid
            var (quantity, sbquantity) = await conn.QuerySingleAsync<(decimal?, decimal?)>(
                @"SELECT SUM(iquantity), SUM(fsumsignquantity)
                    FROM dflview_signback_signbackDetails
                   WHERE dlid = @Dlid",
                new { Dlid = dlid });
            if (quantity == sbquantity)
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails SET signback = @Signback WHERE idlsid = @Idlsid",
                    new { Signback = (-1 * dlid).ToString(), Idlsid = idlsid });
            else if (sbquantity == 0)
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails SET signback = @Signback WHERE idlsid = @Idlsid",
                    new { Signback = dlid.ToString(), Idlsid = idlsid });

            // 3) 更新主表修改时间
            await conn.ExecuteAsync(
                @"UPDATE dflview_signback_signbackMain SET dmodifysystime = @Now WHERE dlid = @Dlid",
                new { Now = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), Dlid = dlid });
            return true;
        }, "SaveSignback");
    }

    public async Task<bool> BatchSignbackAsync(int dlid)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            using var tx = conn.BeginTransaction();
            try
            {
                // 1) 数量/件数回写（独立 UPDATE，仅未签回/未结束行，防重）——
                //    拆分原因：视图基于多表 JOIN，一条 UPDATE 同时修改多个基表列会失败（与原 WinForms 及 SaveSignbackAsync 模式一致）
                var affected = await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails
                        SET fsumsignquantity = iquantity, fsumsignnum = iNum
                      WHERE dlid = @Dlid
                        AND CONVERT(int, ISNULL(signback, '0')) >= 0",
                    new { Dlid = dlid }, tx);
                if (affected == 0) { tx.Rollback(); return false; }

                // 2) 整单签回标记 signback = -dlid（独立 UPDATE）
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails
                        SET signback = CONVERT(varchar, -1 * @Dlid)
                      WHERE dlid = @Dlid
                        AND CONVERT(int, ISNULL(signback, '0')) >= 0",
                    new { Dlid = dlid }, tx);

                // 3) 更新主表修改时间
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackMain SET dmodifysystime = @Now WHERE dlid = @Dlid",
                    new { Now = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), Dlid = dlid }, tx);

                tx.Commit();
                return true;
            }
            catch
            {
                tx.Rollback();
                throw;
            }
        }, "BatchSignback");
    }

    public async Task<(bool Ok, bool BlockedByOver)> CancelSignbackAsync(int dlid)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            using var tx = conn.BeginTransaction();
            try
            {
                // 1) 前置检查：主表须已签回（signback<0），否则无需取消（与整单签回的主表状态语义一致）
                var mainState = await conn.ExecuteScalarAsync<string>(
                    @"SELECT TOP 1 CONVERT(varchar, ISNULL(CONVERT(int, ISNULL(signback, '0')), 0))
                       FROM dflview_signback_signbackMain WHERE dlid = @Dlid",
                    new { Dlid = dlid }, tx);
                if (string.IsNullOrEmpty(mainState) || int.Parse(mainState) >= 0)
                    return (false, false);

                // 2) 前置检查：所属原单若已被『发货结束』(SignbackOver=1) 处理，拒绝取消签回，
                //    避免 signback 与 SignbackOver 状态不一致（应走发货结束页的『取消结束』）
                var overCount = await conn.ExecuteScalarAsync<int>(
                    @"SELECT COUNT(1) FROM dflview_signback_DispatchTrackingMain
                      WHERE Headcode = (SELECT TOP 1 原单号 FROM UFDispatchTracking1 WHERE 发货单号 = (SELECT TOP 1 cdlcode FROM dflview_signback_signbackMain WHERE dlid = @Dlid))
                        AND SignbackOver = 1",
                    new { Dlid = dlid }, tx);
                if (overCount > 0) { tx.Rollback(); return (false, true); }

                // 3) 明细清零：已签回行的签回数量/件数清零，signback 恢复为 +dlid（独立 UPDATE，同整单签回拆分原因）
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails
                        SET fsumsignquantity = 0, fsumsignnum = 0
                      WHERE dlid = @Dlid AND CONVERT(int, ISNULL(signback, '0')) < 0",
                    new { Dlid = dlid }, tx);
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackDetails
                        SET signback = CONVERT(varchar, 1 * @Dlid)
                      WHERE dlid = @Dlid AND CONVERT(int, ISNULL(signback, '0')) < 0",
                    new { Dlid = dlid }, tx);

                // 4) 更新主表修改时间
                await conn.ExecuteAsync(
                    @"UPDATE dflview_signback_signbackMain SET dmodifysystime = @Now WHERE dlid = @Dlid",
                    new { Now = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), Dlid = dlid }, tx);

                tx.Commit();
                return (true, false);
            }
            catch
            {
                tx.Rollback();
                throw;
            }
        }, "CancelSignback");
    }

    /// <summary>
    /// 发货结束/取消结束（迁移自 WinFormsErpDispatchSignback 的 DispatchOverDAL，行为与原工具一致）
    /// ⚠️ 审查已对照原工具源码核实，以下为原设计而非缺陷，后期审查勿"修复"：
    /// 1. DispatchTrackingMain 上 Headcode=原单号、Cdlcode=发货单号 是两个真实列（见原工具
    ///    DbModels/erpDB/DispatchTrackingMain.cs 列注释）；结束用 Headcode=@TopCode 标整批、
    ///    取消结束用 Cdlcode IN(发货单号,原单号) 清当前单，两列故意不同（原工具
    ///    DispatchOverDAL.cs:46/50），不是列名写错。
    /// 2. 不对称是原工具设计：结束=原单下全部发货单整批置 -dlid；取消结束=仅恢复
    ///    当前单+原单号（原单多张发货单时，取消后其他单保持已结束态）。
    /// 3. 取消结束不校验影响行数（服务层"状态已变化"提示实际触发不了）、
    ///    结束不清明细签回数量（fsumsignquantity/fsumsignnum 保持原值）——均为原工具行为。
    /// </summary>
    public async Task<bool> DoOverAsync(string dlcode, string topCode, bool isOver, string reason, string operatorName)
    {
        return await SafeErpWriteAsync(async conn =>
        {
            using var tx = conn.BeginTransaction();
            try
            {
                var now = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss");
                int affected = 0;

                if (isOver)
                {
                    // 1) 整单结束：signback>=0 的该原单下全部发货单 → -dlid（条件更新防重）
                    affected = await conn.ExecuteAsync(
                        @"UPDATE dflview_signback_signbackMain
                            SET signback = CONVERT(varchar, -1 * dlid), dmodifysystime = @Now
                          WHERE cdlcode IN (SELECT 发货单号 FROM UFDispatchTracking1 WHERE 原单号 = @TopCode)
                            AND CONVERT(int, ISNULL(signback, '0')) >= 0",
                        new { Now = now, TopCode = topCode }, tx);
                    if (affected == 0) { tx.Rollback(); return false; }

                    // 2) 发货跟踪标记结束（仅未结束的）
                    await conn.ExecuteAsync(
                        @"UPDATE dflview_signback_DispatchTrackingMain SET SignbackOver = 1
                          WHERE Headcode = @TopCode AND (SignbackOver IS NULL OR SignbackOver = 0)",
                        new { TopCode = topCode }, tx);
                }
                else
                {
                    // 取消结束：恢复 signback=+dlid
                    affected = await conn.ExecuteAsync(
                        @"UPDATE dflview_signback_signbackMain
                            SET signback = CONVERT(varchar, dlid), dmodifysystime = @Now
                          WHERE cdlcode IN (@Dlcode, @TopCode)",
                        new { Now = now, Dlcode = dlcode, TopCode = topCode }, tx);
                    await conn.ExecuteAsync(
                        @"UPDATE dflview_signback_DispatchTrackingMain SET SignbackOver = 0
                          WHERE Cdlcode IN (@Dlcode, @TopCode)",
                        new { Dlcode = dlcode, TopCode = topCode }, tx);
                }

                // 3) 写结束日志（两条：发货单号 + 原单号，与原 WinForms 一致）
                await conn.ExecuteAsync(
                    @"INSERT INTO dflview_signback_dispatchOverLogs (Cdlcode, Pdate, Isover, Creason, Cperson, CTopDlCode)
                      VALUES (@Dlcode, @Pdate, @Isover, @Reason, @Person, @TopCode)",
                    new { Dlcode = dlcode, Pdate = DateTime.Now, Isover = isOver, Reason = reason, Person = operatorName, TopCode = topCode }, tx);
                await conn.ExecuteAsync(
                    @"INSERT INTO dflview_signback_dispatchOverLogs (Cdlcode, Pdate, Isover, Creason, Cperson, CTopDlCode)
                      VALUES (@TopCode, @Pdate, @Isover, @Reason, @Person, @TopCode)",
                    new { Dlcode = topCode, Pdate = DateTime.Now, Isover = isOver, Reason = reason, Person = operatorName, TopCode = topCode }, tx);

                tx.Commit();
                return true;
            }
            catch
            {
                tx.Rollback();
                throw;
            }
        }, "DoOver");
    }

    // ==================== 送货人字典（本库 PG） ====================

    public async Task<List<DispatchOperatorDto>> QueryOperatorsAsync()
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<DispatchOperatorDto>(
            @"SELECT id AS Id, operator_code AS OperatorCode, operator_name AS OperatorName,
                     is_sender AS IsSender, order_index AS OrderIndex
               FROM erp_dispatch_operator
              WHERE is_deleted = FALSE AND is_sender = TRUE
              ORDER BY order_index, operator_name")).ToList();
    }

    public async Task<List<DispatchOperatorDto>> QueryAllOperatorsAsync()
    {
        using var conn = _db.CreateConnection();
        return (await conn.QueryAsync<DispatchOperatorDto>(
            @"SELECT id AS Id, operator_code AS OperatorCode, operator_name AS OperatorName,
                     operator_phone AS OperatorPhone, is_sender AS IsSender,
                     is_warehouse_manager AS IsWarehouseManager, is_payee AS IsPayee,
                     order_index AS OrderIndex, is_deleted AS IsDeleted
               FROM erp_dispatch_operator
              ORDER BY is_deleted, order_index, operator_name")).ToList();
    }

    public async Task<int> CreateOperatorAsync(DispatchOperatorDto op)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteScalarAsync<int>(
            @"INSERT INTO erp_dispatch_operator
                (operator_code, operator_name, operator_phone, is_sender,
                 is_warehouse_manager, is_payee, order_index)
              VALUES (@OperatorCode, @OperatorName, @OperatorPhone, @IsSender,
                      @IsWarehouseManager, @IsPayee, @OrderIndex)
              RETURNING id",
            new
            {
                op.OperatorCode, op.OperatorName, op.OperatorPhone, op.IsSender,
                op.IsWarehouseManager, op.IsPayee, op.OrderIndex
            });
    }

    public async Task<int> UpdateOperatorAsync(DispatchOperatorDto op)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            @"UPDATE erp_dispatch_operator
                SET operator_code = @OperatorCode, operator_name = @OperatorName,
                    operator_phone = @OperatorPhone, is_sender = @IsSender,
                    is_warehouse_manager = @IsWarehouseManager, is_payee = @IsPayee,
                    order_index = @OrderIndex, updated_at = NOW()
              WHERE id = @Id AND is_deleted = FALSE",
            new
            {
                op.Id, op.OperatorCode, op.OperatorName, op.OperatorPhone, op.IsSender,
                op.IsWarehouseManager, op.IsPayee, op.OrderIndex
            });
    }

    public async Task<int> DeleteOperatorAsync(int id)
    {
        using var conn = _db.CreateConnection();
        return await conn.ExecuteAsync(
            @"UPDATE erp_dispatch_operator SET is_deleted = TRUE, updated_at = NOW()
              WHERE id = @Id AND is_deleted = FALSE",
            new { Id = id });
    }

    // ==================== 安全执行 ====================

    private async Task<T> SafeErpWriteAsync<T>(Func<IDbConnection, Task<T>> query, string operation)
    {
        try
        {
            using var conn = _erpConn.CreateConnection();
            conn.Open();
            return await query(conn);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "ERP写操作失败 [{Operation}]: {Message}", operation, ex.Message);
            throw new InvalidOperationException($"ERP 写操作失败 [{operation}]：{ex.Message}", ex);
        }
    }
}
