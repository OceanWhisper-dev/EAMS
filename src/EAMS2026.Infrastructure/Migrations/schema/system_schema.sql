-- System 模块 Schema（合并整理，可重复执行）
-- ============================================================
-- 001_System_Schema.sql（合并生成，勿手改）
-- 来源: 001_CoreSchema.sql（基础域结构）
-- ============================================================
-- ============================================================
-- 001_CoreSchema.sql（合并自 001~007）
-- EAMS2026 基础域 DDL — 核心 10 表 + 消息 + 仪表盘
-- 目标数据库: PostgreSQL 18
-- 说明：本文件为合并后的最终形态，建表即包含所有列，
--       可直接用于新数据库初始化。
-- 合并来源：001_InitialSchema + 002_Messages + 003_ForceChangePassword
--          + 004_OperationLog + 005_DashboardConfig + 006_DashboardEnhanced
--          + 007_DashboardColumnsToText
-- ============================================================

-- 创建数据库（需在 psql 中以 superuser 执行）
-- CREATE DATABASE eams2026 WITH ENCODING 'UTF8' LC_COLLATE 'zh_CN.UTF-8' LC_CTYPE 'zh_CN.UTF-8';

-- ============================================================
-- 1. 部门表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_departments (
    id              BIGSERIAL       PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    code            VARCHAR(50)     NOT NULL,
    parent_id       BIGINT          REFERENCES sys_departments(id),
    sort_order      INT             NOT NULL DEFAULT 0,
    status          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_departments_code ON sys_departments(code) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_sys_departments_parent_id ON sys_departments(parent_id);

COMMENT ON TABLE sys_departments IS '部门表';
COMMENT ON COLUMN sys_departments.name IS '部门名称';
COMMENT ON COLUMN sys_departments.code IS '部门编码';
COMMENT ON COLUMN sys_departments.parent_id IS '上级部门ID';

-- ============================================================
-- 2. 员工档案表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_employees (
    id              BIGSERIAL       PRIMARY KEY,
    employee_no     VARCHAR(50)     NOT NULL,
    name            VARCHAR(100)    NOT NULL,
    gender          VARCHAR(10),
    phone           VARCHAR(20),
    email           VARCHAR(200),
    department_id   BIGINT          REFERENCES sys_departments(id),
    position        VARCHAR(100),
    hire_date       DATE,
    resignation_date DATE,
    status          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_employees_no ON sys_employees(employee_no) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_sys_employees_department_id ON sys_employees(department_id);
CREATE INDEX IF NOT EXISTS idx_sys_employees_name ON sys_employees(name);

COMMENT ON TABLE sys_employees IS '员工档案表';
COMMENT ON COLUMN sys_employees.employee_no IS '工号';
COMMENT ON COLUMN sys_employees.name IS '姓名';
COMMENT ON COLUMN sys_employees.department_id IS '所属部门ID';
COMMENT ON COLUMN sys_employees.position IS '职位';
COMMENT ON COLUMN sys_employees.resignation_date IS '离职日期，NULL表示在职';

-- ============================================================
-- 3. 用户表（登录账号）
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_users (
    id                   BIGSERIAL       PRIMARY KEY,
    username             VARCHAR(100)    NOT NULL,
    password_hash        VARCHAR(500)    NOT NULL,
    employee_id          BIGINT          REFERENCES sys_employees(id),
    force_change_password BOOLEAN        NOT NULL DEFAULT FALSE,
    status               BOOLEAN         NOT NULL DEFAULT TRUE,
    last_login_at        TIMESTAMPTZ,
    is_deleted           BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at           TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by           BIGINT          NOT NULL DEFAULT 0,
    updated_at           TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by           BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_users_username ON sys_users(username) WHERE is_deleted = FALSE;
CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_users_employee_id ON sys_users(employee_id) WHERE is_deleted = FALSE;

COMMENT ON TABLE sys_users IS '用户表（登录账号）';
COMMENT ON COLUMN sys_users.username IS '用户名';
COMMENT ON COLUMN sys_users.password_hash IS 'BCrypt密码哈希';
COMMENT ON COLUMN sys_users.employee_id IS '关联员工ID';
COMMENT ON COLUMN sys_users.force_change_password IS '是否强制修改密码';
COMMENT ON COLUMN sys_users.last_login_at IS '最后登录时间';

-- ============================================================
-- 4. 角色表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_roles (
    id              BIGSERIAL       PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    code            VARCHAR(50)     NOT NULL,
    description     VARCHAR(500),
    status          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_roles_code ON sys_roles(code) WHERE is_deleted = FALSE;

COMMENT ON TABLE sys_roles IS '角色表';
COMMENT ON COLUMN sys_roles.name IS '角色名称';
COMMENT ON COLUMN sys_roles.code IS '角色编码';
COMMENT ON COLUMN sys_roles.description IS '角色描述';

-- ============================================================
-- 5. 用户角色关联表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_user_roles (
    id              BIGSERIAL       PRIMARY KEY,
    user_id         BIGINT          NOT NULL REFERENCES sys_users(id) ON DELETE CASCADE,
    role_id         BIGINT          NOT NULL REFERENCES sys_roles(id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_user_roles_unique ON sys_user_roles(user_id, role_id);
CREATE INDEX IF NOT EXISTS idx_sys_user_roles_role_id ON sys_user_roles(role_id);

COMMENT ON TABLE sys_user_roles IS '用户角色关联表';

-- ============================================================
-- 6. 权限表（菜单/按钮/API）
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_permissions (
    id              BIGSERIAL       PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    code            VARCHAR(100)    NOT NULL,
    type            VARCHAR(20)     NOT NULL DEFAULT 'menu',
    parent_id       BIGINT          REFERENCES sys_permissions(id),
    path            VARCHAR(500),
    icon            VARCHAR(100),
    sort_order      INT             NOT NULL DEFAULT 0,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_permissions_code ON sys_permissions(code) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_sys_permissions_parent_id ON sys_permissions(parent_id);

COMMENT ON TABLE sys_permissions IS '权限表（菜单/按钮/API）';
COMMENT ON COLUMN sys_permissions.name IS '权限名称';
COMMENT ON COLUMN sys_permissions.code IS '权限编码（如 system:user:create）';
COMMENT ON COLUMN sys_permissions.type IS '权限类型: menu(菜单)/button(按钮)/api(接口)';
COMMENT ON COLUMN sys_permissions.path IS '前端路由路径';
COMMENT ON COLUMN sys_permissions.icon IS '菜单图标';

-- ============================================================
-- 7. 角色权限关联表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_role_permissions (
    id              BIGSERIAL       PRIMARY KEY,
    role_id         BIGINT          NOT NULL REFERENCES sys_roles(id) ON DELETE CASCADE,
    permission_id   BIGINT          NOT NULL REFERENCES sys_permissions(id) ON DELETE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_role_permissions_unique ON sys_role_permissions(role_id, permission_id);
CREATE INDEX IF NOT EXISTS idx_sys_role_permissions_permission_id ON sys_role_permissions(permission_id);

COMMENT ON TABLE sys_role_permissions IS '角色权限关联表';

-- ============================================================
-- 8. 操作日志表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_operation_logs (
    id              BIGSERIAL       PRIMARY KEY,
    user_id         BIGINT,
    username        VARCHAR(100),
    operation_type  VARCHAR(20)     NOT NULL,
    module          VARCHAR(50)     NOT NULL,
    entity_type     VARCHAR(100),
    entity_id       BIGINT,
    description     TEXT,
    old_value       JSONB,
    new_value       JSONB,
    ip_address      VARCHAR(50),
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sys_operation_logs_user_id ON sys_operation_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_sys_operation_logs_module ON sys_operation_logs(module);
CREATE INDEX IF NOT EXISTS idx_sys_operation_logs_created_at ON sys_operation_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_sys_operation_logs_entity ON sys_operation_logs(entity_type, entity_id);

COMMENT ON TABLE sys_operation_logs IS '操作日志表';
COMMENT ON COLUMN sys_operation_logs.operation_type IS '操作类型: create/update/delete';
COMMENT ON COLUMN sys_operation_logs.module IS '所属模块';
COMMENT ON COLUMN sys_operation_logs.entity_type IS '操作实体类型';
COMMENT ON COLUMN sys_operation_logs.entity_id IS '操作实体ID';
COMMENT ON COLUMN sys_operation_logs.old_value IS '操作前数据(JSON)';
COMMENT ON COLUMN sys_operation_logs.new_value IS '操作后数据(JSON)';

-- ============================================================
-- 9. 字典类型表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_dict_types (
    id              BIGSERIAL       PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    code            VARCHAR(50)     NOT NULL,
    description     VARCHAR(500),
    status          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_dict_types_code ON sys_dict_types(code) WHERE is_deleted = FALSE;

COMMENT ON TABLE sys_dict_types IS '字典类型表';
COMMENT ON COLUMN sys_dict_types.name IS '字典类型名称（如：性别）';
COMMENT ON COLUMN sys_dict_types.code IS '字典类型编码（如：gender）';

-- ============================================================
-- 10. 字典项表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_dict_items (
    id              BIGSERIAL       PRIMARY KEY,
    dict_type_id    BIGINT          NOT NULL REFERENCES sys_dict_types(id) ON DELETE CASCADE,
    label           VARCHAR(100)    NOT NULL,
    value           VARCHAR(100)    NOT NULL,
    sort_order      INT             NOT NULL DEFAULT 0,
    status          BOOLEAN         NOT NULL DEFAULT TRUE,
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_sys_dict_items_dict_type_id ON sys_dict_items(dict_type_id);
CREATE INDEX IF NOT EXISTS idx_sys_dict_items_sort ON sys_dict_items(dict_type_id, sort_order);

COMMENT ON TABLE sys_dict_items IS '字典项表';
COMMENT ON COLUMN sys_dict_items.label IS '显示值';
COMMENT ON COLUMN sys_dict_items.value IS '存储值';

-- ============================================================
-- 11. 消息通知表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_messages (
    id              BIGSERIAL       PRIMARY KEY,
    title           VARCHAR(500)    NOT NULL,
    content         TEXT            NOT NULL DEFAULT '',
    sender_id       BIGINT          NOT NULL REFERENCES sys_users(id) ON DELETE CASCADE,
    sender_name     VARCHAR(100)    NOT NULL,
    receiver_id     BIGINT          NOT NULL REFERENCES sys_users(id) ON DELETE CASCADE,
    receiver_name   VARCHAR(100)    NOT NULL,
    is_read         BOOLEAN         NOT NULL DEFAULT FALSE,
    read_at         TIMESTAMPTZ,
    parent_id       BIGINT          REFERENCES sys_messages(id),
    type            VARCHAR(20)     NOT NULL DEFAULT 'personal',
    priority        VARCHAR(20)     DEFAULT 'normal',
    is_deleted      BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by      BIGINT          NOT NULL DEFAULT 0,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by      BIGINT          NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_sys_messages_sender_id ON sys_messages(sender_id);
-- M10 修复：删除冗余索引 idx_sys_messages_receiver_id（被下方 (receiver_id, is_read) 复合索引前缀覆盖）
CREATE INDEX IF NOT EXISTS idx_sys_messages_receiver_unread ON sys_messages(receiver_id, is_read) WHERE is_deleted = FALSE;
CREATE INDEX IF NOT EXISTS idx_sys_messages_parent_id ON sys_messages(parent_id);
CREATE INDEX IF NOT EXISTS idx_sys_messages_created_at ON sys_messages(created_at DESC);

COMMENT ON TABLE sys_messages IS '消息通知表';
COMMENT ON COLUMN sys_messages.title IS '消息标题';
COMMENT ON COLUMN sys_messages.content IS '消息内容';
COMMENT ON COLUMN sys_messages.sender_id IS '发送者用户ID';
COMMENT ON COLUMN sys_messages.sender_name IS '发送者用户名';
COMMENT ON COLUMN sys_messages.receiver_id IS '接收者用户ID';
COMMENT ON COLUMN sys_messages.receiver_name IS '接收者用户名';
COMMENT ON COLUMN sys_messages.is_read IS '是否已读';
COMMENT ON COLUMN sys_messages.read_at IS '阅读时间';
COMMENT ON COLUMN sys_messages.parent_id IS '回复的父消息ID';
COMMENT ON COLUMN sys_messages.type IS '消息类型: personal(个人)/system(系统)';
COMMENT ON COLUMN sys_messages.priority IS '优先级: low/normal/high/urgent';

-- ============================================================
-- 12. 仪表盘组件表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_dashboard_widgets (
    id                  BIGSERIAL       PRIMARY KEY,
    widget_key          VARCHAR(100)    NOT NULL UNIQUE,
    widget_name         VARCHAR(100)    NOT NULL,
    widget_type         VARCHAR(50)     NOT NULL,
    description         TEXT,
    icon                VARCHAR(50),
    default_config      TEXT,
    data_source_type    VARCHAR(50)     DEFAULT 'sql',
    data_source_config  TEXT,
    layout_config       TEXT            DEFAULT '{"span": 24}',
    refresh_interval    INT             DEFAULT 0,
    sort_order          INT             DEFAULT 0,
    is_active           BOOLEAN         DEFAULT TRUE,
    created_at          TIMESTAMP       DEFAULT NOW(),
    updated_at          TIMESTAMP       DEFAULT NOW()
);

COMMENT ON TABLE sys_dashboard_widgets IS '仪表盘组件表';
COMMENT ON COLUMN sys_dashboard_widgets.default_config IS '默认配置(JSON)';
COMMENT ON COLUMN sys_dashboard_widgets.data_source_type IS '数据源类型: sql/builtin/api';
COMMENT ON COLUMN sys_dashboard_widgets.data_source_config IS '数据源配置(JSON)';
COMMENT ON COLUMN sys_dashboard_widgets.layout_config IS '布局配置(JSON)，如 {"span": 24}';

-- ============================================================
-- 13. 角色仪表盘配置表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_role_dashboard_config (
    id              BIGSERIAL       PRIMARY KEY,
    role_id         BIGINT          NOT NULL REFERENCES sys_roles(id) ON DELETE CASCADE,
    widget_key      VARCHAR(100)    NOT NULL,
    is_enabled      BOOLEAN         DEFAULT TRUE,
    config          TEXT,
    sort_order      INT             DEFAULT 0,
    created_at      TIMESTAMP       DEFAULT NOW(),
    updated_at      TIMESTAMP       DEFAULT NOW(),
    UNIQUE(role_id, widget_key)
);

COMMENT ON TABLE sys_role_dashboard_config IS '角色仪表盘配置表';

-- ============================================================
-- 14. 数据权限规则表
-- ============================================================
CREATE TABLE IF NOT EXISTS sys_data_permission_rules (
    id            BIGSERIAL       PRIMARY KEY,
    role_id       BIGINT          NOT NULL REFERENCES sys_roles(id),
    module        VARCHAR(50)     NOT NULL,
    department_id BIGINT          NULL,
    data_scope    VARCHAR(20)     NOT NULL DEFAULT 'DEPARTMENT',
    is_deleted    BOOLEAN         NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    created_by    BIGINT          NOT NULL DEFAULT 0,
    updated_at    TIMESTAMPTZ     NOT NULL DEFAULT NOW(),
    updated_by    BIGINT          NOT NULL DEFAULT 0
);

-- ④b 修复：department_id 并入建表（新库建表即含列）；
-- 旧库重跑本文件时表已存在不会补列，需下方 ALTER 幂等兜底。
ALTER TABLE sys_data_permission_rules
    ADD COLUMN IF NOT EXISTS department_id BIGINT NULL;

COMMENT ON COLUMN sys_data_permission_rules.department_id IS '适用部门ID（NULL=全局规则，指定值=仅该部门用户生效；与全局规则并集）';

-- ④b 修复：唯一索引与 DataPermissionRepository.SaveAsync 的
-- ON CONFLICT (role_id, module, (COALESCE(department_id,0))) 对齐——
-- 原两列 (role_id, module) 不匹配三键 ON CONFLICT，保存会报
-- "no unique constraint matching"；且 NULL 互不相等，全局规则可重复插入，
-- 唯一约束形同虚设。COALESCE 归一为 0 后全局/部门规则均受唯一约束
-- （部门 id 从 1 起，0 不与任何真实部门冲突）。与 basedata/system_data.sql M6 定义一致。
DROP INDEX IF EXISTS idx_sys_data_permission_rules_unique;
CREATE UNIQUE INDEX IF NOT EXISTS idx_sys_data_permission_rules_unique
    ON sys_data_permission_rules(role_id, module, COALESCE(department_id, 0)) WHERE is_deleted = FALSE;

COMMENT ON TABLE sys_data_permission_rules IS '数据权限规则表';
COMMENT ON COLUMN sys_data_permission_rules.module IS '模块标识(如 attendance)';
COMMENT ON COLUMN sys_data_permission_rules.data_scope IS '数据范围: ALL=全部数据, DEPARTMENT=本部门数据';

-- ============================================================
-- 初始数据
-- ============================================================

-- 管理员角色
INSERT INTO sys_roles (id, name, code, description, created_by, updated_by)
VALUES (1, '超级管理员', 'super_admin', '系统超级管理员，拥有所有权限', 1, 1)
ON CONFLICT (id) DO NOTHING;

-- 管理员部门
INSERT INTO sys_departments (id, name, code, created_by, updated_by)
VALUES (1, '总公司', 'head_office', 1, 1)
ON CONFLICT (id) DO NOTHING;

-- 管理员员工
INSERT INTO sys_employees (id, employee_no, name, department_id, position, created_by, updated_by)
VALUES (1, 'ADMIN', '系统管理员', 1, '系统管理员', 1, 1)
ON CONFLICT (id) DO NOTHING;

-- 管理员用户（初始密码 admin123，仅用于首次登录引导）
-- 说明：force_change_password = TRUE 强制首次登录后修改密码；
--       生产部署后应立即修改，避免使用已知默认口令。
INSERT INTO sys_users (id, username, password_hash, employee_id, force_change_password, created_by, updated_by)
VALUES (1, 'admin', '$2a$11$RvHGzGOXKmEJ968isQWKSuleBGV16e.tr2iwi2.P4Md4oTaoRBtvW', 1, TRUE, 1, 1)
ON CONFLICT (id) DO NOTHING;

-- 用户角色关联（无唯一约束，用 NOT EXISTS 幂等）
INSERT INTO sys_user_roles (user_id, role_id)
SELECT 1, 1
WHERE NOT EXISTS (SELECT 1 FROM sys_user_roles WHERE user_id = 1 AND role_id = 1);

-- 默认仪表盘组件（widget_key 唯一，幂等）
INSERT INTO sys_dashboard_widgets (widget_key, widget_name, widget_type, description, icon, default_config, data_source_type, data_source_config, layout_config, sort_order) VALUES
('stat_departments', '部门统计', 'stat_card', '显示部门总数', 'OfficeBuilding', '{"color": "#409eff", "api": "/dashboard/stats/departments"}', 'builtin', '{"type": "count", "table": "sys_departments", "condition": "is_deleted = FALSE"}', '{"span": 6}', 1),
('stat_employees', '员工统计', 'stat_card', '显示员工总数', 'User', '{"color": "#67c23a", "api": "/dashboard/stats/employees"}', 'builtin', '{"type": "count", "table": "sys_employees", "condition": "is_deleted = FALSE"}', '{"span": 6}', 2),
('stat_users', '用户统计', 'stat_card', '显示用户总数', 'Avatar', '{"color": "#e6a23c", "api": "/dashboard/stats/users"}', 'builtin', '{"type": "count", "table": "sys_users", "condition": "is_deleted = FALSE"}', '{"span": 6}', 3),
('stat_roles', '角色统计', 'stat_card', '显示角色总数', 'Key', '{"color": "#f56c6c", "api": "/dashboard/stats/roles"}', 'builtin', '{"type": "count", "table": "sys_roles", "condition": "is_deleted = FALSE"}', '{"span": 6}', 4),
('stat_messages', '消息统计', 'stat_card', '显示未读消息数', 'Message', '{"color": "#909399", "api": "/dashboard/stats/unread_messages"}', 'builtin', '{"type": "unread_messages"}', '{"span": 6}', 5),
('recent_logs', '最近操作日志', 'list', '显示最近10条操作日志', 'Document', '{"limit": 10, "api": "/operation-log?pageSize=10"}', 'builtin', '{"type": "recent_logs", "limit": 10}', '{"span": 6}', 10),
('quick_actions', '快捷操作', 'quick_links', '常用功能快捷入口', 'Setting', '{"links": [{"label": "用户管理", "path": "/system/user"}, {"label": "员工管理", "path": "/system/employee"}, {"label": "部门管理", "path": "/system/department"}]}', 'builtin', '{}', '{"span": 24}', 20),
('welcome_card', '欢迎卡片', 'info_card', '显示欢迎信息和用户信息', 'Sunrise', '{}', 'builtin', '{}', '{"span": 24}', 0)
ON CONFLICT (widget_key) DO NOTHING;

-- 更新自引用
UPDATE sys_departments SET created_by = 1, updated_by = 1 WHERE id = 1;
UPDATE sys_employees SET created_by = 1, updated_by = 1 WHERE id = 1;
UPDATE sys_users SET created_by = 1, updated_by = 1 WHERE id = 1;

-- M4 修复：显式 ID 种子不推进 BIGSERIAL 序列，此处统一同步，避免首次新增撞主键
-- 序列名动态解析（兼容开发库旧名 roles_id_seq 与全新库 sys_roles_id_seq）
SELECT SETVAL(pg_get_serial_sequence('sys_roles', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_roles));
SELECT SETVAL(pg_get_serial_sequence('sys_departments', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_departments));
SELECT SETVAL(pg_get_serial_sequence('sys_employees', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_employees));
SELECT SETVAL(pg_get_serial_sequence('sys_users', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_users));
SELECT SETVAL(pg_get_serial_sequence('sys_permissions', 'id'), (SELECT COALESCE(MAX(id), 0) + 1 FROM sys_permissions));

-- ============================================================
-- 索引维护
-- ============================================================
VACUUM ANALYZE;
-- [007]
-- ============================================================
-- 007. 数据权限规则扩展：自定义目标（CUSTOM 档位）
-- 背景：数据权限档位扩展为 ALL / DEPARTMENT / DEPT_AND_CHILDREN / SELF / CUSTOM
--       CUSTOM 档需记录目标清单（部门 ID / 员工 ID / 销售员编码），
--       采用统一 target_type + target_ids(TEXT[]) 存储（Q9C 决策）。
-- 兼容性：仅新增列，旧规则（ALL/DEPARTMENT 字符串值）原样有效，零数据迁移。
-- 幂等：可重复执行。
-- ============================================================

ALTER TABLE sys_data_permission_rules
    ADD COLUMN IF NOT EXISTS target_type VARCHAR(20) NULL,
    ADD COLUMN IF NOT EXISTS target_ids  TEXT[]      NULL;

COMMENT ON COLUMN sys_data_permission_rules.target_type IS 'CUSTOM 目标类型: department=部门, employee=员工, salesperson=销售员（仅 data_scope=CUSTOM 时有效）';
COMMENT ON COLUMN sys_data_permission_rules.target_ids  IS '目标 ID/编码数组（字符串存储：部门ID/员工ID/销售员编码），仅 CUSTOM 档使用';

-- [012]
-- ============================================================
-- 012. 数据权限规则增加"适用部门"维度（方案 B）
-- 背景：employee 角色同时覆盖销售部业务员与其它部门员工，范围需按部门差异化。
-- 规则表新增 department_id（可空）：
--   NULL  = 全局规则（该角色所有用户生效）
--   具体值 = 仅该部门用户生效（与全局规则取并集）
-- 幂等：可重复执行。
-- 注：department_id 列与 COMMENT 已并入上方建表段（④b 修复），此处仅保留查询索引。
-- ============================================================

-- 部门匹配查询索引
CREATE INDEX IF NOT EXISTS idx_sys_data_permission_rules_role_module_dept
    ON sys_data_permission_rules(role_id, module, department_id) WHERE is_deleted = FALSE;

-- ========== 数据库备份（DB-BACKUP，原 039 迁移并入） ==========
CREATE TABLE IF NOT EXISTS sys_db_backups (
    id          BIGSERIAL PRIMARY KEY,
    file_name   VARCHAR(255) NOT NULL,
    file_path   VARCHAR(500) NOT NULL DEFAULT '',
    file_size   BIGINT       NOT NULL DEFAULT 0,
    status      VARCHAR(20)  NOT NULL DEFAULT 'success',  -- success / failed
    message     TEXT         NOT NULL DEFAULT '',
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    created_by  BIGINT       NOT NULL DEFAULT 0
);

CREATE INDEX IF NOT EXISTS idx_sys_db_backups_created_at ON sys_db_backups(created_at DESC);
