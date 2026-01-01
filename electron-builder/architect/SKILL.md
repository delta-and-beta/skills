---
name: electron-architect
description: Expert guidance for Electron application architecture, build pipeline setup, and infrastructure configuration. Use this skill when setting up a new Electron project, configuring build tools (Vite, TypeScript, electron-builder), establishing architectural patterns (multi-process architecture, service singletons), or reviewing security and performance decisions for Electron desktop applications.
---

# Electron Architect

Expert guidance for architecting Electron applications with modern tooling, security best practices, and production-ready build pipelines.

## Overview

This skill provides battle-tested patterns for Electron application architecture, extracted from production applications. It covers:

- **Multi-process architecture** - Secure separation of main, preload, and renderer processes
- **Build pipeline** - Modern Vite + TypeScript + ESM setup with hot reload
- **Service patterns** - Singleton services and observer patterns
- **Security** - Context isolation, IPC best practices
- **Distribution** - macOS/Windows/Linux packaging with electron-builder

## When to Use This Skill

Use this skill when you need to:
1. **Set up a new Electron project** from scratch
2. **Configure build tools** (Vite, TypeScript, electron-builder)
3. **Design application architecture** (process separation, service layer)
4. **Implement security patterns** (context isolation, secure IPC)
5. **Set up development workflow** (hot reload, debugging)
6. **Configure production builds** (DMG, PKG, installers)
7. **Review architectural decisions** for existing Electron apps

## Core Capabilities

### 1. Multi-Process Architecture Setup

Set up secure Electron multi-process architecture with proper isolation:

**Main Process** (`electron/main.ts`):
```typescript
import { app, BrowserWindow } from 'electron'
import path from 'path'

let mainWindow: BrowserWindow | null = null

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1400,
    height: 900,
    show: false,                   // ✅ Don't show until ready (prevents flash)
    backgroundColor: '#080b14',    // ✅ Match app background color
    titleBarStyle: 'hiddenInset', // macOS: Custom window chrome
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,      // ✅ Security: Disable Node in renderer
      contextIsolation: true,       // ✅ Security: Isolate contexts
      sandbox: true,                // ✅ Security: Enable sandbox
    },
  })

  // ✅ Show window only when renderer is ready (critical for production!)
  mainWindow.once('ready-to-show', () => {
    mainWindow?.show()
  })

  // Development: Load from Vite dev server
  if (process.env.VITE_DEV_SERVER_URL) {
    mainWindow.loadURL(process.env.VITE_DEV_SERVER_URL)
    mainWindow.webContents.openDevTools()
  } else {
    // Production: Load built files
    mainWindow.loadFile(path.join(__dirname, '../dist/index.html'))
  }
}

app.whenReady().then(createWindow)
```

**Security checklist:**
- ✅ `nodeIntegration: false` - Prevents Node.js access in renderer
- ✅ `contextIsolation: true` - Isolates preload context from page
- ✅ Preload script for controlled IPC - Only expose what's needed
- ✅ Content Security Policy - Restrict resource loading

**Reference:** See `references/architecture.md` for complete multi-process architecture guide.

---

### 2. Modern Build Pipeline (Vite + TypeScript + ESM)

Configure fast build tooling with TypeScript strict mode:

**package.json** (ESM configuration):
```json
{
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "tsc && vite build && electron-builder",
    "build:mac": "npm run build -- --mac",
    "build:pkg": "npm run build -- --mac pkg"
  }
}
```

**tsconfig.json** (Strict mode + path aliases):
```json
{
  "compilerOptions": {
    "strict": true,
    "target": "ES2022",
    "module": "ESNext",
    "moduleResolution": "bundler",
    "paths": {
      "@/*": ["./src/*"]
    }
  }
}
```

**vite.config.ts** (Electron + React):
```typescript
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import electron from 'vite-plugin-electron'
import renderer from 'vite-plugin-electron-renderer'
import path from 'path'

export default defineConfig({
  plugins: [
    react(),
    electron([
      {
        entry: 'electron/main.ts',
        vite: {
          build: { outDir: 'dist-electron' },
        },
      },
      {
        entry: 'electron/preload.ts',
        vite: {
          build: {
            outDir: 'dist-electron',
            rollupOptions: {
              output: { format: 'cjs' },
            },
          },
        },
      },
    ]),
    renderer(),
  ],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
})
```

**Key benefits:**
- ⚡ HMR < 100ms - Instant feedback
- 🔒 Type safety - Catch bugs at compile time
- 📦 Modern ESM - Future-proof
- 🎯 Path aliases - Clean imports (`@/components` instead of `../../../`)

**Reference:** See `references/build-pipeline.md` for complete build configuration guide.

---

### 3. Service Architecture Patterns

Implement singleton services for centralized business logic:

**Singleton Pattern** (`src/services/api.ts`):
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
    // Centralized request handling
    const headers = this.getAuthHeaders()
    const response = await fetch(url, { method, headers, body })
    // Logging, error handling, etc.
    return response.json() as T
  }
}

export const apiService = new APIService()
```

**Observer Pattern** (Service callbacks):
```typescript
export class APIService {
  private callbacks: Map<string, Function[]> = new Map()

  on(event: string, callback: Function) {
    if (!this.callbacks.has(event)) {
      this.callbacks.set(event, [])
    }
    this.callbacks.get(event)!.push(callback)
  }

  emit(event: string, data: unknown) {
    this.callbacks.get(event)?.forEach(cb => cb(data))
  }
}

// Usage in React component:
useEffect(() => {
  const handleLog = (entry) => setLogs(prev => [...prev, entry])
  apiService.on('requestLog', handleLog)
  return () => apiService.off('requestLog', handleLog)
}, [])
```

**Why singletons work for Electron:**
- Single instance across app lifecycle
- Centralized state management
- Easy to test with dependency injection
- No prop drilling needed

**Reference:** See `references/service-patterns.md` for complete service architecture guide.

---

### 4. Production Build Configuration

Configure electron-builder for multi-platform distribution:

**package.json** (electron-builder config):
```json
{
  "build": {
    "appId": "com.company.app",
    "productName": "Your App",
    "mac": {
      "category": "public.app-category.developer-tools",
      "target": ["dmg", "pkg"],
      "icon": "build/icon.icns"
    },
    "win": {
      "target": ["nsis", "portable"],
      "icon": "build/icon.ico"
    },
    "linux": {
      "target": ["AppImage", "deb"],
      "category": "Development"
    },
    "files": [
      "dist/**/*",
      "dist-electron/**/*"
    ],
    "directories": {
      "buildResources": "build",
      "output": "release"
    }
  }
}
```

**Build workflow:**
1. `npm run build` - Builds for all platforms
2. `npm run build:mac` - macOS DMG only
3. `npm run build:pkg` - macOS PKG (for MDM deployment)

**Output:**
- macOS: `.dmg` (user install), `.pkg` (enterprise)
- Windows: `.exe` (installer), portable `.exe`
- Linux: `.AppImage`, `.deb`, `.rpm`

**Reference:** See `references/distribution.md` for code signing and auto-update setup.

---

### 5. Security Best Practices

**Critical security patterns:**

1. **Disable Node.js in renderer:**
   ```typescript
   webPreferences: {
     nodeIntegration: false,
     contextIsolation: true,
   }
   ```

2. **Validate all IPC calls:**
   ```typescript
   // Main process
   ipcMain.handle('api-call', async (event, endpoint) => {
     // Validate endpoint whitelist
     if (!ALLOWED_ENDPOINTS.includes(endpoint)) {
       throw new Error('Unauthorized endpoint')
     }
     return fetchData(endpoint)
   })
   ```

3. **Content Security Policy:**
   ```typescript
   session.defaultSession.webRequest.onHeadersReceived((details, callback) => {
     callback({
       responseHeaders: {
         ...details.responseHeaders,
         'Content-Security-Policy': ["default-src 'self'"]
       }
     })
   })
   ```

4. **Sanitize user input:**
   - Never pass unsanitized user input to `shell.openExternal()`
   - Validate file paths before file operations
   - Use parameterized queries for databases

**Reference:** See `references/security.md` for complete security checklist.

---

## Project Setup Workflow

Use this checklist when setting up a new Electron project:

**Day 1: Foundation (8 hours)**
- [ ] Initialize npm project with ESM (`"type": "module"`)
- [ ] Install dependencies: `electron`, `vite`, `@vitejs/plugin-react`, `typescript`
- [ ] Configure TypeScript with strict mode and path aliases
- [ ] Set up Vite config with electron plugins
- [ ] Create electron/ directory with main.ts and preload.ts
- [ ] Test: Run `npm run dev` and verify window opens

**Day 2: Infrastructure (4 hours)**
- [ ] Configure electron-builder for target platforms
- [ ] Add build scripts to package.json
- [ ] Create development environment documentation
- [ ] Set up hot reload for main/renderer processes
- [ ] Test: Run `npm run build` and verify installer works

**Day 3: Architecture (2 hours)**
- [ ] Define service singleton pattern for API calls
- [ ] Create type definitions file (`src/types/index.ts`)
- [ ] Implement observer pattern for events
- [ ] Document coding conventions
- [ ] Create architecture diagram

**Deliverables:**
- Working development environment with hot reload
- Production build pipeline
- Architecture documentation
- Security guidelines
- Type definitions

---

## Common Pitfalls to Avoid

1. **❌ Using `nodeIntegration: true`**
   - Security risk: Exposes Node.js to renderer
   - ✅ Solution: Use preload script for controlled IPC

2. **❌ Not using `contextIsolation`**
   - Risk: Preload script can be accessed from page
   - ✅ Solution: Enable `contextIsolation: true`

3. **❌ Mixing CommonJS and ESM**
   - Causes: Module resolution errors
   - ✅ Solution: Commit to ESM (`"type": "module"`)

4. **❌ Hardcoding file paths**
   - Breaks in production builds
   - ✅ Solution: Use `path.join(__dirname, ...)` or `@/` aliases

5. **❌ Not testing production builds**
   - Development works but production fails
   - ✅ Solution: Test `npm run build` regularly

6. **❌ Forgetting to handle IPC errors**
   - Crashes main process
   - ✅ Solution: Wrap IPC handlers in try-catch

7. **❌ Not using `ready-to-show` pattern for window visibility**
   - Symptom: App bounces in dock but window never appears in production
   - Cause: Window created but never shown when loading from file://
   - ✅ Solution: Use `show: false` + `ready-to-show` event:
     ```typescript
     mainWindow = new BrowserWindow({ show: false, backgroundColor: '#080b14' })
     mainWindow.once('ready-to-show', () => mainWindow?.show())
     ```

8. **❌ Not unpacking native modules from ASAR**
   - Symptom: Native modules (sharp, better-sqlite3, keytar) fail to load
   - Cause: Native binaries can't be loaded from inside ASAR archive
   - ✅ Solution: Add `asarUnpack` to electron-builder config:
     ```json
     "build": {
       "asarUnpack": [
         "node_modules/sharp/**/*",
         "node_modules/@img/**/*",
         "node_modules/better-sqlite3/**/*",
         "node_modules/keytar/**/*"
       ]
     }
     ```

9. **❌ Preload script in ESM format**
   - Symptom: "Cannot use import statement outside a module" in production
   - Cause: Preload scripts must be CommonJS, not ESM
   - ✅ Solution: Configure Vite to output CJS for preload:
     ```typescript
     // vite.config.ts
     {
       entry: 'electron/preload.cjs',
       vite: {
         build: {
           rollupOptions: {
             output: { format: 'cjs', entryFileNames: 'preload.cjs' }
           }
         }
       }
     }
     ```

10. **❌ Eager loading of native modules**
    - Symptom: App crashes on startup if native module not found
    - ✅ Solution: Lazy-load native modules with fallback:
      ```typescript
      let sharpModule: typeof import('sharp') | null = null
      export async function getSharp() {
        if (sharpModule) return sharpModule
        try {
          const mod = await import('sharp')
          sharpModule = mod.default || mod
          return sharpModule
        } catch { return null }
      }
      ```

---

## Resources

### scripts/

**init-project.sh** - Bash script to scaffold a new Electron project with all configs

Usage:
```bash
./scripts/init-project.sh my-electron-app
```

Creates:
- package.json with ESM and scripts
- tsconfig.json with strict mode
- vite.config.ts with Electron plugins
- electron/main.ts and electron/preload.ts templates
- Basic src/ structure with React

---

### references/

**architecture.md** - Complete multi-process architecture guide with IPC patterns

**build-pipeline.md** - Detailed Vite + TypeScript + electron-builder configuration

**service-patterns.md** - Service singleton and observer pattern implementations

**security.md** - Comprehensive security checklist and best practices

**distribution.md** - Code signing, notarization, and auto-update setup

**performance.md** - Performance optimization patterns for Electron apps

---

### assets/

**project-template/** - Complete Electron project boilerplate with all configs

Contains:
- Configured package.json, tsconfig.json, vite.config.ts
- electron/ directory with main.ts and preload.ts
- src/ directory with React setup
- .gitignore with Electron-specific ignores

Usage: Copy entire directory and run `npm install`

---

## Success Metrics

### Development Experience
- ⚡ HMR < 100ms
- ⚡ Build time < 60s
- ✅ TypeScript strict mode (0 errors)
- ✅ Hot reload for main + renderer

### Security
- ✅ `nodeIntegration: false`
- ✅ `contextIsolation: true`
- ✅ IPC validation
- ✅ CSP configured

### Production Readiness
- 📦 Builds for all target platforms
- 📦 Code signing configured
- 📦 Auto-update mechanism
- 📦 Error tracking

---

## Next Steps After Architecture

Once architecture is set up, developers can focus on:

1. **Frontend Designer** - UI components and theming (use `electron-frontend-designer` skill)
2. **Frontend Developer** - React components and state management (use `electron-frontend-developer` skill)
3. **Backend Developer** - Services and API integration (use `electron-backend-developer` skill)

---

**Last Updated:** 2025-12-28
**Skill Version:** 1.1
