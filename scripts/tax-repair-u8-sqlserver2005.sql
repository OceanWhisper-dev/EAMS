-- ============================================================
-- tax-repair-u8-sqlserver2005.sql
-- U8「基础数据检查修复」定时存储过程（SQL Server 2005 兼容；方案A：配置表 + 动态 SQL）
--
-- 环境模型（三库分工，辅助库与年度生产库同服务器）：
--   ufdata_008        辅助库：本功能全部对象集中于此（跨年度存活，年结无需重建）：
--                     - 基准表   tax_CustomerInfo / tax_GoodsTaxCode（原表即基准，
--                                 EAMS 保存/导入 客户开票信息、商品税收编码 时同步 upsert）
--                     - 配置表   tax_RepairConfig（单行：当前年度生产库名；年结只 UPDATE 这一行）
--                     - 日志表   tax_RepairRun / tax_RepairLog
--                     - SP       dflproc_taxRepairCustomerU8 / dflproc_taxRepairGoodsU8
--                                / dflproc_taxRepairBaseData（入口，计划任务调用）
--   ufdata_008_2026   U8 年度生产库：仅被跨库引用（Customer / inventory = 修复目标）；
--                     本脚本不在生产库创建任何对象（生产库保持零自研对象，贴近 U8 原状）
--   eams2026 (PG)     EAMS 本地基础数据（tax_customer_info / tax_goods_tax_code，维护界面读写）
--
-- 数据流：
--   EAMS 页面保存/导入 ──► PG（本地权威）──► ufdata_008 基准表（同步 upsert；清空基础数据时同步清空）
--                                            │ 计划任务（SQL Server Agent，每日）
--                                            ▼
--   ufdata_008.dbo.dflproc_taxRepairBaseData ──► 读 tax_RepairConfig 取生产库名
--                                            ──► 动态 SQL 跨库覆盖 Customer / inventory.cinvdefine5
--                                            └──► 辅助库 tax_RepairRun / tax_RepairLog
--
-- 为什么 SP 放辅助库而不是生产库：
--   生产库 dfl* 对象均为自研（非 U8 原版），每年年结转后需手动重建；
--   修复 SP 放辅助库后：生产库零自研对象、Agent 作业建一次永不动、
--   年结只 UPDATE tax_RepairConfig 一行。生产库名经动态 SQL 拼三段名引用，
--   同服务器跨库合法（SQL Server 2005 限制的是跨服务器 TVF，不限制同服务器跨库读写）。
--
-- 修复语义（与 EAMS「检查修复 U8」按钮完全一致，以仓储层实际执行行为为准）：
--   客户：基准 customerName 非空才参与；cCusName 匹配 0 行 → 仅记日志不修改；
--         匹配 ≥1 行（含同名多行）→ 覆盖写六个开票字段（以 EAMS 为准，U8 已有值也覆盖）
--   商品：基准 cInvCCode 与 goodsTaxCode 均非空才参与；inventory 无此分类 → 仅记日志不修改；
--         有 → 覆盖写 cinvdefine5（命中该分类下全部存货行，U8 已有值也覆盖）
--
-- 执行前提：
--   - 【执行上下文 = 辅助库】（sqlcmd -d ufdata_008；本脚本把日志表/SP 建到当前库）
--   - ⚠️ 账套号非 008 时，全文搜索替换 ufdata_008 为实际辅助库名；
--     配置表种子值 ufdata_008_2026 同理替换为实际生产库名
--   - 计划任务 SQL 登录权限（动态 SQL 以调用者身份执行，非 SP 拥有者）：
--       ufdata_008：      EXECUTE dbo.dflproc_taxRepairBaseData；
--                         SELECT tax_CustomerInfo / tax_GoodsTaxCode / tax_RepairConfig；
--                         INSERT tax_RepairRun / tax_RepairLog
--       ufdata_008_2026： UPDATE dbo.Customer / dbo.inventory
--   - EAMS 应用账号权限（不变）：ufdata_008.dbo 两张基准表 SELECT + INSERT + UPDATE
--   - sqlcmd 执行本文件加 -f 65001（UTF-8）
--   - 【年度切换】U8 新年建 ufdata_008_2027 后：仅 UPDATE tax_RepairConfig（见第九节），
--     计划任务与其余对象均无需变动
--
-- SQL Server 2005 兼容：
--   - 无 MERGE / 无 DECLARE 带初始化器 / 无 OFFSET-FETCH / 无 STRING_AGG
--   - 跨库引用用 QUOTENAME(@u8Db) + 三段名在运行时拼 SQL（动态 SQL），
--     因生产库名来自配置表，无法写成静态三段名
--   - 修复主体为集合操作（UPDATE...FROM / INSERT...SELECT），无逐行游标，定时跑对生产库压力小
--
-- 日志查询（排查某条为什么没修上）：
--   SELECT r.run_id, r.run_time, r.repair_type, r.scanned, r.repaired, r.unrepaired, l.repair_key,
--          l.expected_value, l.status, l.remark
--   FROM ufdata_008.dbo.tax_RepairLog l
--   JOIN ufdata_008.dbo.tax_RepairRun r ON r.run_id = l.run_id
--   WHERE r.run_time >= '2026-09-01'
--   ORDER BY r.run_id, l.id
-- ============================================================

