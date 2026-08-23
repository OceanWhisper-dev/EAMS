-- Tax 模块 Schema（合并整理，可重复执行）
-- ============================================================
-- 005_TaxInvoice_Schema.sql（合并生成，勿手改）
-- 税票管理模块（迁移自 Project_to_be_Imported/taxViewCoding）
-- 功能：数电票导入、备注解析、ERP发货单自动核销、税票查询、手工核销、批量开票
-- 来源: 005_TaxInvoice_Schema + 008_BatchInvoice_Schema
--       009~013 联调补丁（taxautoid / 列加宽 / TEXT / sheet_names / file_bytes）已并入最终表定义
-- 前置: U8 侧改造已完成（视图函数化 + SP 加 @checkTime），见 docs/01-developer/13-tax-batch-invoice-design.md
-- ============================================================

-- ============================================================
-- 一、税票主表 erp_tax_bill_main
-- 映射原 taxBillMain；税票开具后不可修改删除
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_bill_main (
    id          BIGSERIAL       PRIMARY KEY,
    sdphm       VARCHAR(50)     NOT NULL DEFAULT '',          -- 数电票号码（20位）
    fphm        VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票号码
    djh         VARCHAR(50)     NOT NULL DEFAULT '',          -- 单据号
    fpzl        VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票票种
    lbdm        VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票代码/类别代码
    kprq        TIMESTAMPTZ,                                  -- 开票日期
    gfmc        VARCHAR(200)    NOT NULL DEFAULT '',          -- 购方名称
    gfsh        VARCHAR(100)    NOT NULL DEFAULT '',          -- 购方税号
    gfyhzh      VARCHAR(100)    NOT NULL DEFAULT '',          -- 购方银行帐号
    gfdzdh      VARCHAR(200)    NOT NULL DEFAULT '',          -- 购方地址电话
    xfmc        VARCHAR(200)    NOT NULL DEFAULT '',          -- 销方名称
    xfsh        VARCHAR(100)    NOT NULL DEFAULT '',          -- 销方税号
    xfyhzh      VARCHAR(100)    NOT NULL DEFAULT '',          -- 销方银行帐号
    xfdzdh      VARCHAR(200)    NOT NULL DEFAULT '',          -- 销方地址电话
    hjje        NUMERIC(18,2),                                -- 合计金额
    hjse        NUMERIC(18,2),                                -- 合计税额
    jshj        NUMERIC(18,2),                                -- 价税合计
    bz          TEXT            NOT NULL DEFAULT '',          -- 备注
    kpr         VARCHAR(50)     NOT NULL DEFAULT '',          -- 开票人
    fhr         VARCHAR(50)     NOT NULL DEFAULT '',          -- 复核人
    skr         VARCHAR(50)     NOT NULL DEFAULT '',          -- 收款人
    spbmbbh     VARCHAR(50)     NOT NULL DEFAULT '',          -- 商品编码版本号
    hsbz        SMALLINT,                                     -- 含税标志
    zfbz        BOOLEAN         NOT NULL DEFAULT FALSE,       -- 作废标志
    fply        VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票来源
    zsfp        BOOLEAN         NOT NULL DEFAULT TRUE,        -- 正数发票
    fpfxdj      VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票风险等级
    fpzt        VARCHAR(50)     NOT NULL DEFAULT '',          -- 发票状态
    is_deleted  BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by  BIGINT          NOT NULL DEFAULT 0,
    updated_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by  BIGINT          NOT NULL DEFAULT 0
);

COMMENT ON TABLE  erp_tax_bill_main              IS '税票主表（数电票，开具后不可修改删除）';
COMMENT ON COLUMN erp_tax_bill_main.sdphm        IS '数电票号码（20位）';
COMMENT ON COLUMN erp_tax_bill_main.fphm         IS '发票号码';
COMMENT ON COLUMN erp_tax_bill_main.lbdm         IS '发票代码/类别代码';
COMMENT ON COLUMN erp_tax_bill_main.kprq         IS '开票日期';
COMMENT ON COLUMN erp_tax_bill_main.gfmc         IS '购方名称';
COMMENT ON COLUMN erp_tax_bill_main.gfsh         IS '购方税号';
COMMENT ON COLUMN erp_tax_bill_main.hjje         IS '合计金额';
COMMENT ON COLUMN erp_tax_bill_main.hjse         IS '合计税额';
COMMENT ON COLUMN erp_tax_bill_main.jshj         IS '价税合计（优先使用）';
COMMENT ON COLUMN erp_tax_bill_main.bz           IS '备注（含 ERP 单据关联信息）';
COMMENT ON COLUMN erp_tax_bill_main.zsfp         IS '是否正数发票';

