-- Erp 模块 Schema（合并整理，可重复执行）
-- ============================================================
-- 003_Erp_Schema.sql（合并生成，勿手改）
-- 来源: 005_ReportSchema.sql（报表结构）+ 007_ErpVouchModify.sql（单据修改）
-- ============================================================
-- ============================================================
-- 005_ReportSchema.sql（合并自 022 + 023 + 025 + 028 + 029 + 043
--                       + AddDefaultTabToReport + 039 重命名结果）
-- 报表模块 DDL + ERP 设置表
-- 说明：本文件为合并后的最终形态：
--   - 报表表直接用 erp_rpt_ 前缀（由 034 重命名确定）
--   - 数据源/业务员映射表直接用 erp_settings_ 前缀（由 039 重命名确定）
--   - 所有 ALTER TABLE 列已合并到 CREATE TABLE 中
-- 合并来源：022_ReportTables + 023_ReportDataSource + 025_ReportSalespersonMap
--          + 028_ReportSalespersonType + 029_PivotViewShare
--          + 043_ReportTableView + AddDefaultTabToReport
-- ============================================================

-- ============================================================
-- 一、报表核心表（erp_rpt_* 前缀）
-- ============================================================

-- ============================================================
-- 1. 报表分类表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_category (
    id              BIGSERIAL       PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    parent_id       BIGINT          REFERENCES erp_rpt_category(id) ON DELETE SET NULL,
    sort_order      INT             NOT NULL DEFAULT 0,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_category_parent ON erp_rpt_category(parent_id) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_rpt_category IS '报表分类表';

-- ============================================================
-- 2. 报表主表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_report (
    id                  BIGSERIAL       PRIMARY KEY,
    name                VARCHAR(200)    NOT NULL,
    title               VARCHAR(500)    NOT NULL DEFAULT '',
    description         TEXT,
    category_id         BIGINT          REFERENCES erp_rpt_category(id) ON DELETE SET NULL,
    query_type          VARCHAR(20)     NOT NULL DEFAULT 'sql',
    query_text          TEXT            NOT NULL DEFAULT '',
    query_datasource    VARCHAR(50)     NOT NULL DEFAULT 'main',
    default_tab         VARCHAR(20)     NOT NULL DEFAULT 'table',
    is_system           BOOLEAN         NOT NULL DEFAULT FALSE,
    status              VARCHAR(20)     NOT NULL DEFAULT 'draft',
    is_deleted          BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by          BIGINT          NOT NULL DEFAULT 0,
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by          BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_rpt_report_name ON erp_rpt_report(name) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_rpt_report_category ON erp_rpt_report(category_id) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_rpt_report_status ON erp_rpt_report(status) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_rpt_report IS '报表主表';
COMMENT ON COLUMN erp_rpt_report.query_type IS '查询类型: sql/proc/table';
COMMENT ON COLUMN erp_rpt_report.query_datasource IS '数据源标识: main/erp';
COMMENT ON COLUMN erp_rpt_report.default_tab IS '查看器默认标签页: table/pivot';
COMMENT ON COLUMN erp_rpt_report.status IS '状态: draft/published/disabled';

-- ============================================================
-- 3. 报表字段表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_field (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    field_name      VARCHAR(200)    NOT NULL,
    field_title     VARCHAR(200)    NOT NULL DEFAULT '',
    field_type      VARCHAR(50)     NOT NULL DEFAULT 'string',
    sort_order      INT             NOT NULL DEFAULT 0,
    width           INT             NOT NULL DEFAULT 0,
    align           VARCHAR(10)     NOT NULL DEFAULT 'left',
    is_display      BOOLEAN         NOT NULL DEFAULT TRUE,
    is_sortable     BOOLEAN         NOT NULL DEFAULT TRUE,
    is_filterable   BOOLEAN         NOT NULL DEFAULT FALSE,
    is_groupable    BOOLEAN         NOT NULL DEFAULT FALSE,
    is_summary      BOOLEAN         NOT NULL DEFAULT FALSE,
    summary_type    VARCHAR(20),
    format_pattern  VARCHAR(100),
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_field_report ON erp_rpt_field(report_id) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_rpt_field IS '报表字段表';
COMMENT ON COLUMN erp_rpt_field.field_type IS '数据类型: string/number/date/boolean/money';
COMMENT ON COLUMN erp_rpt_field.summary_type IS '汇总方式: sum/avg/count/max/min';

-- ============================================================
-- 4. 报表过滤条件表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_filter (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    field_name      VARCHAR(200)    NOT NULL,
    label           VARCHAR(200)    NOT NULL DEFAULT '',
    operator        VARCHAR(20)     NOT NULL DEFAULT 'eq',
    default_value   TEXT,
    control_type    VARCHAR(30)     NOT NULL DEFAULT 'text',
    options_query   TEXT,
    sort_order      INT             NOT NULL DEFAULT 0,
    is_required     BOOLEAN         NOT NULL DEFAULT FALSE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_filter_report ON erp_rpt_filter(report_id) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_rpt_filter IS '报表过滤条件表';
COMMENT ON COLUMN erp_rpt_filter.operator IS '运算符: eq/ne/gt/ge/lt/le/like/in/between';
COMMENT ON COLUMN erp_rpt_filter.control_type IS '控件类型: text/select/date/daterange/number/checkbox';

-- ============================================================
-- 5. 报表默认排序配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_sort (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    field_name      VARCHAR(200)    NOT NULL,
    direction       VARCHAR(4)      NOT NULL DEFAULT 'asc',
    sort_order      INT             NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_sort_report ON erp_rpt_sort(report_id);

COMMENT ON TABLE erp_rpt_sort IS '报表默认排序配置表';

-- ============================================================
-- 6. 报表图表配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_chart (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    chart_type      VARCHAR(20)     NOT NULL DEFAULT 'bar',
    title           VARCHAR(200)    NOT NULL DEFAULT '',
    x_field         VARCHAR(200)    NOT NULL DEFAULT '',
    y_fields        JSONB           NOT NULL DEFAULT '[]',
    group_field     VARCHAR(200),
    options         JSONB,
    sort_order      INT             NOT NULL DEFAULT 0,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_chart_report ON erp_rpt_chart(report_id) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_rpt_chart IS '报表图表配置表';
COMMENT ON COLUMN erp_rpt_chart.chart_type IS '图表类型: bar/line/pie/scatter/radar';

-- ============================================================
-- 7. 报表权限表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_permission (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    principal_type  VARCHAR(10)     NOT NULL,
    principal_id    BIGINT          NOT NULL,
    access_type     VARCHAR(20)     NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_rpt_permission_uniq
    ON erp_rpt_permission(report_id, principal_type, principal_id, access_type);

COMMENT ON TABLE erp_rpt_permission IS '报表权限表';
COMMENT ON COLUMN erp_rpt_permission.principal_type IS '主体类型: role/user';
COMMENT ON COLUMN erp_rpt_permission.access_type IS '访问类型: view/export/manage';

-- ============================================================
-- 8. 报表字段级权限表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_field_permission (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    field_name      VARCHAR(200)    NOT NULL,
    principal_type  VARCHAR(10)     NOT NULL,
    principal_id    BIGINT          NOT NULL,
    is_visible      BOOLEAN         NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_rpt_field_permission_uniq
    ON erp_rpt_field_permission(report_id, field_name, principal_type, principal_id);

COMMENT ON TABLE erp_rpt_field_permission IS '报表字段级权限表';

-- ============================================================
-- 9. 用户收藏表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_bookmark (
    id              BIGSERIAL       PRIMARY KEY,
    user_id         BIGINT          NOT NULL,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    sort_order      INT             NOT NULL DEFAULT 0,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_rpt_bookmark_uniq ON erp_rpt_bookmark(user_id, report_id);
CREATE INDEX IF NOT EXISTS idx_erp_rpt_bookmark_user ON erp_rpt_bookmark(user_id);

COMMENT ON TABLE erp_rpt_bookmark IS '用户报表收藏表';

-- ============================================================
-- 10. 报表执行日志表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_execution_log (
    id              BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    user_id         BIGINT          NOT NULL,
    params          JSONB,
    row_count       INT             NOT NULL DEFAULT 0,
    duration_ms     INT             NOT NULL DEFAULT 0,
    is_success      BOOLEAN         NOT NULL DEFAULT TRUE,
    error_message   TEXT,
    executed_at     TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_execution_log_report ON erp_rpt_execution_log(report_id);
CREATE INDEX IF NOT EXISTS idx_erp_rpt_execution_log_user ON erp_rpt_execution_log(user_id);
CREATE INDEX IF NOT EXISTS idx_erp_rpt_execution_log_time ON erp_rpt_execution_log(executed_at DESC);

COMMENT ON TABLE erp_rpt_execution_log IS '报表执行日志表';

-- ============================================================
-- 11. 透视表配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_pivot_view (
    autoid          BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    user_id         BIGINT          NOT NULL,
    pivot_name      VARCHAR(200)    NOT NULL,
    pivot_params    TEXT            NOT NULL DEFAULT '{}',
    is_last         BOOLEAN         NOT NULL DEFAULT FALSE,
    is_shared       BOOLEAN         NOT NULL DEFAULT FALSE,
    created_by_name VARCHAR(100),
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_pivot_view_report
    ON erp_rpt_pivot_view(report_id, user_id);

COMMENT ON TABLE erp_rpt_pivot_view IS '透视表配置';
COMMENT ON COLUMN erp_rpt_pivot_view.pivot_name IS '配置名称';
COMMENT ON COLUMN erp_rpt_pivot_view.pivot_params IS '透视表参数JSON';
COMMENT ON COLUMN erp_rpt_pivot_view.is_last IS '是否为最后使用配置';
COMMENT ON COLUMN erp_rpt_pivot_view.is_shared IS '是否已共享';
COMMENT ON COLUMN erp_rpt_pivot_view.created_by_name IS '创建者姓名';

-- ============================================================
-- 12. 透视表共享目标表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_pivot_view_share (
    autoid          BIGSERIAL       PRIMARY KEY,
    pivot_view_id   BIGINT          NOT NULL REFERENCES erp_rpt_pivot_view(autoid) ON DELETE CASCADE,
    target_type     VARCHAR(20)     NOT NULL CHECK (target_type IN ('user', 'role')),
    target_id       BIGINT          NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    UNIQUE(pivot_view_id, target_type, target_id)
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_pivot_view_share_target
    ON erp_rpt_pivot_view_share(target_type, target_id);

COMMENT ON TABLE erp_rpt_pivot_view_share IS '透视表定向共享目标';
COMMENT ON COLUMN erp_rpt_pivot_view_share.target_type IS '共享目标类型: user/role';
COMMENT ON COLUMN erp_rpt_pivot_view_share.target_id IS '共享目标ID（用户ID或角色ID）';

-- ============================================================
-- 13. 报表数据表视图格式配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_table_view (
    autoid          BIGSERIAL       PRIMARY KEY,
    report_id       BIGINT          NOT NULL REFERENCES erp_rpt_report(id) ON DELETE CASCADE,
    user_id         BIGINT          NOT NULL DEFAULT 0,
    view_name       VARCHAR(200)    NOT NULL,
    view_params     TEXT            NOT NULL DEFAULT '{}',
    is_last         BOOLEAN         NOT NULL DEFAULT FALSE,
    is_shared       BOOLEAN         NOT NULL DEFAULT FALSE,
    created_by_name VARCHAR(100),
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_table_view_report
    ON erp_rpt_table_view(report_id, user_id);

COMMENT ON TABLE erp_rpt_table_view IS '报表数据表视图格式配置';
COMMENT ON COLUMN erp_rpt_table_view.view_params IS '视图配置JSON（列顺序/宽度/可见性/冻结/排序等）';
COMMENT ON COLUMN erp_rpt_table_view.is_last IS '是否为最后使用配置';
COMMENT ON COLUMN erp_rpt_table_view.is_shared IS '是否已共享';

-- ============================================================
-- 14. 报表数据表视图共享目标表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_rpt_table_view_share (
    autoid          BIGSERIAL       PRIMARY KEY,
    view_id         BIGINT          NOT NULL REFERENCES erp_rpt_table_view(autoid) ON DELETE CASCADE,
    target_type     VARCHAR(20)     NOT NULL CHECK (target_type IN ('user', 'role')),
    target_id       BIGINT          NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    UNIQUE(view_id, target_type, target_id)
);

CREATE INDEX IF NOT EXISTS idx_erp_rpt_table_view_share_target
    ON erp_rpt_table_view_share(target_type, target_id);

COMMENT ON TABLE erp_rpt_table_view_share IS '报表数据表视图共享目标';

-- ============================================================
-- 二、ERP 设置表（erp_settings_* 前缀）
-- ============================================================

-- ============================================================
-- 15. ERP 数据源配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_settings_datasource (
    id                  BIGSERIAL       PRIMARY KEY,
    name                VARCHAR(100)    NOT NULL UNIQUE,
    display_name        VARCHAR(200)    NOT NULL DEFAULT '',
    db_type             VARCHAR(20)     NOT NULL,
    connection_string   TEXT            NOT NULL,
    description         TEXT,
    sort_order          INT             NOT NULL DEFAULT 0,
    is_enabled          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted          BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by          BIGINT          NOT NULL DEFAULT 0,
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by          BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_erp_settings_datasource_name ON erp_settings_datasource(name) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_erp_settings_datasource_enabled ON erp_settings_datasource(is_enabled) WHERE is_deleted = FALSE;

COMMENT ON TABLE erp_settings_datasource IS 'ERP设置-数据源配置';
COMMENT ON COLUMN erp_settings_datasource.name IS '数据源标识';
COMMENT ON COLUMN erp_settings_datasource.db_type IS '数据库类型: postgresql/sqlserver';
COMMENT ON COLUMN erp_settings_datasource.connection_string IS '连接字符串';

-- ============================================================
-- 16. 员工-业务员映射表
-- ============================================================
CREATE TABLE IF NOT EXISTS erp_settings_salesperson_map (
    employee_id         BIGINT          NOT NULL REFERENCES sys_employees(id) ON DELETE CASCADE,
    salesperson_code    VARCHAR(50)     NOT NULL,
    salesperson_name    VARCHAR(100),
    type                VARCHAR(20)     NOT NULL DEFAULT 'salesperson',
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    PRIMARY KEY (employee_id)
);

CREATE INDEX IF NOT EXISTS idx_erp_settings_salesperson_map_code ON erp_settings_salesperson_map(salesperson_code);

COMMENT ON TABLE erp_settings_salesperson_map IS 'ERP设置-员工业务员映射表';
COMMENT ON COLUMN erp_settings_salesperson_map.employee_id IS '系统员工ID';
COMMENT ON COLUMN erp_settings_salesperson_map.salesperson_code IS 'ERP业务员编码';
COMMENT ON COLUMN erp_settings_salesperson_map.salesperson_name IS '业务员名称';
COMMENT ON COLUMN erp_settings_salesperson_map.type IS '类型: salesperson=业务员(受限), supervisor=主管(不受限)';

-- ============================================================
-- 初始化：默认报表分类
-- ============================================================
INSERT INTO erp_rpt_category (id, name, sort_order) VALUES
    (1, '常用报表', 0),
    (2, '销售报表', 10),
    (3, '库存报表', 20),
    (4, '财务报表', 30),
    (5, '人事报表', 40),
    (6, '其他',     999)
ON CONFLICT (id) DO NOTHING;

-- ============================================================
-- 初始化：默认数据源
-- 注意：以下连接串中的口令为占位符（__CHANGE_ME__），仅供开发环境初启。
-- 生产环境部署后，请通过「报表 → 数据源配置」页面更新为真实连接串；
-- ErpConnectionFactory 运行时实时读表，改完即生效。
-- 切勿将真实数据库口令提交到源码。
-- ============================================================
-- 数据源种子：改用 WHERE NOT EXISTS（ON CONFLICT (name) 依赖表唯一约束，存量库表无该约束时执行失败）
INSERT INTO erp_settings_datasource (name, display_name, db_type, connection_string, description, sort_order, created_by)
SELECT 'main',   '主库 (PostgreSQL)',   'postgresql', 'Host=localhost;Port=5432;Database=eams2026;Username=postgres;Password=__CHANGE_ME__', 'EAMS2026 主数据库', 1, 1
WHERE NOT EXISTS (SELECT 1 FROM erp_settings_datasource WHERE name = 'main');

INSERT INTO erp_settings_datasource (name, display_name, db_type, connection_string, description, sort_order, created_by)
SELECT 'erp',    'ERP (SQL Server)',    'sqlserver',  'Server=db;Database=AppData;User ID=sa;Password=__CHANGE_ME__;TrustServerCertificate=True', 'EAMS_4.6 ERP 数据库', 2, 1
WHERE NOT EXISTS (SELECT 1 FROM erp_settings_datasource WHERE name = 'erp');-- ============================================================
-- 007_ErpVouchModify.sql（合并自 030 + 031 + 032 + 033 + 042 最终结果）
-- ERP 单据修改模块 DDL + 权限（含 erp-settings 子模块）
-- 说明：本文件为合并后的最终形态：
--   - 建表直接用 erp_vouch_modify_logs（跳过重命名步骤）
--   - 权限编码用最终格式 erp-vouchmodify:* / erp-settings:*
-- 合并来源：030_ErpVouchModify + 031_ErpVouchModifyPermissions
--          + 032_ErpPermissionAdjustment + 033_RenameVouchModifyLogs
--          + 042_RestructurePermissions
-- ============================================================

-- ============================================================
-- 一、表结构
-- ============================================================

-- 修改日志表
CREATE TABLE IF NOT EXISTS erp_vouch_modify_logs (
    id              BIGSERIAL       PRIMARY KEY,
    vouch_type      VARCHAR(20)     NOT NULL CHECK (vouch_type IN ('order', 'dispatch')),
    vouch_id        BIGINT          NOT NULL,
    vouch_code      VARCHAR(100)    NOT NULL,
    field_name      VARCHAR(50)     NOT NULL,
    old_value       TEXT,
    new_value       TEXT,
    operator_id     BIGINT          NOT NULL,
    operator_name   VARCHAR(100)    NOT NULL,
    operate_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    status          VARCHAR(20)     NOT NULL DEFAULT 'SUCCESS' CHECK (status IN ('SUCCESS', 'FAILED')),
    error_msg       TEXT
);

CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_vouch_type ON erp_vouch_modify_logs(vouch_type);
CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_operator_id ON erp_vouch_modify_logs(operator_id);
CREATE INDEX IF NOT EXISTS idx_erp_vouch_modify_logs_operate_at ON erp_vouch_modify_logs(operate_at DESC);

COMMENT ON TABLE erp_vouch_modify_logs IS 'ERP单据修改操作日志';
COMMENT ON COLUMN erp_vouch_modify_logs.vouch_id IS '单据ID (soid / dlid)';
COMMENT ON COLUMN erp_vouch_modify_logs.vouch_code IS '单据编号 (cSOCode / cDLCode)';
COMMENT ON COLUMN erp_vouch_modify_logs.field_name IS '修改的字段名';
COMMENT ON COLUMN erp_vouch_modify_logs.status IS '操作状态: SUCCESS=成功, FAILED=失败';

-- ============================================================
-- 二、权限
-- ============================================================

-- 确保 erp 顶级菜单已存在（006 已创建，此处幂等）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT 'ERP辅助', 'erp', 'menu', NULL, NULL, 'Document', 8, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp' AND is_deleted = FALSE);

-- ============================================================
-- 1. 单据修改子菜单（erp-vouchmodify）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '单据修改', 'erp-vouchmodify', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), 20, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-vouchmodify' AND is_deleted = FALSE);

-- 单据修改按钮（挂载到 erp-vouchmodify 下）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货日期修改', 'erp-vouchmodify:date', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-vouchmodify:date' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '订单客户修改', 'erp-vouchmodify:order', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-vouchmodify:order' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '发货单客户修改', 'erp-vouchmodify:dispatch', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 3, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-vouchmodify:dispatch' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '修改日志', 'erp-vouchmodify:log', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-vouchmodify' LIMIT 1), 4, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-vouchmodify:log' AND is_deleted = FALSE);

-- ============================================================
-- 2. 设置子菜单（erp-settings）
-- ============================================================
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '设置', 'erp-settings', 'menu', (SELECT id FROM sys_permissions WHERE code = 'erp' LIMIT 1), 30, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-settings' AND is_deleted = FALSE);

-- 设置按钮（挂载到 erp-settings 下）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '数据源配置', 'erp-settings:datasource', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-settings' LIMIT 1), 1, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-settings:datasource' AND is_deleted = FALSE);

INSERT INTO sys_permissions (name, code, type, parent_id, sort_order, is_deleted, created_at, created_by, updated_at, updated_by)
SELECT '业务员对照', 'erp-settings:salesperson', 'button', (SELECT id FROM sys_permissions WHERE code = 'erp-settings' LIMIT 1), 2, FALSE, NOW(), 1, NOW(), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'erp-settings:salesperson' AND is_deleted = FALSE);

-- ============================================================
-- 3. 将以上所有新权限授予超级管理员角色
-- ============================================================
INSERT INTO sys_role_permissions (role_id, permission_id)
SELECT 1, p.id
FROM sys_permissions p
WHERE p.code IN (
    'erp-vouchmodify', 'erp-vouchmodify:date', 'erp-vouchmodify:order',
    'erp-vouchmodify:dispatch', 'erp-vouchmodify:log',
    'erp-settings', 'erp-settings:datasource', 'erp-settings:salesperson'
)
  AND p.is_deleted = FALSE
  AND NOT EXISTS (
    SELECT 1 FROM sys_role_permissions rp
    WHERE rp.role_id = 1 AND rp.permission_id = p.id
  );

-- M4 修复：显式 ID 种子不推进 BIGSERIAL 序列，此处统一同步，避免首次新增报表分类撞主键
SELECT SETVAL(pg_get_serial_sequence('erp_rpt_category', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM erp_rpt_category));