SET NOCOUNT ON
GO

-- 执行上下文自检：辅助库形如 ufdata_008（前缀后一个下划线段）；
-- 年度生产库形如 ufdata_008_2026（前缀后两个下划线段）——在生产库内执行会把
-- 日志表/SP 建错库（生产库应保持零自研对象），此处仅告警不阻断
IF DB_NAME() LIKE N'ufdata\_%\_%' ESCAPE '\'
    PRINT N'[警告] 当前数据库 ' + DB_NAME() + N' 形如年度生产库（ufdata_xxx_yyyy）。本脚本应在辅助库（如 ufdata_008）内执行；继续执行将把日志表与 SP 建到当前库。'
GO

-- ============================================================
-- 一、配置表 tax_RepairConfig（方案A：生产库名集中配置；幂等 + 种子）
--     年结新建生产库后，仅需 UPDATE 这一行（见第九节）
-- ============================================================
IF OBJECT_ID(N'dbo.tax_RepairConfig', N'U') IS NULL
    CREATE TABLE dbo.tax_RepairConfig (
        u8_db_name    VARCHAR(128) NOT NULL,           -- 当前年度 U8 生产库名（如 ufdata_008_2026）
        remark        VARCHAR(500)  NULL
    )
GO

IF NOT EXISTS (SELECT 1 FROM dbo.tax_RepairConfig)
    INSERT INTO dbo.tax_RepairConfig (u8_db_name, remark)
    VALUES (N'ufdata_008_2026', N'脚本种子（2026）。年结后执行: UPDATE dbo.tax_RepairConfig SET u8_db_name = N''ufdata_008_2027''')
GO

