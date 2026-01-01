# MCP Security Patterns

## Table of Contents
1. [Input Sanitization](#input-sanitization)
2. [Rate Limiting](#rate-limiting)
3. [Authentication Middleware](#authentication-middleware)
4. [Structured Logging](#structured-logging)

## Input Sanitization

### Formula Sanitization (for Airtable, Notion, etc.)

```typescript
// utils/sanitization.ts

const DANGEROUS_PATTERNS = [
  /EVAL\s*\(/i,
  /EXEC\s*\(/i,
  /SYSTEM\s*\(/i,
  /SHELL\s*\(/i,
  /RUN\s*\(/i,
  /IMPORT\s*\(/i,
  /REQUIRE\s*\(/i,
  /FETCH\s*\(/i,
  /HTTP\s*\(/i,
  /URL\s*\(/i,
  /SCRIPT\s*\(/i,
  /JAVASCRIPT:/i,
  /DATA:/i,
  /<script/i,
  /onclick/i,
  /onerror/i,
  /onload/i,
];

export function sanitizeFormula(formula: string): string {
  if (!formula || typeof formula !== 'string') return formula;

  for (const pattern of DANGEROUS_PATTERNS) {
    if (pattern.test(formula)) {
      const match = formula.match(pattern)?.[0] || 'unknown';
      throw new Error(`Formula contains potentially dangerous function: ${match.replace(/[^a-zA-Z]/g, '')}`);
    }
  }

  // Check for unbalanced quotes (potential injection)
  const singleQuotes = (formula.match(/'/g) || []).length;
  const doubleQuotes = (formula.match(/"/g) || []).length;

  if (singleQuotes % 2 !== 0 || doubleQuotes % 2 !== 0) {
    throw new Error('Formula contains unbalanced quotes');
  }

  return formula;
}
```

### File Path Validation

```typescript
export function validateFilePath(filePath: string): string {
  if (!filePath || typeof filePath !== 'string') {
    throw new Error('Invalid file path');
  }

  // Normalize and check for traversal
  const normalized = filePath.replace(/\\/g, '/');

  if (normalized.includes('..')) {
    throw new Error('Path traversal not allowed');
  }

  // Block sensitive paths
  const blockedPatterns = [
    /^\/etc\//i,
    /^\/proc\//i,
    /^\/sys\//i,
    /^\/dev\//i,
    /^\/root\//i,
    /\.env$/i,
    /\.ssh\//i,
    /\.aws\//i,
    /credentials/i,
    /secrets/i,
  ];

  for (const pattern of blockedPatterns) {
    if (pattern.test(normalized)) {
      throw new Error('Access to this path is not allowed');
    }
  }

  return normalized;
}
```

### Base64 Sanitization

```typescript
export function sanitizeBase64(base64: string, maxSizeMB: number = 10): string {
  if (!base64 || typeof base64 !== 'string') {
    throw new Error('Invalid base64 data');
  }

  // Remove data URL prefix if present
  const cleanBase64 = base64.replace(/^data:[^;]+;base64,/, '');

  // Validate base64 characters
  if (!/^[A-Za-z0-9+/=]+$/.test(cleanBase64)) {
    throw new Error('Invalid base64 characters');
  }

  // Check size (base64 is ~33% larger than original)
  const estimatedBytes = (cleanBase64.length * 3) / 4;
  const maxBytes = maxSizeMB * 1024 * 1024;

  if (estimatedBytes > maxBytes) {
    throw new Error(`File size exceeds ${maxSizeMB}MB limit`);
  }

  return cleanBase64;
}
```

### Filename Sanitization

```typescript
export function sanitizeFilename(filename: string): string {
  if (!filename || typeof filename !== 'string') {
    throw new Error('Invalid filename');
  }

  // Remove path components
  let sanitized = filename.replace(/^.*[\\\/]/, '');

  // Remove dangerous characters
  sanitized = sanitized.replace(/[<>:"/\\|?*\x00-\x1f]/g, '_');

  // Limit length
  if (sanitized.length > 255) {
    const ext = sanitized.slice(sanitized.lastIndexOf('.'));
    sanitized = sanitized.slice(0, 255 - ext.length) + ext;
  }

  return sanitized;
}
```

## Rate Limiting

### Redis-based Rate Limiter

```typescript
// utils/rate-limiter.ts
import { Redis } from 'ioredis';
import { config } from '../config/index.js';
import { logger } from './logger.js';

interface RateLimitConfig {
  windowMs: number;      // Time window in ms
  maxRequests: number;   // Max requests per window
  keyPrefix?: string;
}

class RateLimiter {
  private redis: Redis | null = null;
  private memoryStore = new Map<string, { count: number; resetAt: number }>();

  constructor() {
    if (config.REDIS_URL || config.REDIS_HOST) {
      this.redis = new Redis(config.REDIS_URL || {
        host: config.REDIS_HOST,
        port: config.REDIS_PORT || 6379
      });
    }
  }

  async isRateLimited(
    key: string,
    options: RateLimitConfig = { windowMs: 60000, maxRequests: 100 }
  ): Promise<{ limited: boolean; remaining: number; resetAt: number }> {
    const { windowMs, maxRequests, keyPrefix = 'ratelimit:' } = options;
    const fullKey = `${keyPrefix}${key}`;
    const now = Date.now();
    const windowStart = Math.floor(now / windowMs) * windowMs;
    const resetAt = windowStart + windowMs;

    if (this.redis) {
      try {
        const count = await this.redis.incr(fullKey);
        if (count === 1) {
          await this.redis.pexpire(fullKey, windowMs);
        }
        return {
          limited: count > maxRequests,
          remaining: Math.max(0, maxRequests - count),
          resetAt
        };
      } catch (error) {
        logger.warn('Redis rate limit error, using memory', { error });
      }
    }

    // Memory fallback
    const entry = this.memoryStore.get(fullKey);
    if (!entry || entry.resetAt <= now) {
      this.memoryStore.set(fullKey, { count: 1, resetAt });
      return { limited: false, remaining: maxRequests - 1, resetAt };
    }

    entry.count++;
    return {
      limited: entry.count > maxRequests,
      remaining: Math.max(0, maxRequests - entry.count),
      resetAt: entry.resetAt
    };
  }
}

export const rateLimiter = new RateLimiter();

// Express middleware
export function rateLimitMiddleware(options?: RateLimitConfig) {
  return async (req, res, next) => {
    const key = req.ip || req.headers['x-forwarded-for'] || 'unknown';
    const result = await rateLimiter.isRateLimited(key, options);

    res.set('X-RateLimit-Remaining', String(result.remaining));
    res.set('X-RateLimit-Reset', String(result.resetAt));

    if (result.limited) {
      return res.status(429).json({ error: 'Too many requests' });
    }
    next();
  };
}
```

## Authentication Middleware

```typescript
// utils/auth.ts
import { config } from '../config/index.js';
import { logger } from './logger.js';

export function authenticate(req, res, next) {
  // Skip auth in development if no token configured
  if (config.NODE_ENV !== 'production' && !config.MCP_AUTH_TOKEN) {
    return next();
  }

  const authHeader = req.headers.authorization;
  if (!authHeader?.startsWith('Bearer ')) {
    logger.warn('Missing authorization header', { ip: req.ip });
    return res.status(401).json({ error: 'Authorization required' });
  }

  const token = authHeader.slice(7);
  if (token !== config.MCP_AUTH_TOKEN) {
    logger.warn('Invalid authorization token', { ip: req.ip });
    return res.status(401).json({ error: 'Invalid token' });
  }

  next();
}

// Extract API credentials from various sources
export function extractCredentials(req) {
  return {
    apiKey: req.headers['x-api-key'] ||
            req.body?.apiKey ||
            config.DEFAULT_API_KEY,
    baseUrl: req.headers['x-base-url'] ||
             config.API_BASE_URL
  };
}
```

## Structured Logging

```typescript
// utils/logger.ts
type LogLevel = 'debug' | 'info' | 'warn' | 'error';

class Logger {
  private isDevelopment = process.env.NODE_ENV !== 'production';

  private formatMessage(level: LogLevel, message: string, context?: Record<string, unknown>) {
    const timestamp = new Date().toISOString();
    const contextStr = context ? ` ${JSON.stringify(this.sanitizeContext(context))}` : '';
    return `[${timestamp}] ${level.toUpperCase()}: ${message}${contextStr}`;
  }

  private sanitizeContext(context: Record<string, unknown>): Record<string, unknown> {
    const sanitized = { ...context };
    const sensitiveKeys = ['apiKey', 'token', 'password', 'secret', 'authorization'];

    for (const key of Object.keys(sanitized)) {
      if (sensitiveKeys.some(s => key.toLowerCase().includes(s))) {
        sanitized[key] = '[REDACTED]';
      }
    }
    return sanitized;
  }

  debug(message: string, context?: Record<string, unknown>) {
    if (this.isDevelopment) {
      console.log(this.formatMessage('debug', message, context));
    }
  }

  info(message: string, context?: Record<string, unknown>) {
    console.log(this.formatMessage('info', message, context));
  }

  warn(message: string, context?: Record<string, unknown>) {
    console.warn(this.formatMessage('warn', message, context));
  }

  error(message: string, context?: Record<string, unknown>) {
    console.error(this.formatMessage('error', message, context));
  }
}

export const logger = new Logger();

// Express request logging middleware
export function requestLogger(req, res, next) {
  const start = Date.now();

  res.on('finish', () => {
    const duration = Date.now() - start;
    logger.info('Request', {
      method: req.method,
      path: req.path,
      status: res.statusCode,
      duration: `${duration}ms`,
      ip: req.ip
    });
  });

  next();
}
```
