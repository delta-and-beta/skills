---
name: electron-backend-developer
description: Expert guidance for service layer development in Electron applications, including API services, request handling, session persistence, authentication, and data layer patterns. Use this skill when implementing service singletons, integrating with REST APIs, handling data persistence, implementing authentication flows, or building request logging systems in Electron desktop applications.
---

# Electron Backend Developer

Expert guidance for building robust service layers in Electron applications.

## Overview

Battle-tested patterns for backend services in Electron: API integration, request handling, session persistence, authentication, and logging.

## When to Use This Skill

Use when: (1) Implementing API service layers, (2) Integrating with REST APIs, (3) Handling data persistence (localStorage), (4) Implementing authentication, (5) Building request logging, (6) Managing service state.

## Core Capabilities

### 1. Centralized API Request Handler

**Singleton API service:**
```typescript
export class APIService {
  private config: AuthConfig | null = null

  setConfig(config: AuthConfig) {
    this.config = config
  }

  private async makeRequest<T>(
    method: string,
    url: string,
    body?: unknown
  ): Promise<T> {
    const startTime = Date.now()
    const headers = this.getAuthHeaders()

    try {
      const response = await fetch(url, { method, headers, body })
      const duration = Date.now() - startTime
      const data = await response.json()

      // Log request
      this.logRequest({ method, url, headers, response, duration })

      if (!response.ok) {
        throw new Error(`${response.status}: ${response.statusText}`)
      }

      return data as T
    } catch (error) {
      this.logError({ method, url, error })
      throw error
    }
  }

  // Public API methods
  async loadData(): Promise<Data[]> {
    return this.makeRequest('GET', `${this.config.baseUrl}/data`)
  }
}

export const apiService = new APIService()
```

**Benefits:** DRY, consistent error handling, automatic logging, easy to mock.

See `references/api-patterns.md`.

---

### 2. Request Logging System

**Comprehensive logging with redaction:**
```typescript
export class APIService {
  private requestLog: RequestLogEntry[] = []
  private logCallback: ((entry: RequestLogEntry) => void) | null = null

  onRequestLog(callback: (entry: RequestLogEntry) => void) {
    this.logCallback = callback
  }

  private logRequest(entry: RequestLogEntry) {
    // Redact sensitive data
    const sanitized = {
      ...entry,
      headers: {
        ...entry.headers,
        Authorization: entry.headers.Authorization
          ? 'Bearer [REDACTED]'
          : undefined,
      },
    }

    this.requestLog.push(sanitized)

    if (this.logCallback) {
      this.logCallback(sanitized)
    }
  }

  getRequestLog(): RequestLogEntry[] {
    return this.requestLog
  }

  clearRequestLog() {
    this.requestLog = []
  }
}
```

**Security:** Credentials automatically redacted in logs.

See `references/logging.md`.

---

### 3. Session Persistence Service

**localStorage wrapper:**
```typescript
const STORAGE_KEY = 'app-session'

export class StorageService {
  saveSession(config: AuthConfig): void {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(config))
    } catch (error) {
      console.error('Failed to save session:', error)
    }
  }

  loadSession(): AuthConfig | null {
    try {
      const saved = localStorage.getItem(STORAGE_KEY)
      return saved ? JSON.parse(saved) : null
    } catch (error) {
      console.error('Failed to load session:', error)
      return null
    }
  }

  clearSession(): void {
    try {
      localStorage.removeItem(STORAGE_KEY)
    } catch (error) {
      console.error('Failed to clear session:', error)
    }
  }
}

export const storageService = new StorageService()
```

**Note:** For production, add encryption for sensitive data.

See `references/storage.md`.

---

### 4. Auth Header Injection

**Automatic authentication:**
```typescript
export class APIService {
  private getAuthHeaders(): Record<string, string> {
    if (!this.config) {
      throw new Error('API not configured')
    }

    const { accessToken, apiKey, orgId, sandboxName } = this.config

    // Clean token (remove 'Bearer' prefix if present)
    const cleanToken = accessToken.replace(/^Bearer\s+/i, '')

    return {
      'Authorization': `Bearer ${cleanToken}`,
      'x-api-key': apiKey,
      'x-gw-ims-org-id': orgId,
      'x-sandbox-name': sandboxName || 'prod',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    }
  }

  // Custom headers for specific endpoints
  private getSchemaHeaders(): Record<string, string> {
    const headers = this.getAuthHeaders()
    headers['Accept'] = 'application/vnd.adobe.xed+json'
    return headers
  }
}
```

**Benefits:** No manual header management, consistent auth across all requests.

See `references/authentication.md`.

---

## Development Workflow

**Day 1: Service Foundation (8h)**
- Create API service singleton
- Implement makeRequest method
- Add auth header injection
- Setup error handling
- Add request logging

**Day 2: Data Layer (6h)**
- Implement storage service
- Add session persistence
- Create type definitions for API responses
- Implement data fetching methods
- Add credential redaction

**Day 3: Integration (6h)**
- Connect services to frontend
- Implement observer pattern for events
- Add request retry logic (if needed)
- Test error scenarios

---

## Common Pitfalls

❌ **Storing plain-text credentials** → Encrypt for production
❌ **Not cleaning tokens** → Remove 'Bearer' prefix before adding
❌ **Missing error handling** → Wrap all requests in try-catch
❌ **Forgetting to log** → All requests should be logged for debugging

---

## Resources

### references/
- **api-patterns.md** - Complete API service guide
- **logging.md** - Request logging implementation
- **storage.md** - Persistence patterns
- **authentication.md** - Auth flow documentation

---

**Last Updated:** 2025-12-24
