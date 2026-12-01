-- ============================================================
-- U8 EAI 数据交换模块 schema：查询条件 / 值替换规则 / 交换日志（本库 PostgreSQL）
-- 迁移自原 WinForms 工具 EAIExchange_0.3 的 SQL 库 EAIExchange（Filter/Replace/Log 三表）
-- 设计说明:
--   · 隔离键 = acc_id + vouch_name（对齐原 accId+vouchId 语义；原 Vouch 表不迁移，
--     单据目录每次从 U8 元数据库 UFMeta_{账套} 动态读取，无需本地持久化）
--   · 原 Replace.replIndex/replFromNode 语义保留（节点取值/来源节点替换）
--   · 日志表存交换全文（请求/响应 XML），支持回放重导
-- ============================================================

CREATE TABLE IF NOT EXISTS eai_filter (
    id                   SERIAL PRIMARY KEY,
    acc_id               VARCHAR(10)   NOT NULL,
    vouch_name           VARCHAR(100)  NOT NULL,
    filter_field         VARCHAR(200),
    filter_comp          VARCHAR(10),
    filter_value         VARCHAR(510),
    filter_link          VARCHAR(10),
    filter_where_script  TEXT,
    filter_display       VARCHAR(200),
    is_deleted           BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    created_by           BIGINT,
    updated_at           TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_by           BIGINT
);

COMMENT ON TABLE eai_filter IS 'EAI 交换查询条件（迁移自 EAIExchange.Filter，隔离键 acc_id+vouch_name）';
COMMENT ON COLUMN eai_filter.filter_field IS '过滤字段（UFMeta EAI_RsXml 节点字段）';
COMMENT ON COLUMN eai_filter.filter_comp IS '比较运算符（=、<>、>、<、>=、<=、like 等，原 filterComp 编码值）';
COMMENT ON COLUMN eai_filter.filter_link IS '连接符（and/or，对齐原 filterLink）';
COMMENT ON COLUMN eai_filter.filter_where_script IS '整段 SQL 脚本条件（非空时优先于逐条条件，原样透传 U8 EAI，不在本系统执行）';
COMMENT ON COLUMN eai_filter.filter_display IS '字段显示名（来自 EAI_RsXml description）';

CREATE TABLE IF NOT EXISTS eai_replace (
    id              SERIAL PRIMARY KEY,
    acc_id          VARCHAR(10)   NOT NULL,
    vouch_name      VARCHAR(100)  NOT NULL,
    repl_node       VARCHAR(200)  NOT NULL,
    repl_src        TEXT,
    repl_des        TEXT,
    repl_is_regex   BOOLEAN,
    repl_from_node  VARCHAR(200),
    repl_index      INT,
    is_deleted      BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    created_by      BIGINT,
    updated_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_by      BIGINT
);

COMMENT ON TABLE eai_replace IS 'EAI 交换值替换规则（迁移自 EAIExchange.Replace）';
COMMENT ON COLUMN eai_replace.repl_node IS '被替换的 XML 节点名（//节点 匹配）';
COMMENT ON COLUMN eai_replace.repl_src IS '源值；''*'' 表示整值替换';
COMMENT ON COLUMN eai_replace.repl_des IS '目标值';
COMMENT ON COLUMN eai_replace.repl_is_regex IS 'TRUE 时 repl_src 按正则逐匹配替换';
COMMENT ON COLUMN eai_replace.repl_from_node IS '来源节点名（非空时取该节点文本作为目标值，忽略 src/des）';

CREATE TABLE IF NOT EXISTS eai_log (
    id          BIGSERIAL PRIMARY KEY,
    log_date    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    log_proc    VARCHAR(10)  NOT NULL,
    log_vouch   VARCHAR(100) NOT NULL,
    log_import  TEXT         NOT NULL,
    log_result  TEXT,
    created_by  BIGINT
);

COMMENT ON TABLE eai_log IS 'EAI 交换日志（迁移自 EAIExchange.Log；每次交换成功或失败均全文留痕）';
COMMENT ON COLUMN eai_log.log_proc IS '操作类型：Query/Add/Delete/Edit';
COMMENT ON COLUMN eai_log.log_import IS '请求 XML 全文';
COMMENT ON COLUMN eai_log.log_result IS '响应 XML 全文（回放重导的数据来源）';

CREATE INDEX IF NOT EXISTS idx_eai_log_date  ON eai_log (log_date);
CREATE INDEX IF NOT EXISTS idx_eai_log_vouch ON eai_log (log_vouch);
CREATE INDEX IF NOT EXISTS idx_eai_filter_key    ON eai_filter (acc_id, vouch_name) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_eai_replace_key   ON eai_replace (acc_id, vouch_name) WHERE is_deleted = FALSE;
