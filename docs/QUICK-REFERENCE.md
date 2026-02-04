# Quick Reference Card

## Service Management

```bash
# Check all services
systemctl status aiagent security-filter skill-filter-proxy --no-pager

# Restart services
systemctl restart aiagent.service
systemctl restart security-filter.service

# View logs
journalctl -u aiagent.service -f
```

## Security Monitoring

```bash
# Recent security blocks
tail -20 /var/log/aiagent/security.log | grep BLOCKED

# Block count today
grep "$(date +%Y-%m-%d)" /var/log/aiagent/security.log | grep BLOCKED | wc -l

# Fail2ban status
fail2ban-client status sshd
```

## Token Usage

```bash
# Check proxy stats
curl -s http://localhost:18793/stats | jq .
```

## Firewall

```bash
# Check status
ufw status numbered

# Temporarily allow IP
ufw allow from 1.2.3.4 to any port 22 proto tcp comment 'Temp access'

# Remove rule
ufw delete [rule-number]
```

## VPN

```bash
# Check status
tailscale status

# Reconnect
tailscale up
```

## Backup

```bash
# Create backup
tar -czf backup-$(date +%Y%m%d).tar.gz \
  /opt/aiagent/config \
  /opt/security-filter \
  /opt/skill-filter-proxy

# Restore
tar -xzf backup-YYYYMMDD.tar.gz -C /
```

## Emergency: Rotate Secrets

```bash
# 1. Revoke compromised credentials in provider console
# 2. Generate new credentials
# 3. Update secrets manager
aws secretsmanager update-secret \
  --secret-id production/aiagent/credentials \
  --secret-string '{"api_key":"NEW_KEY"}'

# 4. Fetch and restart
/opt/aiagent/scripts/fetch-secrets.sh
systemctl restart aiagent.service
```

## Health Check

```bash
./scripts/health-check.sh
```
