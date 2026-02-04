# Disaster Recovery Runbook

## Recovery Objectives

- **RTO (Recovery Time)**: 4 hours
- **RPO (Recovery Point)**: 24 hours

---

## Scenario 1: Complete Server Failure

**Detection**: Service unreachable >30 minutes

**Recovery Steps**:

1. Create new server from backup/snapshot
2. Restore configuration:
   ```bash
   tar -xzf config-backup-YYYY-MM-DD.tar.gz -C /
   ```
3. Fetch secrets from cloud secrets manager:
   ```bash
   /opt/aiagent/scripts/fetch-secrets.sh
   ```
4. Start services:
   ```bash
   systemctl start security-filter skill-filter-proxy aiagent
   ```
5. Verify connectivity via VPN
6. Test all integrations

**Estimated Time**: 2-3 hours

---

## Scenario 2: Database Failure

**Detection**: Database connection errors

**Recovery Steps**:

1. Check database server status
2. If down, restart database:
   ```bash
   sudo systemctl restart postgresql
   # or
   docker-compose restart db
   ```
3. Verify connectivity from application
4. Check application logs

**Estimated Time**: 30 minutes

---

## Scenario 3: Secrets Manager Access Lost

**Detection**: Service fails to start, secrets fetch errors

**Recovery Steps**:

1. Verify cloud CLI credentials:
   ```bash
   aws sts get-caller-identity
   # or
   gcloud auth list
   ```
2. If expired, update credentials
3. Manually fetch secrets if needed
4. Restart service

**Estimated Time**: 15 minutes

---

## Scenario 4: Bot Token Compromise

**Detection**: Unauthorized messages, unusual activity

**Recovery Steps**:

1. **IMMEDIATELY** revoke tokens:
   - Telegram: @BotFather → /revoke
   - Slack: api.slack.com → Revoke tokens
   - Discord: Developer portal → Regenerate
2. Generate new tokens
3. Update secrets manager:
   ```bash
   aws secretsmanager update-secret \
     --secret-id production/aiagent/bot-tokens \
     --secret-string '{"telegram":"NEW_TOKEN","slack":"NEW_TOKEN"}'
   ```
4. Fetch and restart:
   ```bash
   /opt/aiagent/scripts/fetch-secrets.sh
   systemctl restart aiagent.service
   ```
5. Review logs for unauthorized activity
6. Notify affected users if PII exposed

**Estimated Time**: 1 hour

---

## Scenario 5: LLM API Key Compromise

**Detection**: Unusual API usage, unauthorized billing

**Recovery Steps**:

1. **IMMEDIATELY** revoke API key in provider console
2. Generate new API key
3. Update secrets manager
4. Restart service
5. Review billing for unauthorized usage
6. File incident report with provider

**Estimated Time**: 30 minutes

---

## Scenario 6: VPN Disconnected

**Detection**: Cannot access server remotely

**Recovery Steps**:

1. If you have console access (e.g., DigitalOcean console):
   ```bash
   tailscale status
   tailscale up
   ```
2. If no console access, use cloud provider's web console
3. Check VPN service status:
   ```bash
   systemctl status tailscaled
   ```

**Estimated Time**: 5-15 minutes

---

## Backup Procedures

### Daily Automated Backup

```bash
#!/bin/bash
# /opt/aiagent/scripts/backup.sh

BACKUP_DIR="/opt/aiagent/backups"
DATE=$(date +%Y%m%d)

# Create backup
tar -czf "$BACKUP_DIR/config-$DATE.tar.gz" \
  /opt/aiagent/config \
  /opt/security-filter \
  /opt/skill-filter-proxy

# Upload to cloud storage
aws s3 cp "$BACKUP_DIR/config-$DATE.tar.gz" s3://your-backup-bucket/

# Retain only 7 days locally
find "$BACKUP_DIR" -name "config-*.tar.gz" -mtime +7 -delete

echo "Backup completed: $DATE"
```

### Cron Schedule

```bash
# Run daily at 2 AM
0 2 * * * /opt/aiagent/scripts/backup.sh >> /var/log/backup.log 2>&1
```

---

## Post-Recovery Checklist

- [ ] Secrets fetched from cloud manager
- [ ] Environment file contains valid credentials
- [ ] All services running (aiagent, security-filter, skill-filter-proxy)
- [ ] VPN accessible
- [ ] Bot responding (Telegram/Slack/Discord)
- [ ] Database/CRM connected
- [ ] No errors in logs
- [ ] Test message sent and received
- [ ] Incident documented

---

## Incident Response Template

```markdown
## Incident Report

**Date**: YYYY-MM-DD HH:MM
**Duration**: X hours
**Severity**: Critical/High/Medium/Low
**Type**: [Server Failure/Security Breach/API Outage/etc.]

### Timeline
- HH:MM - Issue detected
- HH:MM - Response initiated
- HH:MM - Root cause identified
- HH:MM - Service restored

### Root Cause
[Description of what caused the incident]

### Impact
- Users affected: X
- Data exposure: Yes/No
- Financial impact: $X

### Resolution
[Steps taken to resolve]

### Prevention
[Changes to prevent recurrence]
```