-- ============================================================
-- 二、执行日志表（建在当前库=辅助库；幂等）
-- ============================================================
IF OBJECT_ID(N'dbo.tax_RepairRun', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tax_RepairRun (
        run_id        INT IDENTITY(1,1) PRIMARY KEY,
        run_time      DATETIME      NOT NULL DEFAULT GETDATE(),
        repair_type   VARCHAR(20)   NOT NULL,           -- customer / goods / error
        scanned       INT           NOT NULL DEFAULT 0, -- 本次扫描的有效基准行数
        repaired      INT           NOT NULL DEFAULT 0, -- 覆盖写命中的 U8 档案行数
        unrepaired    INT           NOT NULL DEFAULT 0, -- 未修复基准行数（生产库无对应行）
        error_msg     VARCHAR(1000) NULL                -- 入口 SP 捕获子 SP 异常时记录
    );
END
GO

IF OBJECT_ID(N'dbo.tax_RepairLog', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.tax_RepairLog (
        id               INT IDENTITY(1,1) PRIMARY KEY,
        run_id           INT           NOT NULL,        -- tax_RepairRun.run_id
        repair_key       VARCHAR(510)  NOT NULL,        -- 客户=客户名称；商品=存货分类编码
        expected_value   VARCHAR(510)  NULL,            -- EAMS 期望值（客户=税号；商品=税收分类编码）
        u8_current_value VARCHAR(510)  NULL,            -- 生产库当前值（预留；not_found 时为 NULL）
        status           VARCHAR(20)   NOT NULL,        -- not_found: 生产库中无对应行（未覆盖）
        affected_rows    INT           NOT NULL DEFAULT 0,
        remark           VARCHAR(510)  NULL
    );
END
GO

-- ============================================================
-- 三、部署自检（全部本库只读检查，不建表、不改结构）
--     3.1 基准表存在性与行数（本库=辅助库，直接引用）
--     3.2 基准表 autoid 列形态：EAMS 基准同步 INSERT 不带 autoid，
--         IDENTITY / 允许 NULL / 有默认值 任一即安全
--     3.3 配置的生产库名在本服务器存在（DB_ID）
-- ============================================================
DECLARE @chkTable VARCHAR(60)
DECLARE @tblId INT
DECLARE @rowCount INT
DECLARE @hasAutoid INT
DECLARE @autoidIdentity INT
DECLARE @autoidNullable INT
DECLARE @autoidHasDefault INT
DECLARE @chkSql NVARCHAR(300)

DECLARE chk CURSOR LOCAL FAST_FORWARD FOR
    SELECT N'tax_CustomerInfo'
    UNION ALL SELECT N'tax_GoodsTaxCode'
OPEN chk
FETCH NEXT FROM chk INTO @chkTable
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @tblId = OBJECT_ID(@chkTable, N'U')
    IF @tblId IS NULL
    BEGIN
        PRINT N'[错误] 基准表 dbo.' + @chkTable + N' 不存在。请确认在辅助库（如 ufdata_008）内执行本脚本，且基准表已存在（原表即基准，不新建）。'
    END
    ELSE
    BEGIN
        SET @rowCount = 0
        -- 2005 限制：EXEC(字符串) 仅允许字面量/变量拼接，不允许内嵌 QUOTENAME 等函数，也不支持 OUTPUT；
        -- 必须先拼进变量（SET 表达式允许函数调用），再用 sp_executesql 传 OUTPUT
        SET @chkSql = N'SELECT @n = COUNT(1) FROM dbo.' + QUOTENAME(@chkTable)
        EXEC sp_executesql @chkSql, N'@n INT OUTPUT', @n = @rowCount OUTPUT
        PRINT N'[OK] 基准表 dbo.' + @chkTable + N' 存在，当前 ' + CAST(@rowCount AS VARCHAR(20)) + N' 行'

        SELECT @hasAutoid = COUNT(1)
        FROM sys.columns
        WHERE object_id = @tblId AND name = 'autoid'

        IF @hasAutoid > 0
        BEGIN
            SELECT @autoidIdentity = COUNT(1)
            FROM sys.identity_columns
            WHERE object_id = @tblId AND name = 'autoid'

            SELECT @autoidNullable = COUNT(1)
            FROM sys.columns
            WHERE object_id = @tblId AND name = 'autoid' AND is_nullable = 1

            SELECT @autoidHasDefault = COUNT(1)
            FROM sys.default_constraints dc
            JOIN sys.columns c
              ON c.object_id = dc.parent_object_id AND c.column_id = dc.parent_column_id
            WHERE dc.parent_object_id = @tblId AND c.name = 'autoid'

            IF @autoidIdentity > 0
                PRINT N'[OK] ' + @chkTable + N'.autoid 为 IDENTITY：EAMS 基准同步 INSERT（不带 autoid）安全'
            ELSE IF @autoidNullable = 1
                PRINT N'[OK] ' + @chkTable + N'.autoid 允许 NULL：EAMS 基准同步 INSERT（不带 autoid）安全'
            ELSE IF @autoidHasDefault > 0
                PRINT N'[OK] ' + @chkTable + N'.autoid 有默认值：EAMS 基准同步 INSERT 安全'
            ELSE
                PRINT N'[警告] ' + @chkTable + N'.autoid 为 NOT NULL 且非 IDENTITY、无默认值：EAMS 基准同步 INSERT 会失败。修复示例：ALTER TABLE dbo.' + @chkTable + N' ALTER COLUMN autoid INT NULL'
        END
        ELSE
        BEGIN
            PRINT N'[提示] ' + @chkTable + N' 无 autoid 列（全新基准表属正常；原表缺列请核对列名：'
            PRINT N'         customerName/customerCategoryName/taxpayerID/shortCode/address/phone/bankName/bankAccountNumber/email/isDefaultAddress 或 cInvCCode/cInvCName/goodsTaxCode）'
        END
    END

    FETCH NEXT FROM chk INTO @chkTable
END
CLOSE chk
DEALLOCATE chk

DECLARE @cfgU8Db VARCHAR(128)
SELECT TOP 1 @cfgU8Db = LTRIM(RTRIM(u8_db_name)) FROM dbo.tax_RepairConfig

IF @cfgU8Db IS NULL OR @cfgU8Db = ''
    PRINT N'[警告] tax_RepairConfig.u8_db_name 为空，计划任务执行前必须先配置生产库名：UPDATE dbo.tax_RepairConfig SET u8_db_name = N''ufdata_008_2026'''
ELSE IF DB_ID(@cfgU8Db) IS NULL
    PRINT N'[错误] 配置的生产库 ' + @cfgU8Db + N' 在本服务器不存在，请核对 tax_RepairConfig.u8_db_name（年结后应指向新年度库）'
ELSE
    PRINT N'[OK] 配置的生产库 ' + @cfgU8Db + N' 存在'
GO

-- ============================================================
-- 四、客户开票信息修复 SP（建在当前库=辅助库）
--     基准：dbo.tax_CustomerInfo（本库，EAMS 同步维护）
--     目标：<生产库>.dbo.Customer（库名取自 tax_RepairConfig，动态 SQL 跨库引用）
--     语义：customerName 非空才参与；cCusName 匹配 0 行 → 记日志不修改；
--           匹配 ≥1 行（同名多行）→ 覆盖写六个开票字段（以 EAMS 为准，已有值也覆盖）
--     字段映射与 EAMS BackfillCustomerInfo 一致：
--     taxpayerID→cCusRegCode, address→cCusAddress, phone→cCusBP,
--     bankName→cCusBank, bankAccountNumber→cCusAccount, email→cCusEmail
--     注：动态 SQL 以调用者身份执行（非 SP 拥有者），
--         计划任务登录须持有生产库 Customer 的 UPDATE 权限（见文件头权限清单）
-- ============================================================
IF OBJECT_ID(N'dbo.dflproc_taxRepairCustomerU8', N'P') IS NOT NULL
    DROP PROCEDURE dbo.dflproc_taxRepairCustomerU8
GO

CREATE PROCEDURE dbo.dflproc_taxRepairCustomerU8
AS
BEGIN
    SET NOCOUNT ON
    SET XACT_ABORT ON

    DECLARE @u8Db VARCHAR(128)
    DECLARE @sql NVARCHAR(MAX)
    DECLARE @runId INT
    DECLARE @scanned INT
    DECLARE @repaired INT
    DECLARE @unrepaired INT
    SET @runId = 0
    SET @scanned = 0
    SET @repaired = 0
    SET @unrepaired = 0

    SELECT TOP 1 @u8Db = LTRIM(RTRIM(u8_db_name)) FROM dbo.tax_RepairConfig
    IF @u8Db IS NULL OR @u8Db = ''
    BEGIN
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'customer', N'tax_RepairConfig.u8_db_name 未配置，无法定位生产库')
        RAISERROR(N'tax_RepairConfig.u8_db_name 未配置，无法定位生产库', 16, 1)
    END
    ELSE IF DB_ID(@u8Db) IS NULL
    BEGIN
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'customer', N'配置的生产库 ' + @u8Db + N' 不存在（DB_ID 为 NULL）')
        RAISERROR(N'配置的生产库 %s 不存在（DB_ID 为 NULL），请核对 tax_RepairConfig.u8_db_name', 16, 1, @u8Db)
    END

    -- 有效基准行数（客户名称非空）——本库静态读取
    SELECT @scanned = COUNT(1)
    FROM dbo.tax_CustomerInfo
    WHERE customerName IS NOT NULL AND LTRIM(RTRIM(customerName)) <> ''

    BEGIN TRAN

        INSERT INTO dbo.tax_RepairRun (run_time, repair_type)
        VALUES (GETDATE(), N'customer')
        SET @runId = SCOPE_IDENTITY()

        -- 1) 未修复明细：基准客户在生产库 Customer 中不存在（逐行记录，与 EAMS 页面统计口径一致）
        SET @sql = N'
        INSERT INTO dbo.tax_RepairLog (run_id, repair_key, expected_value, status, affected_rows, remark)
        SELECT @runId, b.customerName, b.taxpayerID, N''not_found'', 0, N''U8 中未找到该客户，未覆盖''
        FROM dbo.tax_CustomerInfo b
        WHERE b.customerName IS NOT NULL
          AND LTRIM(RTRIM(b.customerName)) <> N''''
          AND NOT EXISTS (SELECT 1 FROM ' + QUOTENAME(@u8Db) + N'.dbo.Customer c WHERE c.cCusName = b.customerName)'

        -- 2) 覆盖写（以 EAMS 为准，有值也覆盖；cCusName 命中全部同名客户行）
        SET @sql = @sql + N'
        UPDATE c
        SET c.cCusRegCode  = b.taxpayerID,
            c.cCusAddress  = b.address,
            c.cCusBP       = b.phone,
            c.cCusBank     = b.bankName,
            c.cCusAccount  = b.bankAccountNumber,
            c.cCusEmail    = b.email
        FROM ' + QUOTENAME(@u8Db) + N'.dbo.Customer c
        INNER JOIN dbo.tax_CustomerInfo b ON b.customerName = c.cCusName
        WHERE b.customerName IS NOT NULL
          AND LTRIM(RTRIM(b.customerName)) <> N'''''

        EXEC sp_executesql @sql, N'@runId INT', @runId

        -- 已修复 = 动态批最后一条 UPDATE 的影响行数（同名客户多行均计入，与页面按钮口径一致）
        SET @repaired = @@ROWCOUNT
        SET @unrepaired = (SELECT COUNT(1) FROM dbo.tax_RepairLog WHERE run_id = @runId AND status = N'not_found')

        -- 3) 汇总（与明细同事务，失败整体回滚，不留半截日志）
        UPDATE dbo.tax_RepairRun
        SET scanned = @scanned, repaired = @repaired, unrepaired = @unrepaired
        WHERE run_id = @runId

    COMMIT TRAN

    -- 结果集（供 sqlcmd / Agent 日志查看）
    SELECT @runId AS run_id, @scanned AS scanned, @repaired AS repaired, @unrepaired AS unrepaired
