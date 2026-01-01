# API Service Patterns

## Singleton Pattern

```typescript
export class APIService {
  private static instance: APIService
  private config: AuthConfig | null = null

  private constructor() {}

  static getInstance(): APIService {
    if (!APIService.instance) {
      APIService.instance = new APIService()
    }
    return APIService.instance
  }

  setConfig(config: AuthConfig) {
    this.config = config
  }

  private async makeRequest<T>(
    method: string,
    url: string,
    body?: unknown
  ): Promise<T> {
    const headers = this.getAuthHeaders()
    const response = await fetch(url, { method, headers, body })

    if (!response.ok) {
      throw new Error(`${response.status}: ${response.statusText}`)
    }

    return response.json() as T
  }

  // Public API methods
  async loadData(): Promise<Data[]> {
    return this.makeRequest('GET', `${this.config.baseUrl}/data`)
  }

  async createData(data: Data): Promise<Data> {
    return this.makeRequest('POST', `${this.config.baseUrl}/data`, data)
  }
}

export const apiService = new APIService()
```

## Error Handling

```typescript
private async makeRequest<T>(
  method: string,
  url: string,
  body?: unknown
): Promise<T> {
  const startTime = Date.now()

  try {
    const response = await fetch(url, {
      method,
      headers: this.getAuthHeaders(),
      body: body ? JSON.stringify(body) : undefined,
    })

    const duration = Date.now() - startTime
    const data = await response.json()

    // Log success
    this.logRequest({ method, url, response, duration })

    if (!response.ok) {
      throw new Error(`${response.status}: ${response.statusText}`)
    }

    return data as T
  } catch (error) {
    // Log error
    this.logError({ method, url, error })
    throw error
  }
}
```

## Request Retry Logic

```typescript
private async makeRequestWithRetry<T>(
  method: string,
  url: string,
  body?: unknown,
  retries = 3
): Promise<T> {
  for (let i = 0; i < retries; i++) {
    try {
      return await this.makeRequest<T>(method, url, body)
    } catch (error) {
      if (i === retries - 1) throw error
      await new Promise(resolve => setTimeout(resolve, 1000 * (i + 1)))
    }
  }
  throw new Error('Max retries exceeded')
}
```

## Request Timeout

```typescript
private async makeRequest<T>(
  method: string,
  url: string,
  body?: unknown
): Promise<T> {
  const controller = new AbortController()
  const timeoutId = setTimeout(() => controller.abort(), 30000)

  try {
    const response = await fetch(url, {
      method,
      headers: this.getAuthHeaders(),
      body: body ? JSON.stringify(body) : undefined,
      signal: controller.signal,
    })

    clearTimeout(timeoutId)
    return response.json() as T
  } catch (error) {
    clearTimeout(timeoutId)
    if (error instanceof Error && error.name === 'AbortError') {
      throw new Error('Request timed out after 30 seconds')
    }
    throw error
  }
}
```