-- M7 修复：sdphm 默认 ''（待回填），部分唯一索引排除空串，避免多张待回填发票互相撞唯一
CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_tax_bill_main_sdphm ON erp_tax_bill_main(sdphm) WHERE is_deleted = FALSE AND sdphm <> '';
CREATE INDEX IF NOT EXISTS idx_erp_tax_bill_main_kprq ON erp_tax_bill_main(kprq DESC) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_tax_bill_main_gfmc ON erp_tax_bill_main(gfmc) WHERE is_deleted = FALSE;

-- ============================================================
-- 二、税票明细表 erp_tax_bill_detail
-- 映射原 taxBillDetails
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_bill_detail (
    id          BIGSERIAL       PRIMARY KEY,
    bill_id     BIGINT          NOT NULL REFERENCES erp_tax_bill_main(id) ON DELETE CASCADE,  -- 税票主表ID
    xh          INT,                                            -- 序号
    spmc        VARCHAR(500)    NOT NULL DEFAULT '',            -- 商品名称
    ggxh        VARCHAR(200)    NOT NULL DEFAULT '',            -- 规格型号
    jldw        VARCHAR(50)     NOT NULL DEFAULT '',            -- 计量单位
    dj          NUMERIC(18,6),                                  -- 单价
    sl          NUMERIC(18,4),                                  -- 数量
    je          NUMERIC(18,2),                                  -- 金额
    slv         NUMERIC(10,4),                                  -- 税率
    se          NUMERIC(18,2),                                  -- 税额
    spbm        VARCHAR(100)    NOT NULL DEFAULT '',            -- 商品编码
    qyspbm      VARCHAR(100)    NOT NULL DEFAULT '',            -- 企业商品编码
    syyhzcbz    SMALLINT,                                       -- 优惠政策标识
    lslbz       VARCHAR(20)     NOT NULL DEFAULT '',            -- 零税率标识
    yhzcsm      VARCHAR(500)    NOT NULL DEFAULT '',            -- 优惠政策说明
    jshj        NUMERIC(18,2),                                  -- 价税合计
    tdywlx      VARCHAR(50)     NOT NULL DEFAULT '',            -- 特定业务类型
    sdphm       VARCHAR(50)     NOT NULL DEFAULT '',            -- 数电票号码
    is_deleted  BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  erp_tax_bill_detail             IS '税票明细表';
COMMENT ON COLUMN erp_tax_bill_detail.bill_id     IS '税票主表ID';
COMMENT ON COLUMN erp_tax_bill_detail.spmc        IS '商品名称';
COMMENT ON COLUMN erp_tax_bill_detail.sdphm       IS '数电票号码（导入时冗余，便于关联）';

CREATE INDEX IF NOT EXISTS idx_erp_tax_bill_detail_bill ON erp_tax_bill_detail(bill_id) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_tax_bill_detail_sdphm ON erp_tax_bill_detail(sdphm) WHERE is_deleted = FALSE;

-- ============================================================
-- 三、税票-ERP关联表 erp_tax_ref_erp
-- 映射原 taxRefErp；一张税票可关联多个ERP单据（一对多）
-- erp_vouch_type: F=发货单, T=红冲票
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_ref_erp (
    id               BIGSERIAL       PRIMARY KEY,
    tax_id           BIGINT          NOT NULL REFERENCES erp_tax_bill_main(id) ON DELETE CASCADE,  -- 税票主表ID
    erp_code         VARCHAR(100)    NOT NULL DEFAULT '',       -- ERP单据编码
    erp_je           NUMERIC(18,2),                             -- ERP单据金额
    erp_cus_name     VARCHAR(200)    NOT NULL DEFAULT '',       -- ERP客户名称
    erp_date         TIMESTAMPTZ,                               -- ERP单据日期
    erp_cus_abb_name VARCHAR(100)    NOT NULL DEFAULT '',       -- ERP客户简称
    erp_cus_contact  VARCHAR(100)    NOT NULL DEFAULT '',       -- ERP联系人
    erp_vouch_type   VARCHAR(20)     NOT NULL DEFAULT '',       -- ERP单据类型: F发货单/T红冲票
    tax_erp_code     VARCHAR(100)    NOT NULL DEFAULT '',       -- 税票备注中的ERP代码
    erp_main_id      BIGINT          NOT NULL DEFAULT 0,        -- ERP主表ID/冲红发票ID
    b_verification   BOOLEAN         NOT NULL DEFAULT FALSE,    -- 是否核销
    tax_date         TIMESTAMPTZ,                               -- 发票日期
    fphm             VARCHAR(50)     NOT NULL DEFAULT '',       -- 发票编码
    is_deleted       BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by       BIGINT          NOT NULL DEFAULT 0,
    updated_at       TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by       BIGINT          NOT NULL DEFAULT 0
);

COMMENT ON TABLE  erp_tax_ref_erp                  IS '税票-ERP关联表';
COMMENT ON COLUMN erp_tax_ref_erp.tax_id           IS '税票主表ID';
COMMENT ON COLUMN erp_tax_ref_erp.erp_code         IS 'ERP单据编码';
COMMENT ON COLUMN erp_tax_ref_erp.erp_vouch_type   IS 'ERP单据类型: F发货单/T红冲票';
COMMENT ON COLUMN erp_tax_ref_erp.tax_erp_code     IS '税票备注中的ERP代码（Fxxx/T+20位票号）';
COMMENT ON COLUMN erp_tax_ref_erp.erp_main_id      IS 'ERP主表ID/冲红发票ID';
COMMENT ON COLUMN erp_tax_ref_erp.b_verification   IS '是否已核销';

-- M7 修复：erp_main_id 默认 0（未关联 ERP 主表），部分唯一索引排除 0，避免多张未关联记录互相撞唯一
CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_tax_ref_erp_uniq ON erp_tax_ref_erp(tax_id, erp_main_id, erp_vouch_type) WHERE is_deleted = FALSE AND erp_main_id <> 0;
CREATE INDEX IF NOT EXISTS idx_erp_tax_ref_erp_verification ON erp_tax_ref_erp(b_verification) WHERE is_deleted = FALSE;
-- M11 修复：按 erp_code / erp_main_id 反查（核销关联）为高频查询，原仅部分唯一索引覆盖 (tax_id,erp_main_id,erp_vouch_type)，补齐普通索引
CREATE INDEX IF NOT EXISTS idx_erp_tax_ref_erp_erp_code ON erp_tax_ref_erp(erp_code) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_tax_ref_erp_erp_main_id ON erp_tax_ref_erp(erp_main_id) WHERE is_deleted = FALSE;

-- ============================================================
-- 四、税票核销主表 erp_tax_verification_main
-- 映射原 taxVerificationMain；核销审计轨迹
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_verification_main (
    v_mid                   BIGSERIAL       PRIMARY KEY,        -- 核销主ID
    vm_tax_veri_src_mid     BIGINT          NOT NULL,           -- 源税票ID
    vm_tax_veri_src_fphm    VARCHAR(50)     NOT NULL DEFAULT '',-- 源发票号码
    vm_tax_veri_src_bzcode  VARCHAR(100)    NOT NULL DEFAULT '',-- 源备注编码
    vm_tax_veri_dest_id     BIGINT,                             -- 目标ID
    vm_tax_veri_dest_code   VARCHAR(100)    NOT NULL DEFAULT '',-- 目标编码
    vm_tax_veri_dest_je     NUMERIC(18,2),                      -- 目标金额
    vm_tax_veri_dest_vouch_type VARCHAR(20) NOT NULL DEFAULT '',-- 目标单据类型
    vm_verification_je      NUMERIC(18,2),                      -- 已核销金额
    vm_tax_veri_src_je      NUMERIC(18,2),                      -- 源金额
    created_at              TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by              BIGINT          NOT NULL DEFAULT 0
);

COMMENT ON TABLE  erp_tax_verification_main               IS '税票核销主表（核销审计轨迹）';
COMMENT ON COLUMN erp_tax_verification_main.vm_tax_veri_src_mid IS '源税票ID';
COMMENT ON COLUMN erp_tax_verification_main.vm_tax_veri_src_fphm IS '源发票号码';
COMMENT ON COLUMN erp_tax_verification_main.vm_tax_veri_dest_vouch_type IS '目标单据类型: F发货单/T红冲票';
COMMENT ON COLUMN erp_tax_verification_main.vm_verification_je IS '已核销金额';

CREATE INDEX IF NOT EXISTS idx_erp_tax_veri_main_src ON erp_tax_verification_main(vm_tax_veri_src_mid);

-- ============================================================
-- 五、税票核销子表 erp_tax_verification_detail
-- 映射原 taxVerificationDetail
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_verification_detail (
    v_did                       BIGSERIAL       PRIMARY KEY,   -- 核销子ID
    v_mid                       BIGINT          NOT NULL REFERENCES erp_tax_verification_main(v_mid) ON DELETE CASCADE,  -- 核销主ID
    vd_tax_veri_src_did         BIGINT,                        -- 源子ID
    vd_tax_veri_dest_dlsid      BIGINT,                        -- 目标子ID
    vd_verification_quantity    NUMERIC(18,4),                 -- 核销数量
    vd_verification_date        TIMESTAMPTZ     NOT NULL DEFAULT NOW(),  -- 核销日期
    vd_tax_veri_dest_id         BIGINT,                        -- 目标主ID
    vd_tax_veri_src_mid         BIGINT,                        -- 源主ID
    created_at                  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  erp_tax_verification_detail              IS '税票核销子表';
COMMENT ON COLUMN erp_tax_verification_detail.v_mid        IS '核销主ID';
COMMENT ON COLUMN erp_tax_verification_detail.vd_verification_quantity IS '核销数量';

CREATE INDEX IF NOT EXISTS idx_erp_tax_veri_detail_vmid ON erp_tax_verification_detail(v_mid);

-- ============================================================
-- 六、税票查询视图 v_erp_tax_invoice
-- 映射原 v_TaxInvoice：税票主表 + 明细 + 核销状态
-- ============================================================
CREATE OR REPLACE VIEW v_erp_tax_invoice AS
SELECT
    m.id              AS tax_id,
    m.sdphm,
    m.kprq,
    m.gfmc,
    m.gfsh,
    COALESCE(m.jshj, m.hjje + COALESCE(m.hjse, 0)) AS total,
    m.fpzl,
    m.lbdm,
    m.gfyhzh,
    m.gfdzdh,
    m.hjje,
    m.hjse,
    m.bz,
    m.kpr,
    m.fhr,
    m.skr,
    m.fply,
    m.zsfp,
    m.fpfxdj,
    m.fpzt,
    m.zfbz,
    d.xh,
    d.spmc,
    d.ggxh,
    d.jldw,
    d.dj,
    d.sl,
    d.je,
    d.slv,
    d.se,
    d.spbm,
    d.qyspbm,
    d.jshj       AS detail_jshj,
    d.tdywlx,
    COALESCE(BOOL_OR(r.b_verification), FALSE) AS b_verification
FROM erp_tax_bill_main m
LEFT JOIN erp_tax_bill_detail d ON d.bill_id = m.id AND d.is_deleted = FALSE
LEFT JOIN erp_tax_ref_erp r ON r.tax_id = m.id AND r.is_deleted = FALSE
WHERE m.is_deleted = FALSE
GROUP BY m.id, d.id;

COMMENT ON VIEW v_erp_tax_invoice IS '税票查询视图（主表+明细+核销状态）';

-- ============================================================
-- 七、税票核销视图 v_erp_tax_main_verification
-- 映射原 vwdfl_taxMainVerification：税票主表 + 核销金额
-- ============================================================
CREATE OR REPLACE VIEW v_erp_tax_main_verification AS
SELECT
    m.id,
    m.djh,
    m.fpzl,
    m.lbdm,
    m.fphm,
    m.kprq,
    m.gfmc,
    m.gfsh,
    m.gfyhzh,
    m.gfdzdh,
    m.xfmc,
    m.xfsh,
    m.xfyhzh,
    m.xfdzdh,
    m.hjje,
    m.hjse,
    m.bz,
    m.kpr,
    m.fhr,
    m.skr,
    m.spbmbbh,
    m.hsbz,
    m.zfbz,
    m.sdphm,
    COALESCE(m.jshj, m.hjje + COALESCE(m.hjse, 0)) AS jshj,
    m.fply,
    m.zsfp,
    m.fpfxdj,
    m.fpzt,
    v.v_mid,
    v.vm_tax_veri_src_mid,
    v.vm_tax_veri_src_fphm,
    v.vm_tax_veri_src_bzcode,
    v.vm_tax_veri_dest_id,
    v.vm_tax_veri_dest_code,
    v.vm_tax_veri_dest_je,
    v.vm_tax_veri_dest_vouch_type,
    -- 已核销金额：优先取 taxRefErp 中已核销关联的 erp_je 之和（实际核销状态来源），
    -- 审计表为空（历史数据未写审计）时也能正确显示已核销金额
    -- SUM() 返回无精度 numeric，需显式转换以保持列类型 numeric(18,2)
    COALESCE(r.verified_je, v.vm_verification_je)::numeric(18,2) AS vm_verification_je,
    v.vm_tax_veri_src_je
FROM erp_tax_bill_main m
LEFT JOIN erp_tax_verification_main v ON v.vm_tax_veri_src_mid = m.id
LEFT JOIN (
    SELECT tax_id, SUM(erp_je) FILTER (WHERE b_verification = TRUE) AS verified_je
    FROM erp_tax_ref_erp
    WHERE is_deleted = FALSE
    GROUP BY tax_id
) r ON r.tax_id = m.id;

COMMENT ON VIEW v_erp_tax_main_verification IS '税票核销视图（主表+核销金额，用于未核销/已核销查询）';

-- ============================================================
-- 八、开票批次主表 erp_tax_batch
-- 批量开票功能（TaxBatchInvoice），关联设计 docs/01-developer/13-tax-batch-invoice-design.md
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_batch (
    id            BIGSERIAL       PRIMARY KEY,
    check_time    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),  -- 批次标识（点击"生成"时取当前时间，语义同原 checkTime）
    batch_no      VARCHAR(32)     NOT NULL,               -- 可读批次号 yyyyMMddHHmmss
    date_from     DATE,                                   -- 查询范围快照
    date_to       DATE,
    total_count   INT             NOT NULL DEFAULT 0,     -- 勾选明细行数
    result_count  INT             NOT NULL DEFAULT 0,     -- SP 生成结果行数
    zk_warn_count INT             NOT NULL DEFAULT 0,     -- 折扣质疑行数（存货分类=0002 且金额>0）
    status        VARCHAR(20)     NOT NULL DEFAULT 'GENERATED',  -- GENERATED/EXPORTED
    created_by    BIGINT          NOT NULL DEFAULT 0,
    created_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  erp_tax_batch IS '开票批次主表（批量开票，勾选即生成）';
COMMENT ON COLUMN erp_tax_batch.check_time IS '批次标识（点击生成时的当前时间，与 U8 tax_CheckingLog.checkTime 对应）';
COMMENT ON COLUMN erp_tax_batch.batch_no IS '可读批次号 yyyyMMddHHmmss';
COMMENT ON COLUMN erp_tax_batch.status IS 'GENERATING=生成中(瞬态,生成锁) / GENERATED=已生成可导出 / EXPORTED=已导出；进程异常中断若停留在 GENERATING 需手动 UPDATE 恢复为 GENERATED';

-- ============================================================
-- 九、批次勾选明细 erp_tax_batch_detail（勾选时快照）
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_batch_detail (
    id          BIGSERIAL   PRIMARY KEY,
    batch_id    BIGINT      NOT NULL REFERENCES erp_tax_batch(id) ON DELETE CASCADE,
    idlsid      BIGINT      NOT NULL,                     -- U8 DispatchLists.iDLsID（视图输出列 idlsid，勾选最小粒度）
    taxautoid   VARCHAR(50) NOT NULL DEFAULT '',         -- 发票流水号（手工录入；同一流水号归并开一张税票，对应 U8 tax_CheckingLog.orderid）
    cdlcode     VARCHAR(50) NOT NULL DEFAULT '',          -- 发货单号
    ddate       DATE,
    ccuscode    VARCHAR(50) NOT NULL DEFAULT '',
    ccusname    VARCHAR(200) NOT NULL DEFAULT '',
    cinvcode    VARCHAR(50) NOT NULL DEFAULT '',
    cinvname    VARCHAR(200) NOT NULL DEFAULT '',
    cinvstd     VARCHAR(100) NOT NULL DEFAULT '',
    quantity    NUMERIC(18,4),
    unit_price  NUMERIC(18,6),
    sum         NUMERIC(18,2),
    tax_rate    NUMERIC(10,4),
    cinvccode   VARCHAR(24) NOT NULL DEFAULT '',          -- 存货分类编码（0002=折扣）
    is_zk       BOOLEAN     NOT NULL DEFAULT FALSE,       -- 折扣质疑标记（cinvccode='0002' AND sum>0）
    memo        VARCHAR(500) NOT NULL DEFAULT '',
    UNIQUE (batch_id, idlsid)
);

COMMENT ON TABLE  erp_tax_batch_detail IS '开票批次勾选明细（勾选时快照，粒度=U8 idlsid）';
COMMENT ON COLUMN erp_tax_batch_detail.taxautoid IS '发票流水号（手工录入；同一流水号的多行归并开具一张税票，对应 U8 tax_CheckingLog.orderid）';
COMMENT ON COLUMN erp_tax_batch_detail.is_zk IS '折扣质疑（存货分类=0002 且金额>0）';
-- M10 修复：删除冗余索引 idx_tax_batch_detail_batch（batch_id 已被 UNIQUE(batch_id, idlsid) 前缀覆盖）

-- ============================================================
-- 十、批次生成结果 erp_tax_batch_result（SP 多结果集落库，模板取数源）
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_batch_result (
    id          BIGSERIAL   PRIMARY KEY,
    batch_id    BIGINT      NOT NULL REFERENCES erp_tax_batch(id) ON DELETE CASCADE,
    result_set  INT         NOT NULL,                     -- 1=发票明细 2=发票基本信息 3=销售方信息（按 SP 实际结果集）
    row_no      INT         NOT NULL,                     -- 结果集内行号
    payload     JSONB       NOT NULL,                     -- 整行列名->值（列名即 SP 输出列，供模板映射取数）
    created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  erp_tax_batch_result IS '开票批次生成结果（U8 SP 多结果集落库）';
CREATE INDEX IF NOT EXISTS idx_tax_batch_result_batch ON erp_tax_batch_result(batch_id, result_set);

-- ============================================================
-- 十一、金税导入模板版本 erp_tax_template
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_template (
    id          BIGSERIAL   PRIMARY KEY,
    name        VARCHAR(255) NOT NULL,                    -- 模板名（原文件名去扩展名，可含长表头场景）
    version_no  VARCHAR(20)  NOT NULL,                    -- 模板版本号（同模板重新上传递增）
    file_name   VARCHAR(255) NOT NULL,                    -- 原文件名
    sheet_count INT          NOT NULL DEFAULT 1,
    sheet_names JSONB        NOT NULL DEFAULT '[]',       -- 业务 sheet 名列表（排除下拉字典 sheet，供导出按原名重建）
    file_bytes  BYTEA,                                    -- 模板原始 xlsx 字节（导出时以模板为底填充，保留下拉字典/样式/数据验证）
    active      BOOLEAN      NOT NULL DEFAULT TRUE,       -- 当前生效版本
    created_by  BIGINT       NOT NULL DEFAULT 0,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  erp_tax_template IS '金税导入模板版本（xlsx 上传，版本化管理）';
COMMENT ON COLUMN erp_tax_template.sheet_names IS '业务 sheet 名列表（排除下拉字典 sheet，供导出按原名重建）';
COMMENT ON COLUMN erp_tax_template.file_bytes IS '模板原始 xlsx 字节（导出时以模板为底填充，保留下拉字典 sheet/样式/数据验证）';

-- ============================================================
-- 十二、模板列映射 erp_tax_template_column_map（模板列 -> SP 结果集字段）
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_template_column_map (
    id               BIGSERIAL   PRIMARY KEY,
    template_id      BIGINT      NOT NULL REFERENCES erp_tax_template(id) ON DELETE CASCADE,
    sheet_index      INT         NOT NULL DEFAULT 1,      -- 模板 sheet 序号
    template_col     TEXT            NOT NULL,               -- 模板表头文本
    template_col_idx INT             NOT NULL,                -- 模板列位置
    result_set       INT,                                     -- 对应 SP 结果集（NULL=未映射）
    source_field     TEXT,                                    -- 对应 SP 输出列名（NULL=未映射）
    map_status       VARCHAR(10) NOT NULL DEFAULT 'AUTO', -- AUTO/MANUAL
    created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (template_id, sheet_index, template_col_idx)
);

COMMENT ON TABLE  erp_tax_template_column_map IS '金税模板列映射（模板表头 -> SP 结果集字段）';
COMMENT ON COLUMN erp_tax_template_column_map.template_col IS '模板表头文本';
COMMENT ON COLUMN erp_tax_template_column_map.source_field IS '对应 SP 输出列名（NULL=未映射）';

-- ============================================================
-- 十三、字段字典 erp_tax_field_dict（SP 输出列 -> 语义，供自动映射）
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_tax_field_dict (
    id          BIGSERIAL   PRIMARY KEY,
    result_set  INT         NOT NULL,
    field_name  VARCHAR(100) NOT NULL,
    label       VARCHAR(100) NOT NULL DEFAULT '',
    UNIQUE (result_set, field_name)
);

COMMENT ON TABLE  erp_tax_field_dict IS 'SP 输出列字段字典（模板自动映射用）';

-- ============================================================
-- 十四、迁移的辅助表（原 ufdata_008）
-- ============================================================
-- 商品税收编码（原 tax_GoodsTaxCode）
CREATE TABLE IF NOT EXISTS tax_goods_tax_code (
    cinvccode      VARCHAR(24) PRIMARY KEY,
    cinvcname      VARCHAR(200) NOT NULL DEFAULT '',
    goods_tax_code VARCHAR(40)  NOT NULL DEFAULT ''
);
COMMENT ON TABLE tax_goods_tax_code IS '商品税收编码（原 ufdata_008.tax_GoodsTaxCode 迁移）';

-- 客户开票信息（原 tax_CustomerInfo）
CREATE TABLE IF NOT EXISTS tax_customer_info (
    autoid                SERIAL PRIMARY KEY,
    customer_name         VARCHAR(510) NOT NULL DEFAULT '',
    taxpayer_id           VARCHAR(510) NOT NULL DEFAULT '',
    short_code            INT,
    address               VARCHAR(510) NOT NULL DEFAULT '',
    phone                VARCHAR(510) NOT NULL DEFAULT '',
    bank_name             VARCHAR(510) NOT NULL DEFAULT '',
    bank_account_number   VARCHAR(510) NOT NULL DEFAULT '',
    email                 VARCHAR(510) NOT NULL DEFAULT '',
    is_default_address    VARCHAR(510) NOT NULL DEFAULT '',
    customer_category_name VARCHAR(510) NOT NULL DEFAULT ''
);
COMMENT ON TABLE tax_customer_info IS '客户开票信息（原 ufdata_008.tax_CustomerInfo 迁移）';

-- ============================================================
-- M13 修复（并入 schema）：tax_customer_info(customer_name, taxpayer_id) 唯一约束
-- TaxBatchInvoiceRepository.UpsertCustomerInfosAsync 以 (customer_name, taxpayer_id)
-- 为唯一键先 UPDATE 后 INSERT，无唯一约束时并发导入会重复插入且每次全表扫描；
-- 补唯一约束后可用 ON CONFLICT 原子化。原独立迁移 m13_tax_indexes_unique.sql 已并入本文件。
-- 新库建表后可加约束；已部署库表已存在时建表不生效，此处用
-- 「去重 + DO $$ 判重补约束」幂等兜底（限定表名，避免同名约束误判）。
-- ============================================================
DELETE FROM tax_customer_info a
USING tax_customer_info b
WHERE a.autoid > b.autoid
  AND a.customer_name = b.customer_name
  AND a.taxpayer_id = b.taxpayer_id;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'uq_tax_customer_info_name_taxpayer'
          AND conrelid = 'tax_customer_info'::regclass
    ) THEN
        ALTER TABLE tax_customer_info
            ADD CONSTRAINT uq_tax_customer_info_name_taxpayer
            UNIQUE (customer_name, taxpayer_id);
    END IF;
END $$;

-- [006]
-- ============================================================
-- 006_TaxVerification_Audit.sql
-- 税票核销表补齐审计字段（对齐 BaseEntity）：
--   erp_tax_verification_main  原仅 created_by，缺 created_at/is_deleted/updated_at/updated_by
--   erp_tax_verification_detail 原仅 created_at，缺 created_by/is_deleted/updated_at/updated_by
-- 实体 TaxVerificationMain/TaxVerificationDetail 已统一继承 BaseEntity（主键 v_mid/v_did → Id 语义）
-- ============================================================

-- 核销主表
ALTER TABLE erp_tax_verification_main
    ADD COLUMN IF NOT EXISTS created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ADD COLUMN IF NOT EXISTS updated_at  TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS updated_by  BIGINT      NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS is_deleted  BOOLEAN     NOT NULL DEFAULT FALSE;

-- 核销子表
ALTER TABLE erp_tax_verification_detail
    ADD COLUMN IF NOT EXISTS created_by  BIGINT      NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS updated_at  TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS updated_by  BIGINT      NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS is_deleted  BOOLEAN     NOT NULL DEFAULT FALSE;

-- [008]
-- ============================================================
-- 008. 税票核销关联表增加业务员姓名冗余列
-- 背景：税票"业务员看自己的"原为跨库关联（U8 发货单 → PG 税票），
--      现改为 PG 核销表冗余业务员姓名，查询直连不再跨库。
-- 兼容性：仅新增列；已核销记录的业务员姓名由回填工具（TaxSalespersonBackfill）补齐。
-- 幂等：可重复执行。
-- ============================================================

ALTER TABLE erp_tax_ref_erp
    ADD COLUMN IF NOT EXISTS salesperson_name VARCHAR(100) NULL;

COMMENT ON COLUMN erp_tax_ref_erp.salesperson_name IS '核销发货单业务员姓名（U8 cPersonCode 对应 Person 姓名冗余，税票数据权限过滤用）';

-- 业务员姓名过滤索引（数据权限：业务员查自己发货单的核销税票）
-- M13 修复（并入 schema）：索引定义统一为部分索引 WHERE is_deleted = FALSE——
-- 原独立迁移 m13 曾建全量索引（无 WHERE），与 TaxInvoiceRepository 实际查询
-- （salesperson_name = @X AND is_deleted = FALSE / IS NULL）不匹配，全量索引冗余；
-- 此处保持与查询谓词匹配的部分索引，已部署库若存在旧全量索引则 DROP 后重建对齐。
DROP INDEX IF EXISTS idx_erp_tax_ref_erp_salesperson_name;
CREATE INDEX IF NOT EXISTS idx_erp_tax_ref_erp_salesperson_name
    ON erp_tax_ref_erp(salesperson_name) WHERE is_deleted = FALSE;