END
GO

-- ============================================================
-- 五、商品税收编码修复 SP（建在当前库=辅助库）
--     基准：dbo.tax_GoodsTaxCode（本库，EAMS 同步维护）
--     目标：<生产库>.dbo.inventory（库名取自 tax_RepairConfig，动态 SQL 跨库引用）
--     语义：cInvCCode 与 goodsTaxCode 均非空才参与（空值不参与，避免把 U8 值写空）；
--           生产库 inventory 无此分类 → 记日志不修改；
--           有 → 覆盖写 cinvdefine5（命中该分类下全部存货行，已有值也覆盖）
-- ============================================================
IF OBJECT_ID(N'dbo.dflproc_taxRepairGoodsU8', N'P') IS NOT NULL
    DROP PROCEDURE dbo.dflproc_taxRepairGoodsU8
GO

CREATE PROCEDURE dbo.dflproc_taxRepairGoodsU8
AS
BEGIN
    SET NOCOUNT ON
    SET XACT_ABORT ON

    DECLARE @u8Db VARCHAR(128)
    DECLARE @sql NVARCHAR(MAX)
    DECLARE @runId INT
    DECLARE @scanned INT
    DECLARE @repaired INT
    DECLARE @unrepaired INT
    SET @runId = 0
    SET @scanned = 0
    SET @repaired = 0
    SET @unrepaired = 0

    SELECT TOP 1 @u8Db = LTRIM(RTRIM(u8_db_name)) FROM dbo.tax_RepairConfig
    IF @u8Db IS NULL OR @u8Db = ''
    BEGIN
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'goods', N'tax_RepairConfig.u8_db_name 未配置，无法定位生产库')
        RAISERROR(N'tax_RepairConfig.u8_db_name 未配置，无法定位生产库', 16, 1)
    END
    ELSE IF DB_ID(@u8Db) IS NULL
    BEGIN
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'goods', N'配置的生产库 ' + @u8Db + N' 不存在（DB_ID 为 NULL）')
        RAISERROR(N'配置的生产库 %s 不存在（DB_ID 为 NULL），请核对 tax_RepairConfig.u8_db_name', 16, 1, @u8Db)
    END

    -- 有效基准行数（分类编码与税收分类编码均非空）——本库静态读取
    SELECT @scanned = COUNT(1)
    FROM dbo.tax_GoodsTaxCode
    WHERE cInvCCode IS NOT NULL AND LTRIM(RTRIM(cInvCCode)) <> ''
      AND goodsTaxCode IS NOT NULL AND LTRIM(RTRIM(goodsTaxCode)) <> ''

    BEGIN TRAN

        INSERT INTO dbo.tax_RepairRun (run_time, repair_type)
        VALUES (GETDATE(), N'goods')
        SET @runId = SCOPE_IDENTITY()

        -- 1) 未修复明细：生产库 inventory 中无此存货分类
        SET @sql = N'
        INSERT INTO dbo.tax_RepairLog (run_id, repair_key, expected_value, status, affected_rows, remark)
        SELECT @runId, b.cInvCCode, b.goodsTaxCode, N''not_found'', 0, N''U8 中未找到该存货分类，未回填''
        FROM dbo.tax_GoodsTaxCode b
        WHERE b.cInvCCode IS NOT NULL AND LTRIM(RTRIM(b.cInvCCode)) <> N''''
          AND b.goodsTaxCode IS NOT NULL AND LTRIM(RTRIM(b.goodsTaxCode)) <> N''''
          AND NOT EXISTS (SELECT 1 FROM ' + QUOTENAME(@u8Db) + N'.dbo.inventory i WHERE i.cinvccode = b.cInvCCode)'

        -- 2) 覆盖写（以 EAMS 为准，有值也覆盖；cinvccode 命中该分类下全部存货行）
        SET @sql = @sql + N'
        UPDATE i
        SET i.cinvdefine5 = b.goodsTaxCode
        FROM ' + QUOTENAME(@u8Db) + N'.dbo.inventory i
        INNER JOIN dbo.tax_GoodsTaxCode b ON b.cInvCCode = i.cinvccode
        WHERE b.cInvCCode IS NOT NULL AND LTRIM(RTRIM(b.cInvCCode)) <> N''''
          AND b.goodsTaxCode IS NOT NULL AND LTRIM(RTRIM(b.goodsTaxCode)) <> N'''''

        EXEC sp_executesql @sql, N'@runId INT', @runId

        -- 已修复 = 动态批最后一条 UPDATE 的影响行数（同分类多存货行均计入，与页面按钮口径一致）
        SET @repaired = @@ROWCOUNT
        SET @unrepaired = (SELECT COUNT(1) FROM dbo.tax_RepairLog WHERE run_id = @runId AND status = N'not_found')

        -- 3) 汇总（同事务）
        UPDATE dbo.tax_RepairRun
        SET scanned = @scanned, repaired = @repaired, unrepaired = @unrepaired
        WHERE run_id = @runId

    COMMIT TRAN

    SELECT @runId AS run_id, @scanned AS scanned, @repaired AS repaired, @unrepaired AS unrepaired
