---
name: mcp-builder
description: |
  Build production-ready MCP (Model Context Protocol) servers with security hardening,
  rate limiting, retry logic, caching, and best practices. Use this skill when:
  (1) Creating a new MCP server from scratch
  (2) Adding tools/handlers to an existing MCP server
  (3) Implementing security features (auth, rate limiting, input sanitization)
  (4) Adding reliability patterns (retry with backoff, caching)
  (5) Setting up multi-transport support (STDIO, HTTP, Streamable HTTP)
  (6) Refactoring or improving an MCP server's architecture
  Triggers: "build MCP", "create MCP server", "MCP tool", "MCP handler", "MCP security"
---

# MCP Builder

Build production-ready MCP servers following clean architecture principles.

## Quick Start

```bash
mkdir my-mcp-server && cd my-mcp-server
npm init -y
npm install @modelcontextprotocol/sdk express zod ioredis helmet cors
npm install -D typescript @types/node @types/express jest
npx tsc --init
```

## Project Structure

```
src/
├── index.ts              # STDIO transport (Claude Desktop)
├── server.ts             # HTTP transport (remote)
├── server-http-streamable.ts  # Streamable HTTP
├── tools/
│   ├── index.ts          # Tool registry
│   └── definitions.ts    # Tool schemas
├── handlers/
│   └── tools.ts          # Business logic
├── config/
│   └── index.ts          # Validated config
└── utils/
    ├── errors.ts         # Error formatting
    ├── logger.ts         # Structured logging
    ├── sanitization.ts   # Input sanitization
    ├── rate-limiter.ts   # Rate limiting
    ├── retry-with-backoff.ts  # 429 retry logic
    └── schema-cache.ts   # Redis/memory cache
```

## Core Workflow

### 1. Define Tools

```typescript
// tools/definitions.ts
export const tools = [
  {
    name: "list_items",
    description: `List items from database.

AUTHENTICATION: Requires apiKey header.
RETURNS: { items: [{ id, name }] }
EXAMPLE: { "filter": "active" }`,
    inputSchema: {
      type: "object",
      properties: {
        apiKey: { type: "string", description: "API key" },
        filter: { type: "string" }
      },
      required: []  // Never require apiKey in schema
    }
  }
];
```

### 2. Implement Handlers

```typescript
// handlers/tools.ts
import { z } from 'zod';
import { withRetryOnRateLimit } from '../utils/retry-with-backoff.js';
import { schemaCache } from '../utils/schema-cache.js';

const ListSchema = z.object({ filter: z.string().optional() });

export const handlers = {
  list_items: async (args: unknown, ctx: { apiKey?: string }) => {
    const validated = ListSchema.parse(args);

    const cached = await schemaCache.get(`items:${validated.filter}`);
    if (cached) return cached;

    const result = await withRetryOnRateLimit(
      () => fetchItems(validated.filter, ctx.apiKey),
      { context: { operation: 'list_items' } }
    );

    await schemaCache.set(`items:${validated.filter}`, result);
    return result;
  }
};
```

### 3. Set Up Server

See [references/transports.md](references/transports.md) for transport implementations.

### 4. Add Security & Reliability

See [references/security.md](references/security.md) and [references/reliability.md](references/reliability.md).

## Security Checklist

- [ ] MCP_AUTH_TOKEN required in production
- [ ] All inputs validated with Zod
- [ ] Dangerous inputs sanitized (formulas, paths, base64)
- [ ] No secrets in logs/errors
- [ ] Rate limiting enabled
- [ ] Helmet headers (HTTP)
- [ ] CORS configured

## Key Patterns

### Extract Auth from Headers

```typescript
function extractAuth(args: Record<string, unknown>, headers?: Record<string, string>) {
  return {
    apiKey: args.apiKey as string || headers?.['x-api-key'],
  };
}
```

### Format Tool Response

```typescript
function formatResponse(data: unknown) {
  return {
    content: [{ type: 'text', text: JSON.stringify(data, null, 2) }]
  };
}

function formatError(error: unknown) {
  const msg = error instanceof Error ? error.message : 'Unknown error';
  return { content: [{ type: 'text', text: `Error: ${msg}` }], isError: true };
}
```

### Health Endpoint

```typescript
app.get('/health', (req, res) => res.json({
  status: 'ok',
  service: 'my-mcp',
  version: '1.0.0',
  timestamp: new Date().toISOString()
}));
```

## References

- [transports.md](references/transports.md) - STDIO, HTTP, Streamable HTTP
- [security.md](references/security.md) - Auth, rate limiting, sanitization
- [reliability.md](references/reliability.md) - Retry, caching, errors
