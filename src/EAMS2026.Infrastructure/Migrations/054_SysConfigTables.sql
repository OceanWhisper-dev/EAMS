-- ============================================
-- 054_SysConfigTables.sql
-- 系统配置表 — 键值对存储系统级设置
-- ============================================

CREATE TABLE IF NOT EXISTS sys_config (
    id          BIGSERIAL       PRIMARY KEY,
    config_key  VARCHAR(100)    NOT NULL UNIQUE,
    config_value TEXT           NOT NULL DEFAULT '',
    description VARCHAR(500)    NOT NULL DEFAULT '',
    updated_by  BIGINT,
    updated_at  TIMESTAMPTZ     NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  sys_config              IS '系统配置表';
COMMENT ON COLUMN sys_config.config_key   IS '配置键';
COMMENT ON COLUMN sys_config.config_value IS '配置值';
COMMENT ON COLUMN sys_config.description  IS '配置说明';

-- ============================================
-- 签呈默认值配置种子数据
-- ============================================
INSERT INTO sys_config (config_key, config_value, description) VALUES
    ('sign_default_address', '济南市历城区', '签呈默认地址（Add字段）'),
    ('sign_default_fax', '0531-88639863', '签呈默认传真（Fax字段）'),
    ('sign_default_tel', '0531-88639870', '签呈默认电话（Tel字段）')
ON CONFLICT (config_key) DO NOTHING;