END
GO

-- ============================================================
-- 六、入口 SP（计划任务调用此 SP，在辅助库执行）
--     顺序执行 客户 → 商品；子 SP 各自独立事务（SET XACT_ABORT ON），
--     单项失败回滚自身并将错误记入 tax_RepairRun(repair_type='error')，
--     继续执行下一项，避免单项错误导致整个定时任务中断。
-- ============================================================
IF OBJECT_ID(N'dbo.dflproc_taxRepairBaseData', N'P') IS NOT NULL
    DROP PROCEDURE dbo.dflproc_taxRepairBaseData
GO

CREATE PROCEDURE dbo.dflproc_taxRepairBaseData
AS
BEGIN
    SET NOCOUNT ON

    BEGIN TRY
        EXEC dbo.dflproc_taxRepairCustomerU8
    END TRY
    BEGIN CATCH
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'customer', ERROR_MESSAGE())
    END CATCH

    BEGIN TRY
        EXEC dbo.dflproc_taxRepairGoodsU8
    END TRY
    BEGIN CATCH
        INSERT INTO dbo.tax_RepairRun (run_time, repair_type, error_msg)
        VALUES (GETDATE(), N'goods', ERROR_MESSAGE())
    END CATCH
END
GO

-- ============================================================
-- 七、一次性清理：移除上一版脚本误建在生产库的自研对象
--     上一版曾把 tax_RepairRun / tax_RepairLog / dflproc_taxRepair* 建到
--     年度生产库（违反"生产库保持原状"原则）。本段幂等：生产库无这些对象则跳过。
--     ⚠️ 仅当上一版脚本确已在生产库执行过时需要；确认无需保留历史日志时保留本段，
--        否则注释掉本段（旧日志表/SP 留置在生产库不影响本功能）。
-- ============================================================
IF OBJECT_ID(N'ufdata_008_2026.dbo.tax_RepairLog', N'U') IS NOT NULL
    DROP TABLE ufdata_008_2026.dbo.tax_RepairLog
