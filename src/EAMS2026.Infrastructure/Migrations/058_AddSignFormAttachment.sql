-- ============================================
-- 058_AddSignFormAttachment.sql
-- 签呈审批附件表 — 存储审批结果图片/PDF
-- ============================================

CREATE TABLE IF NOT EXISTS oa_sign_form_attachment (
    id BIGSERIAL PRIMARY KEY,
    sign_form_id BIGINT NOT NULL REFERENCES oa_sign_form(id) ON DELETE CASCADE,
    file_name VARCHAR(200) NOT NULL,
    file_type VARCHAR(100) NOT NULL DEFAULT '',
    file_size INT NOT NULL DEFAULT 0,
    file_data BYTEA NOT NULL,
    uploaded_by BIGINT NOT NULL DEFAULT 0,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE  oa_sign_form_attachment              IS '签呈审批附件表';
COMMENT ON COLUMN oa_sign_form_attachment.sign_form_id IS '签呈ID';
COMMENT ON COLUMN oa_sign_form_attachment.file_name    IS '原始文件名';
COMMENT ON COLUMN oa_sign_form_attachment.file_type    IS 'MIME类型';
COMMENT ON COLUMN oa_sign_form_attachment.file_size    IS '文件大小(字节)';
COMMENT ON COLUMN oa_sign_form_attachment.file_data    IS '文件二进制数据';
COMMENT ON COLUMN oa_sign_form_attachment.uploaded_by  IS '上传人ID';

CREATE INDEX IF NOT EXISTS idx_oa_attachment_sign_form_id ON oa_sign_form_attachment(sign_form_id);
