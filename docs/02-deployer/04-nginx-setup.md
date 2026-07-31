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

## 部署脚本

使用 `scripts/deploy-lxc132.ps1` 自动部署前端到 Nginx 服务器。
