#!/bin/bash
# health-check.sh - Check health of all AI agent services

echo "=========================================="
echo "AI Agent Health Check"
echo "Date: $(date)"
echo "=========================================="
echo ""

# ===========================================
# Service Status
# ===========================================
echo "=== Service Status ==="

check_service() {
  if systemctl is-active --quiet "$1"; then
    echo "✅ $1: Running"
    return 0
  else
    echo "❌ $1: DOWN"
    return 1
  fi
}

check_service aiagent.service
check_service security-filter.service
check_service skill-filter-proxy.service
check_service fail2ban.service

echo ""

# ===========================================
# VPN Status
# ===========================================
echo "=== VPN Status ==="
if command -v tailscale &> /dev/null; then
  if tailscale status &> /dev/null; then
    echo "✅ Tailscale: Connected"
    tailscale status | head -3
  else
    echo "❌ Tailscale: Disconnected"
  fi
else
  echo "⚠️  Tailscale: Not installed"
fi

echo ""

# ===========================================
# Firewall Status
# ===========================================
echo "=== Firewall Status ==="
if ufw status | grep -q "Status: active"; then
  echo "✅ UFW: Active"
  ufw status | grep -E "^\[|ALLOW|DENY" | head -5
else
  echo "❌ UFW: Inactive"
fi

echo ""

# ===========================================
# Security Stats
# ===========================================
echo "=== Security Stats (Today) ==="
if [ -f /var/log/aiagent/security.log ]; then
  BLOCKS=$(grep "$(date +%Y-%m-%d)" /var/log/aiagent/security.log 2>/dev/null | grep -c BLOCKED || echo 0)
  ALLOWED=$(grep "$(date +%Y-%m-%d)" /var/log/aiagent/security.log 2>/dev/null | grep -c ALLOWED || echo 0)
  echo "Blocked: $BLOCKS"
  echo "Allowed: $ALLOWED"
else
  echo "No security log found"
fi

echo ""

# ===========================================
# Token Optimization Stats
# ===========================================
echo "=== Token Optimization ==="
if curl -s http://localhost:18793/stats &> /dev/null; then
  curl -s http://localhost:18793/stats | jq -r '"Total Requests: \(.total_requests)", "Tokens Saved: \(.total_tokens_saved)", "Avg Saved/Request: \(.avg_per_request // 0)"'
else
  echo "Skill filter proxy stats unavailable"
fi

echo ""

# ===========================================
# Fail2Ban Status
# ===========================================
echo "=== Fail2Ban Status ==="
if systemctl is-active --quiet fail2ban; then
  BANNED=$(fail2ban-client status sshd 2>/dev/null | grep "Currently banned" | awk '{print $NF}')
  echo "Currently banned IPs: ${BANNED:-0}"
else
  echo "Fail2ban not running"
fi

echo ""

# ===========================================
# Disk Usage
# ===========================================
echo "=== Disk Usage ==="
df -h / | tail -1 | awk '{print "Used: " $3 " / " $2 " (" $5 ")"}'

echo ""

# ===========================================
# Memory Usage
# ===========================================
echo "=== Memory Usage ==="
free -h | grep Mem | awk '{print "Used: " $3 " / " $2}'

echo ""
echo "=========================================="
echo "Health check complete"
echo "=========================================="
