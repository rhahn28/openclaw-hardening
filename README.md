<p align="center">
  <img src="assets/moltbot-logo.png" alt="Moltbot - OpenClaw Lobster Mascot" width="120" />
</p>

# 🦞 OpenClaw Security Hardening Guide

A comprehensive security implementation guide for hardening AI agent deployments on cloud infrastructure.

> Powered by [OpenClaw](https://openclaw.ai) - Your personal AI assistant, the lobster way! 🦞

## Overview

This guide provides a complete security framework for deploying AI agents (like OpenClaw/Claude-based systems) with enterprise-grade protection against:

- Prompt injection attacks
- Command injection
- Credential theft
- Unauthorized access
- API abuse and cost overruns

## Security Rating: 8.5/10

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│  Layer 7: Monitoring & Logging (audit trails, alerts)      │
├─────────────────────────────────────────────────────────────┤
│  Layer 6: Secrets Management (cloud secrets manager)       │
├─────────────────────────────────────────────────────────────┤
│  Layer 5: Service Isolation (non-root, sandboxing)         │
├─────────────────────────────────────────────────────────────┤
│  Layer 4: Rate Limiting (proxy middleware, API quotas)     │
├─────────────────────────────────────────────────────────────┤
│  Layer 3: Dual-LLM Security (prompt injection protection)  │
├─────────────────────────────────────────────────────────────┤
│  Layer 2: SSH Hardening (key-only, fail2ban)               │
├─────────────────────────────────────────────────────────────┤
│  Layer 1: Network Security (VPN, firewall)                 │
└─────────────────────────────────────────────────────────────┘
```

## Features

- **7-Layer Security Model** - Defense in depth approach
- **Dual-LLM Security Filter** - Pattern-based + AI prompt injection detection
- **Skill Filter Proxy** - 82% token cost reduction through intelligent tool filtering
- **VPN-Only Access** - No public SSH exposure
- **Automated Secrets Rotation** - Cloud-based credential management
- **Comprehensive Logging** - Full audit trail for compliance

## Quick Start

1. Clone this repository
2. Copy `config/env.example` to `.env` and fill in your values
3. Run the deployment script: `./scripts/deploy.sh`
4. Verify with: `./scripts/health-check.sh`

## Documentation

- [Full Implementation Guide](docs/IMPLEMENTATION-GUIDE.md)
- [Quick Reference](docs/QUICK-REFERENCE.md)
- [Dual-LLM Security](docs/DUAL-LLM-SECURITY.md)
- [Token Optimization](docs/TOKEN-OPTIMIZATION.md)
- [Disaster Recovery](docs/DISASTER-RECOVERY.md)

## Cost Savings

| Metric | Before | After | Savings |
|--------|--------|-------|---------|
| Monthly API Cost | ~$350 | ~$60 | 82% |
| Tokens per Request | 22,000 | 4,000 | 82% |
| Tools Loaded | 12 | 0-3 | Dynamic |

## Requirements

- Ubuntu 22.04 LTS (or similar)
- Node.js 18+
- Tailscale (or similar VPN)
- Cloud provider account (DigitalOcean, AWS, etc.)
- Anthropic API key

## License

MIT License - See [LICENSE](LICENSE)

## Contributing

Contributions welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) first.

## Security

If you discover a security vulnerability, please email security@example.com instead of opening a public issue.

## Disclaimer

This guide is provided as-is. Always review and adapt security configurations for your specific requirements. No warranty is provided.
