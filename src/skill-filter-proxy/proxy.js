#!/usr/bin/env node
/**
 * Skill Filter Proxy
 * 
 * Intercepts LLM API calls and filters tools based on message intent
 * to reduce token usage by ~82%
 */

const http = require('http');
const https = require('https');
const url = require('url');

// ===========================================
// Configuration
// ===========================================
const CONFIG = {
  proxyPort: parseInt(process.env.PROXY_PORT) || 11371,
  statsPort: parseInt(process.env.PROXY_STATS_PORT) || 18793,
  anthropicHost: 'api.anthropic.com',
  anthropicPort: 443,
};

// ===========================================
// Intent Classification
// ===========================================
const INTENT_PATTERNS = {
  crm_query: [
    'leads', 'contacts', 'pipeline', 'crm', 'deals', 'opportunities',
    'accounts', 'customers', 'prospects', 'sales data', 'conversion'
  ],
  email_campaign: [
    'email', 'campaign', 'newsletter', 'listmonk', 'mailchimp',
    'sendgrid', 'marketing email', 'drip', 'sequence'
  ],
  content_creation: [
    'image', 'graphic', 'design', 'banner', 'logo', 'visual',
    'infographic', 'photo', 'picture', 'artwork'
  ],
  code_assistance: [
    'code', 'debug', 'function', 'error', 'programming', 'script',
    'bug', 'syntax', 'compile', 'runtime'
  ],
  data_analysis: [
    'analyze', 'report', 'statistics', 'metrics', 'dashboard',
    'chart', 'graph', 'trend', 'insight'
  ],
  general_chat: [] // default fallback
};

// Tool patterns for each intent
const INTENT_TOOLS = {
  crm_query: ['mcp_*crm*', 'mcp_*suitecrm*'],
  email_campaign: ['*email*', '*listmonk*', '*mail*'],
  content_creation: ['*image*', '*design*', '*graphic*', '*banana*'],
  code_assistance: ['*code*', '*debug*', '*execute*'],
  data_analysis: ['*analytics*', '*report*', '*data*'],
  general_chat: [] // No tools needed
};

function classifyIntent(message) {
  if (!message) return 'general_chat';
  
  const lower = message.toLowerCase();
  
  for (const [intent, keywords] of Object.entries(INTENT_PATTERNS)) {
    if (keywords.length > 0 && keywords.some(kw => lower.includes(kw))) {
      return intent;
    }
  }
  
  return 'general_chat';
}

function matchesPattern(name, pattern) {
  const regex = new RegExp('^' + pattern.replace(/\*/g, '.*') + '$', 'i');
  return regex.test(name);
}

function filterTools(intent, tools) {
  if (!tools || !Array.isArray(tools)) return tools;
  
  const patterns = INTENT_TOOLS[intent] || [];
  
  if (patterns.length === 0) {
    return []; // No tools for this intent
  }
  
  return tools.filter(tool => 
    patterns.some(pattern => matchesPattern(tool.name, pattern))
  );
}

// ===========================================
// Statistics
// ===========================================
const stats = {
  total_requests: 0,
  by_intent: {},
  total_tokens_saved: 0,
  total_tools_filtered: 0,
};

function updateStats(intent, originalCount, filteredCount) {
  stats.total_requests++;
  stats.by_intent[intent] = (stats.by_intent[intent] || 0) + 1;
  
  const toolsRemoved = originalCount - filteredCount;
  const tokensSaved = toolsRemoved * 175; // ~175 tokens per tool definition
  
  stats.total_tools_filtered += toolsRemoved;
  stats.total_tokens_saved += tokensSaved;
}

// ===========================================
// Proxy Server
// ===========================================
const proxyServer = http.createServer((clientReq, clientRes) => {
  let body = '';
  
  clientReq.on('data', chunk => {
    body += chunk.toString();
  });
  
  clientReq.on('end', () => {
    let requestBody;
    let intent = 'general_chat';
    let originalToolCount = 0;
    let filteredToolCount = 0;
    
    try {
      requestBody = JSON.parse(body);
      
      // Extract message for classification
      const messages = requestBody.messages || [];
      const lastMessage = messages[messages.length - 1];
      const messageContent = typeof lastMessage?.content === 'string' 
        ? lastMessage.content 
        : lastMessage?.content?.[0]?.text || '';
      
      // Classify intent
      intent = classifyIntent(messageContent);
      
      // Filter tools
      if (requestBody.tools && Array.isArray(requestBody.tools)) {
        originalToolCount = requestBody.tools.length;
        requestBody.tools = filterTools(intent, requestBody.tools);
        filteredToolCount = requestBody.tools.length;
        
        const saved = (originalToolCount - filteredToolCount) * 175;
        console.log(`[FILTER] ${intent}: ${originalToolCount} → ${filteredToolCount} tools, saved ~${saved} tokens`);
      }
      
      body = JSON.stringify(requestBody);
      
    } catch (e) {
      // If JSON parsing fails, pass through unchanged
      console.error('Failed to parse request:', e.message);
    }
    
    // Update statistics
    updateStats(intent, originalToolCount, filteredToolCount);
    
    // Forward to Anthropic
    const options = {
      hostname: CONFIG.anthropicHost,
      port: CONFIG.anthropicPort,
      path: clientReq.url,
      method: clientReq.method,
      headers: {
        ...clientReq.headers,
        'host': CONFIG.anthropicHost,
        'content-length': Buffer.byteLength(body),
      },
    };
    
    const proxyReq = https.request(options, (proxyRes) => {
      clientRes.writeHead(proxyRes.statusCode, proxyRes.headers);
      proxyRes.pipe(clientRes);
    });
    
    proxyReq.on('error', (e) => {
      console.error('Proxy error:', e.message);
      clientRes.writeHead(502);
      clientRes.end('Proxy error');
    });
    
    proxyReq.write(body);
    proxyReq.end();
  });
});

// ===========================================
// Stats Server
// ===========================================
const statsServer = http.createServer((req, res) => {
  if (req.url === '/stats') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({
      ...stats,
      avg_tokens_saved_per_request: stats.total_requests > 0 
        ? Math.round(stats.total_tokens_saved / stats.total_requests)
        : 0,
      avg_tools_filtered_per_request: stats.total_requests > 0
        ? (stats.total_tools_filtered / stats.total_requests).toFixed(1)
        : '0.0'
    }, null, 2));
  } else if (req.url === '/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'ok' }));
  } else {
    res.writeHead(404);
    res.end('Not found');
  }
});

// ===========================================
// Start Servers
// ===========================================
proxyServer.listen(CONFIG.proxyPort, '127.0.0.1', () => {
  console.log(`Skill Filter Proxy listening on port ${CONFIG.proxyPort}`);
});

statsServer.listen(CONFIG.statsPort, '127.0.0.1', () => {
  console.log(`Stats server listening on port ${CONFIG.statsPort}`);
});

console.log('');
console.log('Intent patterns loaded:');
for (const [intent, keywords] of Object.entries(INTENT_PATTERNS)) {
  console.log(`  ${intent}: ${keywords.length} keywords`);
}
console.log('');
console.log(`Set ANTHROPIC_API_BASE=http://127.0.0.1:${CONFIG.proxyPort} to route traffic through proxy`);
