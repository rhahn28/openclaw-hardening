#!/bin/bash
# deploy.sh - Complete deployment script for AI agent security hardening
# Run as root on a fresh Ubuntu 22.04 server

set -e

echo "=========================================="
echo "AI Agent Security Hardening Deployment"
echo "=========================================="

# Check if running as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root"
  exit 1
fi

# ===========================================
# 1. System Updates
# ===========================================
echo "[1/8] Updating system..."
apt-get update && apt-get upgrade -y
apt-get install -y curl wget git jq ufw fail2ban nodejs npm

# ===========================================
# 2. Create Service User
# ===========================================
echo "[2/8] Creating service user..."
useradd -r -s /bin/false -d /opt/aiagent -m aiagent || true

# ===========================================
# 3. Install Tailscale VPN
# ===========================================
echo "[3/8] Installing Tailscale..."
curl -fsSL https://tailscale.com/install.sh | sh

echo "Run 'tailscale up --hostname=your-server-name' to connect"
echo "Then run 'tailscale serve https / http://127.0.0.1:18789'"

# ===========================================
# 4. Configure UFW Firewall
# ===========================================
echo "[4/8] Configuring firewall..."
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 41641/udp comment 'Tailscale'
ufw allow from 100.0.0.0/8 to any port 22 proto tcp comment 'SSH from VPN'
ufw deny 22/tcp
ufw --force enable

# ===========================================
# 5. Configure Fail2Ban
# ===========================================
echo "[5/8] Configuring fail2ban..."
cat > /etc/fail2ban/jail.d/ssh.conf << 'EOF'
[sshd]
enabled = true
port = ssh
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600
findtime = 600
EOF

systemctl enable fail2ban
systemctl restart fail2ban

# ===========================================
# 6. Kernel Hardening
# ===========================================
echo "[6/8] Applying kernel hardening..."
cat > /etc/sysctl.d/99-security.conf << 'EOF'
net.ipv4.ip_forward = 0
net.ipv4.tcp_syncookies = 1
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.log_martians = 1
EOF

sysctl -p /etc/sysctl.d/99-security.conf

# ===========================================
# 7. Create Directory Structure
# ===========================================
echo "[7/8] Creating directory structure..."
mkdir -p /opt/aiagent/{config,data,logs,scripts}
mkdir -p /opt/security-filter
mkdir -p /opt/skill-filter-proxy
mkdir -p /var/log/aiagent

chown -R aiagent:aiagent /opt/aiagent
chown -R aiagent:aiagent /var/log/aiagent

# ===========================================
# 8. Create Systemd Services
# ===========================================
echo "[8/8] Creating systemd services..."

# AI Agent Service
cat > /etc/systemd/system/aiagent.service << 'EOF'
[Unit]
Description=AI Agent Service
After=network.target

[Service]
Type=simple
User=aiagent
Group=aiagent
WorkingDirectory=/opt/aiagent
EnvironmentFile=/opt/aiagent/.env
ExecStart=/usr/bin/node /opt/aiagent/index.js
Restart=always
RestartSec=10
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
ReadWritePaths=/opt/aiagent/data /var/log/aiagent

[Install]
WantedBy=multi-user.target
EOF

# Security Filter Service
cat > /etc/systemd/system/security-filter.service << 'EOF'
[Unit]
Description=Security Filter Service
After=network.target
Before=aiagent.service

[Service]
Type=simple
User=aiagent
Group=aiagent
WorkingDirectory=/opt/security-filter
ExecStart=/usr/bin/node /opt/security-filter/index.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Skill Filter Proxy Service
cat > /etc/systemd/system/skill-filter-proxy.service << 'EOF'
[Unit]
Description=Skill Filter Proxy Service
After=network.target
Before=aiagent.service

[Service]
Type=simple
User=aiagent
Group=aiagent
WorkingDirectory=/opt/skill-filter-proxy
ExecStart=/usr/bin/node /opt/skill-filter-proxy/proxy.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload

echo ""
echo "=========================================="
echo "Deployment Complete!"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Connect Tailscale: tailscale up --hostname=your-server-name"
echo "2. Copy your application code to /opt/aiagent/"
echo "3. Copy .env file to /opt/aiagent/.env"
echo "4. Deploy security filter to /opt/security-filter/"
echo "5. Deploy skill filter proxy to /opt/skill-filter-proxy/"
echo "6. Start services: systemctl start security-filter skill-filter-proxy aiagent"
echo "7. Enable services: systemctl enable security-filter skill-filter-proxy aiagent"
echo ""
echo "Check status with: ./scripts/health-check.sh"
