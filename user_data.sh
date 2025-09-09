#!/bin/bash
exec > >(tee /var/log/user-data.log|logger -t user-data -s 2>/dev/console) 2>&1
echo "Starting user data script"

# 安装nginx (跳过确认)
amazon-linux-extras install -y nginx1

# 创建自定义nginx配置
cat > /etc/nginx/conf.d/hello.conf << 'EOF'
server {
    listen 10999;
    server_name _;
    
    location / {
        return 200 'Hello World\n';
        add_header Content-Type text/plain;
    }
}
EOF

# 启动nginx
systemctl enable nginx
systemctl start nginx

echo "User data script completed"