GO
IF OBJECT_ID(N'ufdata_008_2026.dbo.tax_RepairRun', N'U') IS NOT NULL
    DROP TABLE ufdata_008_2026.dbo.tax_RepairRun
GO
-- 2005 限制：DROP PROCEDURE/VIEW/FUNCTION 不允许带库名前缀（仅 DROP TABLE 允许三段名），
-- 跨库删 SP 需借目标库的 sys.sp_executesql，把 DROP 放到目标库上下文执行
IF OBJECT_ID(N'ufdata_008_2026.dbo.dflproc_taxRepairBaseData', N'P') IS NOT NULL
    EXEC ufdata_008_2026.sys.sp_executesql N'DROP PROCEDURE dbo.dflproc_taxRepairBaseData'
GO
IF OBJECT_ID(N'ufdata_008_2026.dbo.dflproc_taxRepairCustomerU8', N'P') IS NOT NULL
    EXEC ufdata_008_2026.sys.sp_executesql N'DROP PROCEDURE dbo.dflproc_taxRepairCustomerU8'
GO
IF OBJECT_ID(N'ufdata_008_2026.dbo.dflproc_taxRepairGoodsU8', N'P') IS NOT NULL
    EXEC ufdata_008_2026.sys.sp_executesql N'DROP PROCEDURE dbo.dflproc_taxRepairGoodsU8'
