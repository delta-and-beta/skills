# Electron Multi-Process Architecture

Complete guide to Electron's process architecture and secure IPC patterns.

## Process Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                     Main Process                         │
│  - Node.js runtime                                       │
│  - Full system access                                    │
│  - Window management                                     │
│  - Native APIs                                           │
└─────────────────────────────────────────────────────────┘
                            │
                            │ IPC
                            │
┌─────────────────────────────────────────────────────────┐
│                   Preload Script                         │
│  - Bridge between main and renderer                      │
│  - Limited Node.js access                                │
│  - Exposes safe APIs to renderer                         │
└─────────────────────────────────────────────────────────┘
                            │
                            │ contextBridge
                            │
┌─────────────────────────────────────────────────────────┐
│                  Renderer Process                        │
│  - Chromium runtime                                      │
│  - React/Vue/etc                                         │
│  - No Node.js access (if nodeIntegration: false)         │
│  - Uses exposed APIs from preload                        │
└─────────────────────────────────────────────────────────┘
```

## Main Process (electron/main.ts)

**Purpose:** Creates windows, manages app lifecycle, handles system operations.

```typescript
import { app, BrowserWindow, ipcMain } from 'electron'
import path from 'path'

let mainWindow: BrowserWindow | null = null

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1400,
    height: 900,
    minWidth: 1200,
    minHeight: 700,
    titleBarStyle: 'hiddenInset',  // macOS: Custom chrome
    backgroundColor: '#0f172a',     // Prevent white flash
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      nodeIntegration: false,       // ✅ Security
      contextIsolation: true,        // ✅ Security
      webSecurity: true,             // ✅ Security
      allowRunningInsecureContent: false,
    },
  })

  // Development vs Production
  if (process.env.VITE_DEV_SERVER_URL) {
    mainWindow.loadURL(process.env.VITE_DEV_SERVER_URL)
    mainWindow.webContents.openDevTools()
  } else {
    mainWindow.loadFile(path.join(__dirname, '../dist/index.html'))
  }

  mainWindow.on('closed', () => {
    mainWindow = null
  })
}

// App lifecycle
app.whenReady().then(createWindow)

app.on('window-all-closed', () => {
  if (process.platform !== 'darwin') {
    app.quit()
  }
})

app.on('activate', () => {
  if (BrowserWindow.getAllWindows().length === 0) {
    createWindow()
  }
})

// IPC handlers
ipcMain.handle('get-app-version', () => {
  return app.getVersion()
})

ipcMain.handle('open-file-dialog', async () => {
  const { dialog } = await import('electron')
  const result = await dialog.showOpenDialog(mainWindow!, {
    properties: ['openFile']
  })
  return result.filePaths
})
```

## Preload Script (electron/preload.ts)

**Purpose:** Safely expose Node.js APIs to renderer process.

```typescript
import { contextBridge, ipcRenderer } from 'electron'

// Expose protected methods to renderer
contextBridge.exposeInMainWorld('electronAPI', {
  // Version info
  getAppVersion: () => ipcRenderer.invoke('get-app-version'),

  // File system (safe)
  openFileDialog: () => ipcRenderer.invoke('open-file-dialog'),

  // Event listeners (one-way communication)
  onUpdateAvailable: (callback: (version: string) => void) => {
    ipcRenderer.on('update-available', (_, version) => callback(version))
  },

  // Remove listener
  removeUpdateListener: () => {
    ipcRenderer.removeAllListeners('update-available')
  },
})

// TypeScript types for renderer
export interface ElectronAPI {
  getAppVersion: () => Promise<string>
  openFileDialog: () => Promise<string[]>
  onUpdateAvailable: (callback: (version: string) => void) => void
  removeUpdateListener: () => void
}

declare global {
  interface Window {
    electronAPI: ElectronAPI
  }
}
```

## Using IPC in Renderer

```typescript
// In React component
import { useEffect, useState } from 'react'

function App() {
  const [version, setVersion] = useState('')

  useEffect(() => {
    // Get app version
    window.electronAPI.getAppVersion().then(setVersion)

    // Listen for updates
    window.electronAPI.onUpdateAvailable((newVersion) => {
      console.log('Update available:', newVersion)
    })

    // Cleanup
    return () => {
      window.electronAPI.removeUpdateListener()
    }
  }, [])

  const handleOpenFile = async () => {
    const files = await window.electronAPI.openFileDialog()
    console.log('Selected files:', files)
  }

  return (
    <div>
      <p>Version: {version}</p>
      <button onClick={handleOpenFile}>Open File</button>
    </div>
  )
}
```

## Security Best Practices

### 1. Disable Node Integration
```typescript
webPreferences: {
  nodeIntegration: false,  // ✅ Never enable this
}
```

**Why:** Prevents renderer from directly accessing Node.js APIs, reducing attack surface.

### 2. Enable Context Isolation
```typescript
webPreferences: {
  contextIsolation: true,  // ✅ Always enable this
}
```

**Why:** Isolates preload script context from renderer, preventing access to Electron internals.

### 3. Validate IPC Input
```typescript
// ❌ BAD: No validation
ipcMain.handle('execute-command', async (event, command) => {
  exec(command)  // Command injection risk!
})

