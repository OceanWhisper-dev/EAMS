-- ============================================================
-- PDF 工具箱（XCPDF）菜单与权限种子数据
-- 幂等：按 code 判存，重跑即收敛（升级文档约定：新增菜单对旧版无害）
-- 菜单：/system/pdf-tool（前端 componentMap 映射 PdfTool.vue）
-- 权限码：pdf-tool（菜单级）、pdf-tool:manage（管理按钮级）
-- owner 保持 eams_user
-- ============================================================

-- 菜单级：PDF 工具箱页面（挂系统管理下，parent 取"系统管理"菜单，按 code 定位）
INSERT INTO sys_permissions (name, code, type, parent_id, path, icon, sort_order)
SELECT 'PDF 工具箱', 'pdf-tool', 'menu',
       (SELECT id FROM sys_permissions WHERE code = 'system' AND type = 'menu' LIMIT 1),
       '/system/pdf-tool', 'Document', 99
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'pdf-tool');

-- 管理级按钮权限（升级/上传/切换/删除版本）
INSERT INTO sys_permissions (name, code, type, parent_id, sort_order)
SELECT 'PDF 工具箱管理', 'pdf-tool:manage', 'button',
       (SELECT id FROM sys_permissions WHERE code = 'pdf-tool' AND type = 'menu' LIMIT 1), 1
WHERE NOT EXISTS (SELECT 1 FROM sys_permissions WHERE code = 'pdf-tool:manage');

-- 对象 owner 归一（与项目约定一致）
ALTER TABLE sys_permissions OWNER TO eams_user;
