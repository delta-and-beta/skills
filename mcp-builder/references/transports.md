# MCP Transport Implementations

## Table of Contents
1. [STDIO Transport](#stdio-transport)
2. [HTTP Transport](#http-transport)
3. [Streamable HTTP Transport](#streamable-http-transport)

## STDIO Transport

For Claude Desktop and local CLI usage.

```typescript
// src/index.ts
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { tools } from './tools/index.js';
import { handlers } from './handlers/tools.js';

const server = new Server(
  { name: 'my-mcp-server', version: '1.0.0' },
  { capabilities: { tools: {} } }
);

// List available tools
server.setRequestHandler('tools/list', async () => ({ tools }));

// Handle tool calls
server.setRequestHandler('tools/call', async (request) => {
  const { name, arguments: args } = request.params;
  const handler = handlers[name];

  if (!handler) {
    return {
      content: [{ type: 'text', text: `Unknown tool: ${name}` }],
      isError: true
    };
  }

  try {
    const result = await handler(args);
    return {
      content: [{ type: 'text', text: JSON.stringify(result, null, 2) }]
    };
  } catch (error) {
    return {
      content: [{ type: 'text', text: `Error: ${error.message}` }],
      isError: true
    };
  }
});

// Start server
const transport = new StdioServerTransport();
await server.connect(transport);
```

## HTTP Transport

For remote deployments with JSON-RPC over HTTP.

```typescript
// src/server.ts
import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import { config } from './config/index.js';
import { tools } from './tools/index.js';
import { handlers } from './handlers/tools.js';
import { logger, requestLogger } from './utils/logger.js';
import { rateLimitMiddleware } from './utils/rate-limiter.js';

const app = express();

// Security middleware
app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors({
  origin: config.CORS_ORIGIN?.split(',') || '*',
  credentials: !!config.CORS_ORIGIN
}));
app.use(express.json({ limit: '10mb' }));
app.use(requestLogger);

// Authentication middleware
function authenticate(req, res, next) {
  if (config.NODE_ENV === 'production' && config.MCP_AUTH_TOKEN) {
    const token = req.headers.authorization?.replace('Bearer ', '');
    if (token !== config.MCP_AUTH_TOKEN) {
      return res.status(401).json({ error: 'Unauthorized' });
    }
  }
  next();
}

// Health check
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    service: 'my-mcp-server',
    version: '1.0.0',
    timestamp: new Date().toISOString()
  });
});

// MCP endpoint
app.post('/mcp', authenticate, rateLimitMiddleware(), async (req, res) => {
  const { jsonrpc, id, method, params } = req.body;

  // Extract auth from headers
  const apiKey = req.headers['x-api-key'] as string;

  try {
    let result;

    if (method === 'tools/list') {
      result = { tools };
    } else if (method === 'tools/call') {
      const { name, arguments: args } = params;
      const handler = handlers[name];

      if (!handler) {
        return res.json({
          jsonrpc: '2.0',
          id,
          error: { code: -32601, message: `Unknown tool: ${name}` }
        });
      }

      // Pass auth context to handler
      result = await handler(args, { apiKey });
    } else {
      return res.json({
        jsonrpc: '2.0',
        id,
        error: { code: -32601, message: `Method not found: ${method}` }
      });
    }

    res.json({ jsonrpc: '2.0', id, result });
  } catch (error) {
    logger.error('MCP error', { error: error.message });
    res.json({
      jsonrpc: '2.0',
      id,
      error: { code: -32603, message: error.message }
    });
  }
});

const PORT = config.PORT || 3000;
app.listen(PORT, () => {
  logger.info(`MCP server running on port ${PORT}`);
});
```

## Streamable HTTP Transport

For streaming responses and SSE support.

```typescript
// src/server-http-streamable.ts
import express from 'express';
import helmet from 'helmet';
import cors from 'cors';
import { StreamableHTTPServerTransport } from '@modelcontextprotocol/sdk/server/streamableHttp.js';
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { config } from './config/index.js';
import { tools } from './tools/index.js';
import { handlers } from './handlers/tools.js';
import { rateLimitMiddleware } from './utils/rate-limiter.js';

const app = express();

app.use(helmet({ contentSecurityPolicy: false }));
app.use(cors({
  origin: config.CORS_ORIGIN?.split(',') || '*',
  credentials: !!config.CORS_ORIGIN
}));
app.use(express.json({ limit: '10mb' }));

// Session management for stateful connections
const sessions = new Map<string, { server: Server; transport: StreamableHTTPServerTransport }>();

function authenticate(req, res, next) {
  if (config.NODE_ENV === 'production' && config.MCP_AUTH_TOKEN) {
    const token = req.headers.authorization?.replace('Bearer ', '');
    if (token !== config.MCP_AUTH_TOKEN) {
      return res.status(401).json({ error: 'Unauthorized' });
    }
  }
  next();
}

app.post('/stream', authenticate, rateLimitMiddleware(), async (req, res) => {
  const sessionId = req.headers['x-session-id'] as string || crypto.randomUUID();
  const apiKey = req.headers['x-api-key'] as string;

  let session = sessions.get(sessionId);

  if (!session) {
    const server = new Server(
      { name: 'my-mcp-server', version: '1.0.0' },
      { capabilities: { tools: {} } }
    );

    server.setRequestHandler('tools/list', async () => ({ tools }));

    server.setRequestHandler('tools/call', async (request) => {
      const { name, arguments: args } = request.params;
      const handler = handlers[name];

      if (!handler) {
        return {
          content: [{ type: 'text', text: `Unknown tool: ${name}` }],
          isError: true
        };
      }

      const result = await handler(args, { apiKey });
      return {
        content: [{ type: 'text', text: JSON.stringify(result, null, 2) }]
      };
    });

    const transport = new StreamableHTTPServerTransport({ sessionIdGenerator: () => sessionId });
    await server.connect(transport);

    session = { server, transport };
    sessions.set(sessionId, session);
  }

  // Handle the request
  await session.transport.handleRequest(req, res, req.body);
});

// Cleanup stale sessions periodically
setInterval(() => {
  const maxAge = 30 * 60 * 1000; // 30 minutes
  const now = Date.now();
  for (const [id, session] of sessions.entries()) {
    if (now - session.lastAccess > maxAge) {
      sessions.delete(id);
    }
  }
}, 5 * 60 * 1000);

const PORT = config.PORT || 3000;
app.listen(PORT, () => console.log(`Streamable MCP server on port ${PORT}`));
```

## Claude Desktop Configuration

```json
{
  "mcpServers": {
    "my-mcp": {
      "command": "node",
      "args": ["/path/to/my-mcp-server/dist/index.js"],
      "env": {
        "API_KEY": "your-api-key"
      }
    }
  }
}
```

For remote servers:

```json
{
  "mcpServers": {
    "my-mcp-remote": {
      "command": "npx",
      "args": [
        "mcp-remote",
        "https://my-mcp.example.com/mcp",
        "--header",
        "Authorization: Bearer ${MCP_AUTH_TOKEN}",
        "--header",
        "x-api-key: ${API_KEY}"
      ]
    }
  }
}
```
