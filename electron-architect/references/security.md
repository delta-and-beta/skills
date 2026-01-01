# Electron Security Best Practices

## Security Checklist

### Critical Settings

✅ **Always enable:**
```typescript
webPreferences: {
  nodeIntegration: false,
  contextIsolation: true,
  webSecurity: true,
  allowRunningInsecureContent: false,
}
```

❌ **Never enable in production:**
- `nodeIntegration: true`
- `contextIsolation: false`
- `enableRemoteModule: true`
- `webSecurity: false`

### Content Security Policy

```typescript
session.defaultSession.webRequest.onHeadersReceived((details, callback) => {
  callback({
    responseHeaders: {
      ...details.responseHeaders,
      'Content-Security-Policy': [
        "default-src 'self'",
        "script-src 'self'",
        "style-src 'self' 'unsafe-inline'",
      ].join('; ')
    }
  })
})
```

### Input Validation

```typescript
// Validate all IPC input
ipcMain.handle('api-call', async (event, endpoint) => {
  // Whitelist validation
  const ALLOWED_ENDPOINTS = ['/api/data', '/api/users']
  if (!ALLOWED_ENDPOINTS.includes(endpoint)) {
    throw new Error('Unauthorized endpoint')
  }
  return fetchData(endpoint)
})
```

### URL Sanitization

```typescript
// Never pass unsanitized URLs to shell.openExternal
ipcMain.handle('open-url', async (event, url) => {
  const parsed = new URL(url)
  const allowedDomains = ['github.com', 'npmjs.com']

  if (!allowedDomains.includes(parsed.hostname)) {
    throw new Error('Unauthorized domain')
  }

  shell.openExternal(url)
})
```

## Common Vulnerabilities

### 1. Command Injection
❌ **Vulnerable:**
```typescript
exec(userInput)  // Never do this!
```

✅ **Safe:**
```typescript
const ALLOWED_COMMANDS = ['git status', 'npm version']
if (ALLOWED_COMMANDS.includes(userInput)) {
  exec(userInput)
}
```

### 2. Path Traversal
❌ **Vulnerable:**
```typescript
fs.readFile(userProvidedPath)  // ../../../etc/passwd
```

✅ **Safe:**
```typescript
const safePath = path.join(app.getPath('userData'), path.basename(userProvidedPath))
fs.readFile(safePath)
```

### 3. XSS in Electron
Even with Node disabled, sanitize HTML:
```typescript
import DOMPurify from 'dompurify'

const clean = DOMPurify.sanitize(userInput)
element.innerHTML = clean
```

## Security Resources

- [Electron Security Checklist](https://www.electronjs.org/docs/latest/tutorial/security)
- [OWASP Electron Security](https://owasp.org/www-community/vulnerabilities/Electron_Security)
