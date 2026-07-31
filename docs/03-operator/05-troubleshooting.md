# 常见故障诊断

> 属于：03-operator | 类型：evergreen | 最后更新：2026-07-02

---

## 服务无法启动

**现象：** `systemctl start eams-api` 失败

**排查步骤：**
1. 查看错误日志：`journalctl -u eams-api -n 50 --no-pager`
2. 确认 .NET 版本：`dotnet --version`（需要 8.0+）
3. 确认 `appsettings.json` 配置完整
4. 检查端口 5106 是否被占用：`ss -tlnp | grep 5106`

## 数据库连接失败

**现象：** API 日志显示数据库连接错误

**排查步骤：**
1. 确认 PostgreSQL 运行：`systemctl status postgresql`
2. 测试连接：`psql -h localhost -U postgres -d eams2026` 输入密码
3. 检查连接字符串中的主机/端口/用户名/密码
4. 检查防火墙：`iptables -L -n | grep 5432`

## 前端页面空白

**现象：** 能访问但页面空白或 404

**排查步骤：**
1. 检查 Nginx 配置中 `try_files` 是否包含 `$uri/ /index.html`
2. 确认前端文件部署位置正确
3. 浏览器 F12 → Console 查看错误

## 考勤导入失败

**现象：** HWATT 打卡数据无法导入

**排查步骤：**
1. 检查 HWATT 数据库连接配置
2. 测试直接连接 HWATT 数据库
3. 检查 SignalR 连接状态

## 单据修改失败

**现象：** 修改客户/日期失败

**排查步骤：**
1. 确认单据未审核
2. 确认客户编码在 U8 ERP 中存在
3. 检查 U8 ERP 数据源连接配置
