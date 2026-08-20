# Nginx 配置

> 属于：02-deployer | 类型：evergreen | 最后更新：2026-07-02

---

## 反向代理配置

```nginx
server {
    listen 8266;
    server_name _;

    # 前端静态文件
    root /var/www/eams/web;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    # API 反向代理 → lxc131:5106
    location /api/ {
        proxy_pass http://192.168.101.31:5106;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # SignalR WebSocket 支持（考勤导入进度）
    location /hubs/ {
        proxy_pass http://192.168.101.31:5106;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_read_timeout 86400;
    }
}
```

## 政采订单静态站（sdzcOrder）

政采订单静态站 `web-static/sdzcOrder/` 由 **EAMS API 的 GovtPortalController** 提供：
- **入口 `/gpo`**：地址不含 `/sdzc`，需登录 EAMS（JWT Header 或 `eams_token` Cookie）后访问
- **兼容前缀 `/sdzc/`**：静态站 `index.html` 内部资源引用为绝对路径 `/sdzc/sdzc_files/...`，
  为不改动打包产物保留此前缀（同样受登录保护）

静态文件部署在 **API 服务器**（lxc131）的 `/var/www/eams/api/wwwroot/gpo`，Nginx 把
`/gpo/`、`/sdzc/` 反代到 API：

```nginx
# /etc/nginx/conf.d/sdzc-gpo.conf（内容与 deploy-lxc132.ps1 内嵌模板一致）
location /gpo/ {
    proxy_pass http://192.168.101.31:5106;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
}
location /sdzc/ {
    proxy_pass http://192.168.101.31:5106;
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    proxy_set_header X-Forwarded-Proto $scheme;
}
```

> **GPO-反代 修复（2026-08-17）**：`/gpo/`、`/sdzc/` 反代已**并入 `scripts/deploy-lxc132.ps1` 的 Nginx 配置模板**——
> 每次部署前端（lxc132）都会自动生成这两段反代并 `nginx -t` 校验后 reload，**不再依赖单独的
> `sdzc-gpo.conf`**（此前由 `deploy-sdzc.ps1 -ConfigureNginx` 生成，前端部署覆盖 eams2026.conf 后
> 易被遗漏，导致 `/gpo` 返回 404、政采页面空白）。
> 单独场景仍可用 `deploy-sdzc.ps1 -ConfigureNginx`（如不重新部署前端、仅补反代时）。

> 旧方式（`/sdzc/` alias 直连静态目录）已废弃：无鉴权，且与 API 提供方式冲突。

部署命令：

```powershell
.\scripts\deploy-sdzc.ps1 -SshKey C:\Users\Administrator\.ssh\id_rsa          # 仅部署静态站到 API 服务器（lxc131 wwwroot/gpo）
.\scripts\deploy-lxc132.ps1                                                   # 部署前端（lxc132）——自动生成 /gpo /sdzc 反代并 reload
.\scripts\deploy-sdzc.ps1 -ConfigureNginx                                     # 可选：不重新部署前端时单独生成/补反代
.\scripts\deploy-production.ps1 -Sdzc                                         # 跟随一键部署（EAMS + sdzc + Nginx 反代）
```

## 部署脚本

使用 `scripts/deploy-lxc132.ps1` 自动部署前端到 Nginx 服务器。
