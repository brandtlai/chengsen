# 部署指南

## 快速部署 (Ubuntu 24.04)

### 1. 上传文件到服务器

```bash
# 方式一：使用 scp
scp -r ./chengsen root@217.142.191.105:/root/

# 方式二：使用 git (推荐)
# 先将代码推送到 GitHub，然后在服务器上:
ssh root@217.142.191.105
git clone https://github.com/YOUR_USERNAME/chengsen.git
```

### 2. 运行部署脚本

```bash
ssh root@217.142.191.105
cd /root/chengsen
sudo bash deploy.sh
```

### 3. 验证部署

```bash
# 检查服务状态
systemctl status chengsen

# 检查 Nginx
systemctl status nginx

# 访问网站
curl http://kaumi.org
```

---

## 手动部署步骤

如果自动脚本失败，可以手动执行以下步骤：

### 安装依赖

```bash
sudo apt update
sudo apt install -y python3 python3-pip python3-venv nginx
```

### 设置应用

```bash
sudo mkdir -p /opt/chengsen
sudo cp -r . /opt/chengsen/
cd /opt/chengsen

# 创建虚拟环境
sudo python3 -m venv venv
sudo /opt/chengsen/venv/bin/pip install -r requirements.txt
```

### 测试运行

```bash
cd /opt/chengsen
source venv/bin/activate
python app.py
# 访问 http://217.142.191.105:5000 测试
```

### 配置 Systemd

创建 `/etc/systemd/system/chengsen.service`:

```ini
[Unit]
Description=ChengSen Web Application
After=network.target

[Service]
User=www-data
Group=www-data
WorkingDirectory=/opt/chengsen
Environment="PATH=/opt/chengsen/venv/bin"
ExecStart=/opt/chengsen/venv/bin/gunicorn --workers 2 --bind 127.0.0.1:5000 app:app
Restart=always

[Install]
WantedBy=multi-user.target
```

启动服务：

```bash
sudo systemctl daemon-reload
sudo systemctl enable chengsen
sudo systemctl start chengsen
```

### 配置 Nginx

创建 `/etc/nginx/sites-available/chengsen`:

```nginx
server {
    listen 80;
    server_name kaumi.org www.kaumi.org;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

启用站点：

```bash
sudo ln -sf /etc/nginx/sites-available/chengsen /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx
```

### 配置 SSL

```bash
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d kaumi.org -d www.kaumi.org
```

---

## 更新内容

修改 `README.md` 后：

```bash
ssh root@217.142.191.105
cd /opt/chengsen
# 如果使用 git:
git pull
# 或手动上传新的 README.md

sudo systemctl restart chengsen
```

---

## 常见问题

### 服务无法启动

```bash
# 查看详细日志
journalctl -u chengsen -n 50
```

### Nginx 配置错误

```bash
sudo nginx -t
```

### 端口被占用

```bash
sudo lsof -i :5000
sudo lsof -i :80
```