GO

-- ============================================================
-- 八、（可选）SQL Server Agent 计划任务（在辅助库 ufdata_008 内执行本段）
--   注意：SQL Server 2005 的 Agent 是「按库注册」（2008 起才为服务器级）：
--     必须在目标辅助库内直接执行。作业随辅助库存活，年结无需重建。
--   若 U8 服务器未启用 Agent，可改用 Windows 计划任务 + sqlcmd：
--     sqlcmd -S u8srv -d ufdata_008 -f 65001 -Q "EXEC dbo.dflproc_taxRepairBaseData"
--   启用前请把库名与实际年度库核对，@active_start_time 改为期望执行时刻（建议业务低峰期）。
-- ============================================================
/*
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'税票基础数据检查修复U8')
    EXEC msdb.dbo.sp_delete_job @job_name = N'税票基础数据检查修复U8'

EXEC msdb.dbo.sp_add_job
    @job_name = N'税票基础数据检查修复U8',
    @enabled = 1,
    @description = N'按计划以辅助库 EAMS 基准表修复 U8 客户开票信息/商品税收编码（dflproc_taxRepairBaseData；生产库名读 tax_RepairConfig）'

EXEC msdb.dbo.sp_add_jobstep
    @job_name = N'税票基础数据检查修复U8',
    @step_name = N'检查修复基础数据',
    @subsystem = N'TSQL',
    @command = N'EXEC dbo.dflproc_taxRepairBaseData',
    @database_name = N'ufdata_008'   -- 辅助库（作业执行库固定不变，年结不动）

-- （可选）日志清理步骤：保留 90 天，随主步骤追加注册
EXEC msdb.dbo.sp_add_jobstep
    @job_name = N'税票基础数据检查修复U8',
    @step_name = N'清理历史日志(保留90天)',
    @subsystem = N'TSQL',
    @command = N'DELETE FROM dbo.tax_RepairLog WHERE run_id NOT IN (SELECT run_id FROM dbo.tax_RepairRun WHERE run_time >= DATEADD(DAY, -90, GETDATE())); DELETE FROM dbo.tax_RepairRun WHERE run_time < DATEADD(DAY, -90, GETDATE())',
    @database_name = N'ufdata_008'   -- 辅助库（固定不变）

EXEC msdb.dbo.sp_add_schedule
    @name = N'每日02:00',
    @freq_type = 4,             -- 每日
    @freq_interval = 1,
    @active_start_time = 020000 -- 02:00:00，按需调整

EXEC msdb.dbo.sp_attach_schedule
    @job_name = N'税票基础数据检查修复U8',
    @schedule_name = N'每日02:00'

EXEC msdb.dbo.sp_update_job @job_name = N'税票基础数据检查修复U8', @start_step_id = 1
*/

