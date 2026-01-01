# MCP Reliability Patterns

## Table of Contents
1. [Retry with Exponential Backoff](#retry-with-exponential-backoff)
2. [Schema Caching](#schema-caching)
3. [Error Handling](#error-handling)
4. [Configuration Validation](#configuration-validation)

## Retry with Exponential Backoff

Handle rate limits (429) and transient failures gracefully.

```typescript
// utils/retry-with-backoff.ts
import { logger } from './logger.js';

interface RetryOptions {
  maxRetries?: number;
  baseDelay?: number;
  maxDelay?: number;
  context?: Record<string, unknown>;
}

function isRateLimitError(error: unknown): boolean {
  if (!error || typeof error !== 'object') return false;
  const err = error as Record<string, unknown>;

  if (err.statusCode === 429 || err.status === 429) return true;
  if (typeof err.message === 'string' && err.message.includes('RATE_LIMIT')) return true;
  if (typeof err.message === 'string' && err.message.includes('429')) return true;
  if (typeof err.code === 'string' && err.code === 'RATE_LIMIT_EXCEEDED') return true;

  return false;
}

function extractRetryAfter(error: unknown): number | null {
  if (!error || typeof error !== 'object') return null;
  const err = error as Record<string, unknown>;

  // Check headers object
  if (err.headers && typeof err.headers === 'object') {
    const headers = err.headers as Record<string, unknown>;
    const retryAfter = headers['retry-after'] || headers['Retry-After'];
    if (typeof retryAfter === 'string') {
      const parsed = parseInt(retryAfter, 10);
      if (!isNaN(parsed)) return parsed;
    }
    if (typeof retryAfter === 'number') return retryAfter;
  }

  // Check response.headers (fetch-style)
  if (err.response && typeof err.response === 'object') {
    const response = err.response as Record<string, unknown>;
    if (response.headers && typeof response.headers === 'object') {
      const headers = response.headers as { get?: (key: string) => string | null };
      if (typeof headers.get === 'function') {
        const retryAfter = headers.get('Retry-After');
        if (retryAfter) {
          const parsed = parseInt(retryAfter, 10);
          if (!isNaN(parsed)) return parsed;
        }
      }
    }
  }

  return null;
}

function calculateDelay(attempt: number, baseDelay: number, maxDelay: number): number {
  const exponentialDelay = baseDelay * Math.pow(2, attempt);
  const jitter = Math.random() * baseDelay; // Prevent thundering herd
  return Math.min(exponentialDelay + jitter, maxDelay);
}

export async function withRetryOnRateLimit<T>(
  fn: () => Promise<T>,
  options: RetryOptions = {}
): Promise<T> {
  const {
    maxRetries = 3,
    baseDelay = 1000,
    maxDelay = 30000,
    context = {}
  } = options;

  let lastError: unknown;

  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    try {
      return await fn();
    } catch (error) {
      lastError = error;

      if (!isRateLimitError(error)) {
        throw error;
      }

      if (attempt === maxRetries) {
        logger.warn('Rate limit: max retries exceeded', { ...context, attempts: attempt + 1 });
        throw error;
      }

      const retryAfter = extractRetryAfter(error);
      const delay = retryAfter !== null
        ? retryAfter * 1000
        : calculateDelay(attempt, baseDelay, maxDelay);

      logger.warn('Rate limited, retrying', {
        ...context,
        attempt: attempt + 1,
        maxRetries,
        delayMs: delay
      });

      await new Promise(resolve => setTimeout(resolve, delay));
    }
  }

  throw lastError;
}

// Pre-configured wrapper factory
export function createRetryWrapper(defaultOptions: RetryOptions = {}) {
  return function <T>(fn: () => Promise<T>, overrideOptions: RetryOptions = {}): Promise<T> {
    return withRetryOnRateLimit(fn, { ...defaultOptions, ...overrideOptions });
  };
}
```

## Schema Caching

Redis with in-memory fallback for schema/metadata caching.

```typescript
// utils/schema-cache.ts
import { Redis } from 'ioredis';
import { config } from '../config/index.js';
import { logger } from './logger.js';

interface CacheEntry<T> {
  data: T;
  timestamp: number;
}

class SchemaCache {
  private memoryCache = new Map<string, CacheEntry<unknown>>();
  private redis: Redis | null = null;
  private readonly TTL_SECONDS = 5 * 60; // 5 minutes
  private readonly KEY_PREFIX = 'mcp:schema:';
  private readonly MAX_MEMORY_ENTRIES = 100;

  constructor() {
    this.initRedis();
  }

  private initRedis(): void {
    if (config.REDIS_URL || config.REDIS_HOST) {
      try {
        let redisClient: Redis;

        if (config.REDIS_URL) {
          redisClient = new Redis(config.REDIS_URL, {
            maxRetriesPerRequest: 1,
            lazyConnect: true
          });
        } else {
          const port = typeof config.REDIS_PORT === 'string'
            ? parseInt(config.REDIS_PORT, 10)
            : (config.REDIS_PORT || 6379);
          redisClient = new Redis({
            host: config.REDIS_HOST || 'localhost',
            port,
            maxRetriesPerRequest: 1,
            lazyConnect: true
          });
        }

        redisClient.on('error', (err: Error) => {
          logger.warn('Redis cache error, falling back to memory', { error: err.message });
          this.redis = null;
        });

        redisClient.on('connect', () => {
          logger.debug('Schema cache connected to Redis');
        });

        this.redis = redisClient;
      } catch (error) {
        logger.warn('Failed to initialize Redis', { error });
        this.redis = null;
      }
    }
  }

  async get<T>(key: string): Promise<T | null> {
    const cacheKey = this.KEY_PREFIX + key;

    // Try Redis first
    if (this.redis) {
      try {
        const cached = await this.redis.get(cacheKey);
        if (cached) {
          logger.debug('Cache hit (Redis)', { key });
          return JSON.parse(cached) as T;
        }
      } catch (error) {
        logger.debug('Redis get error', { key, error });
      }
    }

    // Fall back to memory
    const entry = this.memoryCache.get(cacheKey);
    if (entry) {
      const ageMs = Date.now() - entry.timestamp;
      if (ageMs < this.TTL_SECONDS * 1000) {
        logger.debug('Cache hit (memory)', { key, ageMs });
        return entry.data as T;
      }
      this.memoryCache.delete(cacheKey);
    }

    logger.debug('Cache miss', { key });
    return null;
  }

  async set<T>(key: string, data: T): Promise<void> {
    const cacheKey = this.KEY_PREFIX + key;

    // Store in Redis
    if (this.redis) {
      try {
        await this.redis.setex(cacheKey, this.TTL_SECONDS, JSON.stringify(data));
        logger.debug('Cached to Redis', { key, ttl: this.TTL_SECONDS });
      } catch (error) {
        logger.debug('Redis set error', { key, error });
      }
    }

    // Also store in memory
    this.memoryCache.set(cacheKey, { data, timestamp: Date.now() });

    // Cleanup if too large
    if (this.memoryCache.size > this.MAX_MEMORY_ENTRIES) {
      this.cleanupMemoryCache();
    }
  }

  async invalidate(key: string): Promise<void> {
    const cacheKey = this.KEY_PREFIX + key;
    this.memoryCache.delete(cacheKey);

    if (this.redis) {
      try {
        await this.redis.del(cacheKey);
        logger.debug('Cache invalidated', { key });
      } catch (error) {
        logger.debug('Redis invalidate error', { key, error });
      }
    }
  }

  private cleanupMemoryCache(): void {
    const entries = Array.from(this.memoryCache.entries());
    entries.sort((a, b) => a[1].timestamp - b[1].timestamp);

    const removeCount = Math.ceil(entries.length * 0.2);
    for (let i = 0; i < removeCount; i++) {
      this.memoryCache.delete(entries[i][0]);
    }
  }

  getStats() {
    return {
      memoryEntries: this.memoryCache.size,
      redisConnected: this.redis !== null
    };
  }
}

export const schemaCache = new SchemaCache();

export function cacheKey(type: string, id: string, extra?: string): string {
  return extra ? `${type}:${id}:${extra}` : `${type}:${id}`;
}
```

## Error Handling

Consistent error types and formatting.

```typescript
// utils/errors.ts

export class MCPError extends Error {
  constructor(
    message: string,
    public code: number = 500,
    public details?: Record<string, unknown>
  ) {
    super(message);
    this.name = 'MCPError';
  }
}

export class ValidationError extends MCPError {
  constructor(message: string, details?: Record<string, unknown>) {
    super(message, 400, details);
    this.name = 'ValidationError';
  }
}

export class AuthenticationError extends MCPError {
  constructor(message: string = 'Unauthorized') {
    super(message, 401);
    this.name = 'AuthenticationError';
  }
}

export class RateLimitError extends MCPError {
  constructor(message: string = 'Rate limit exceeded') {
    super(message, 429);
    this.name = 'RateLimitError';
  }
}

export class NotFoundError extends MCPError {
  constructor(resource: string) {
    super(`${resource} not found`, 404);
    this.name = 'NotFoundError';
  }
}

// Format error for MCP response
export function formatErrorResponse(error: unknown): {
  content: [{ type: 'text'; text: string }];
  isError: true;
} {
  let message: string;
  let code: number = 500;

  if (error instanceof MCPError) {
    message = error.message;
    code = error.code;
  } else if (error instanceof Error) {
    message = error.message;
  } else {
    message = 'An unexpected error occurred';
  }

  // Sanitize error message (remove sensitive info)
  message = message
    .replace(/api[_-]?key[=:][^\s,}]+/gi, 'api_key=[REDACTED]')
    .replace(/token[=:][^\s,}]+/gi, 'token=[REDACTED]')
    .replace(/Bearer [^\s]+/gi, 'Bearer [REDACTED]');

  return {
    content: [{ type: 'text', text: `[${code}] ${message}` }],
    isError: true
  };
}

// Wrapper for handlers with consistent error handling
export function withErrorHandling<T>(fn: () => Promise<T>) {
  return async (): Promise<T | ReturnType<typeof formatErrorResponse>> => {
    try {
      return await fn();
    } catch (error) {
      return formatErrorResponse(error);
    }
  };
}
```

## Configuration Validation

Validate config at startup with Zod.

```typescript
// config/index.ts
import { z } from 'zod';

const ConfigSchema = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  PORT: z.coerce.number().default(3000),
  LOG_LEVEL: z.enum(['debug', 'info', 'warn', 'error']).default('info'),

  // Auth
  MCP_AUTH_TOKEN: z.string().optional(),

  // Redis (optional)
  REDIS_URL: z.string().url().optional(),
  REDIS_HOST: z.string().optional(),
  REDIS_PORT: z.coerce.number().default(6379),

  // API
  API_BASE_URL: z.string().url().optional(),
  DEFAULT_API_KEY: z.string().optional(),

  // CORS
  CORS_ORIGIN: z.string().optional(),
});

type Config = z.infer<typeof ConfigSchema>;

let _config: Config | null = null;

export function loadConfig(): Config {
  if (_config) return _config;

  const result = ConfigSchema.safeParse(process.env);

  if (!result.success) {
    console.error('Configuration validation failed:');
    for (const error of result.error.errors) {
      console.error(`  - ${error.path.join('.')}: ${error.message}`);
    }
    throw new Error('Invalid configuration');
  }

  // Warn if no auth in production
  if (result.data.NODE_ENV === 'production' && !result.data.MCP_AUTH_TOKEN) {
    console.warn('WARNING: MCP_AUTH_TOKEN not set in production');
  }

  _config = result.data;
  return _config;
}

export const config = loadConfig();
```
