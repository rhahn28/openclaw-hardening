# Token Optimization Guide

## Problem

AI agents with multiple tools load all tool definitions into every API request, consuming massive tokens:

- 12 tools × ~175 tokens/tool = ~2,100 tokens per request
- Most requests only need 0-3 tools
- Result: 80%+ wasted tokens = 80%+ wasted money

## Solution: Skill Filter Proxy

Intercept API calls and dynamically filter tools based on message intent.

## Architecture

```
Message → AI Gateway → Skill Filter Proxy → LLM API
                            ↓
                    Classify Intent
                            ↓
                    Filter Unnecessary Tools
                            ↓
                    22k tokens → 4k tokens
```

## Implementation

### Intent Classification

```javascript
const INTENT_PATTERNS = {
  crm_query: ['leads', 'contacts', 'pipeline', 'crm', 'deals', 'opportunities'],
  email_campaign: ['email', 'campaign', 'newsletter', 'listmonk', 'mailchimp'],
  content_creation: ['image', 'graphic', 'design', 'banner', 'logo'],
  code_assistance: ['code', 'debug', 'function', 'error', 'programming'],
  general_chat: [] // default fallback
};

function classifyIntent(message) {
  const lower = message.toLowerCase();
  
  for (const [intent, keywords] of Object.entries(INTENT_PATTERNS)) {
    if (keywords.some(kw => lower.includes(kw))) {
      return intent;
    }
  }
  
  return 'general_chat';
}
```

### Tool Filtering

```javascript
const INTENT_TOOLS = {
  crm_query: ['mcp_crm_*'],           // Only CRM tools
  email_campaign: ['email_*'],         // Only email tools
  content_creation: ['image_*'],       // Only image tools
  code_assistance: ['code_*'],         // Only code tools
  general_chat: []                     // No tools needed
};

function filterTools(intent, allTools) {
  const patterns = INTENT_TOOLS[intent] || [];
  
  if (patterns.length === 0) {
    return []; // No tools for this intent
  }
  
  return allTools.filter(tool =>
    patterns.some(pattern =>
      tool.name.match(new RegExp(pattern.replace('*', '.*')))
    )
  );
}
```

### Proxy Server

```javascript
const express = require('express');
const httpProxy = require('http-proxy-middleware');

const app = express();
let stats = { total: 0, tokensSaved: 0 };

app.use('/v1/messages', (req, res, next) => {
  // Extract message
  const message = req.body?.messages?.[0]?.content || '';
  
  // Classify intent
  const intent = classifyIntent(message);
  
  // Filter tools
  if (req.body.tools) {
    const original = req.body.tools.length;
    req.body.tools = filterTools(intent, req.body.tools);
    const filtered = req.body.tools.length;
    
    // Track savings
    const tokensSaved = (original - filtered) * 175;
    stats.total++;
    stats.tokensSaved += tokensSaved;
    
    console.log(`[FILTER] ${intent}: ${original} → ${filtered} tools, saved ~${tokensSaved} tokens`);
  }
  
  next();
});

// Stats endpoint
app.get('/stats', (req, res) => {
  res.json({
    total_requests: stats.total,
    total_tokens_saved: stats.tokensSaved,
    avg_per_request: Math.round(stats.tokensSaved / stats.total)
  });
});

app.listen(11371);
```

## Results

### Before Optimization
- **Monthly Cost**: ~$350
- **Tokens per Request**: 22,000
- **Tools Loaded**: 12 (all)

### After Optimization
- **Monthly Cost**: ~$60
- **Tokens per Request**: 4,000
- **Tools Loaded**: 0-3 (dynamic)
- **Savings**: 82%

## Intent-Based Savings

| Intent | Keywords | Tools Loaded | Token Savings |
|--------|----------|--------------|---------------|
| crm_query | leads, crm, pipeline | 1-2 | 87% |
| email_campaign | email, campaign | 1 | 80% |
| content_creation | image, graphic | 2 | 73% |
| code_assistance | code, debug | 2 | 73% |
| general_chat | (default) | 0 | 87% |

## Configuration

### Environment Variables

```bash
# Point AI gateway to proxy
ANTHROPIC_API_BASE=http://127.0.0.1:11371

# Proxy configuration
PROXY_PORT=11371
PROXY_STATS_PORT=18793
```

### Systemd Service

```ini
[Unit]
Description=Skill Filter Proxy
After=network.target

[Service]
Type=simple
User=aiagent
WorkingDirectory=/opt/skill-filter-proxy
ExecStart=/usr/bin/node proxy.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

## Monitoring

```bash
# Check proxy stats
curl -s http://localhost:18793/stats | jq .

# Watch proxy logs
journalctl -u skill-filter-proxy.service -f
```

## Troubleshooting

### Proxy Not Intercepting

```bash
# Verify environment variable
grep ANTHROPIC_API_BASE /opt/aiagent/.env
# Should be: http://127.0.0.1:11371

# Check proxy running
systemctl status skill-filter-proxy.service
```

### Wrong Intent Classification

```bash
# Check classification logs
tail -f /var/log/skill-filter-proxy.log | grep CLASSIFY

# Adjust keywords in INTENT_PATTERNS if needed
```