-- ============================================================
-- 九、【年度切换】年结后仅需两步（并入每年手动重建 dfl 对象步骤清单）
--   1) 指向新年度生产库（SP 自动读到新库，计划任务本身不动）：
--        UPDATE dbo.tax_RepairConfig SET u8_db_name = N'ufdata_008_2027'
--   2) 新年度生产库需给计划任务登录授权 UPDATE Customer / inventory
--      （旧年度库授权随旧库保留，不影响）
--   说明：辅助库对象（基准/配置/日志/SP）跨年度存活，无需重建；
--         生产库自研 dfl* 视图/函数仍按原流程在新年度库手动重建（与本脚本无关）。
-- ============================================================
PRINT N'=== tax-repair-u8-sqlserver2005.sql 执行完成（当前库：' + DB_NAME() + N'）==='
PRINT N'对象位置：全部在辅助库 ' + DB_NAME() + N'（配置/日志/三个 SP；基准表原表即基准）'
PRINT N'生产库 ufdata_008_2026 零自研对象（仅被跨库引用 Customer / inventory）'
PRINT N'计划任务请调用: EXEC dbo.dflproc_taxRepairBaseData（执行库 = 辅助库）'
PRINT N'年结切换: UPDATE dbo.tax_RepairConfig SET u8_db_name = N''ufdata_008_2027''（计划任务不动）'
PRINT N'权限: 计划任务登录需 ufdata_008 EXECUTE+SELECT(基准/配置)+INSERT(日志) 与 ufdata_008_2026 UPDATE Customer/inventory'
GO