// ✅ GOOD: Whitelist validation
const ALLOWED_COMMANDS = ['git status', 'npm version']

ipcMain.handle('execute-command', async (event, command) => {
  if (!ALLOWED_COMMANDS.includes(command)) {
    throw new Error('Unauthorized command')
  }
  exec(command)
})
```

### 4. Content Security Policy
```typescript
// In main process
session.defaultSession.webRequest.onHeadersReceived((details, callback) => {
  callback({
    responseHeaders: {
      ...details.responseHeaders,
      'Content-Security-Policy': [
        "default-src 'self'",
        "script-src 'self'",
        "style-src 'self' 'unsafe-inline'",
        "img-src 'self' data: https:",
        "font-src 'self' data:",
      ].join('; ')
    }
  })
})
```

### 5. Sanitize External URLs
```typescript
// ❌ BAD: Direct shell opening
ipcMain.handle('open-url', async (event, url) => {
  shell.openExternal(url)  // XSS risk!
})

// ✅ GOOD: URL validation
ipcMain.handle('open-url', async (event, url) => {
  const parsed = new URL(url)

  // Whitelist domains
  const allowedDomains = ['github.com', 'npmjs.com']
  if (!allowedDomains.includes(parsed.hostname)) {
    throw new Error('Unauthorized domain')
  }

  shell.openExternal(url)
})
```

## Common IPC Patterns

### Pattern 1: Request-Response
```typescript
// Main process
ipcMain.handle('fetch-data', async (event, id) => {
  const data = await database.get(id)
  return data
})

// Renderer
const data = await window.electronAPI.fetchData('123')
```

### Pattern 2: Event Streaming
```typescript
// Main process
function startMonitoring() {
  setInterval(() => {
    mainWindow?.webContents.send('data-update', {
      timestamp: Date.now(),
      value: Math.random()
    })
  }, 1000)
}

// Renderer
useEffect(() => {
  window.electronAPI.onDataUpdate((data) => {
    setRealtimeData(data)
  })

  return () => window.electronAPI.removeDataUpdateListener()
}, [])
```

### Pattern 3: Bi-directional Communication
```typescript
// Main process
ipcMain.handle('start-task', async (event, taskId) => {
  const task = new LongRunningTask(taskId)

  task.on('progress', (percent) => {
    event.sender.send('task-progress', { taskId, percent })
  })

  return task.start()
})

// Renderer
const taskId = await window.electronAPI.startTask('my-task')

window.electronAPI.onTaskProgress(({ taskId, percent }) => {
  setProgress(percent)
})
```

## Performance Considerations

### 1. Minimize IPC Calls
```typescript
// ❌ BAD: Multiple IPC calls
for (const id of ids) {
  const data = await window.electronAPI.fetchData(id)
}

// ✅ GOOD: Batch request
const allData = await window.electronAPI.fetchDataBatch(ids)
```

### 2. Avoid Large Data Transfer
```typescript
// ❌ BAD: Send large buffer over IPC
ipcMain.handle('process-image', async (event, imageBuffer) => {
  // imageBuffer could be 10MB+
})

// ✅ GOOD: Use file paths
ipcMain.handle('process-image', async (event, filePath) => {
  const imageBuffer = await fs.readFile(filePath)
  // Process in main process
})
```

### 3. Debounce Frequent Events
```typescript
// Renderer
const debouncedSave = debounce(async (data) => {
  await window.electronAPI.saveData(data)
}, 1000)

// Call frequently, only saves every 1s
onDataChange(debouncedSave)
```

## Debugging IPC

```typescript
// Enable IPC debugging
if (process.env.NODE_ENV === 'development') {
  // Log all IPC messages
  ipcMain.on('*', (event, channel, ...args) => {
    console.log('[IPC]', channel, args)
  })
}
```

## Reference Links

- [Electron IPC Tutorial](https://www.electronjs.org/docs/latest/tutorial/ipc)
- [Electron Security Checklist](https://www.electronjs.org/docs/latest/tutorial/security)
- [Context Isolation](https://www.electronjs.org/docs/latest/tutorial/context-isolation)
