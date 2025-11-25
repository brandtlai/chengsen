#!/bin/bash
# ChengSen 部署脚本 - Ubuntu 24.04
# 用法: sudo bash deploy.sh

set -e

echo "🚀 开始部署 ChengSen..."

# 颜色
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

# 变量
APP_DIR="/opt/chengsen"
APP_USER="www-data"
DOMAIN="kaumi.org"

# 1. 安装依赖
echo -e "${BLUE}[1/6] 安装系统依赖...${NC}"
apt update
apt install -y python3 python3-pip python3-venv nginx certbot python3-certbot-nginx

# 2. 创建应用目录
echo -e "${BLUE}[2/6] 设置应用目录...${NC}"
mkdir -p $APP_DIR
cp -r . $APP_DIR/
chown -R $APP_USER:$APP_USER $APP_DIR

# 3. 创建虚拟环境并安装依赖
echo -e "${BLUE}[3/6] 安装 Python 依赖...${NC}"
cd $APP_DIR
python3 -m venv venv
source venv/bin/activate
pip install --upgrade pip
pip install -r requirements.txt
deactivate

# 4. 创建 systemd 服务
echo -e "${BLUE}[4/6] 配置 systemd 服务...${NC}"
cat > /etc/systemd/system/chengsen.service << 'EOF'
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
RestartSec=3

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable chengsen
systemctl start chengsen

# 5. 配置 Nginx
echo -e "${BLUE}[5/6] 配置 Nginx...${NC}"
cat > /etc/nginx/sites-available/chengsen << EOF
server {
    listen 80;
    server_name $DOMAIN www.$DOMAIN;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }

    location /static {
        alias /opt/chengsen/static;
        expires 30d;
    }
}
EOF

ln -sf /etc/nginx/sites-available/chengsen /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx

# 6. 配置 SSL (Let's Encrypt)
echo -e "${BLUE}[6/6] 配置 SSL 证书...${NC}"
certbot --nginx -d $DOMAIN -d www.$DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN --redirect || {
    echo "⚠️  SSL 证书配置失败，请稍后手动运行: certbot --nginx -d $DOMAIN"
}

echo ""
echo -e "${GREEN}✅ 部署完成!${NC}"
echo ""
echo "访问地址: https://$DOMAIN"
echo ""
echo "常用命令:"
echo "  查看状态: systemctl status chengsen"
echo "  查看日志: journalctl -u chengsen -f"
echo "  重启服务: systemctl restart chengsen"
echo "  更新内容后重启: cd $APP_DIR && git pull && systemctl restart chengsen"

