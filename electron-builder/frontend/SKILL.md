---
name: electron-frontend-developer
description: Expert guidance for React component development in Electron applications, including tab layout systems, state management, service subscriptions, and UI data flow. Use this skill when implementing React components, managing component state, integrating with backend services, building reusable UI patterns, or handling user interactions in Electron desktop applications.
---

# Electron Frontend Developer

Expert guidance for building React components and managing state in Electron applications.

## Overview

Battle-tested patterns for React development in Electron: standardized tab layouts, state management, service integration, and UI data flow.

## When to Use This Skill

Use when: (1) Implementing React components and tabs, (2) Managing component state, (3) Integrating with API services, (4) Building reusable UI patterns, (5) Handling service subscriptions, (6) Implementing drawers/panels.

## Core Capabilities

### 1. Tab Layout Component System

**Standard tab structure:**
```tsx
import { TabLayout, TabHeader, TabToolbar, RefreshButton } from '@/components/layout'

export function DataTab() {
  const [loading, setLoading] = useState(false)
  const [data, setData] = useState([])

  return (
    <TabLayout>
      <TabHeader
        icon={Database}
        title="Data"
        subtitle={`${data.length} items`}
        actions={<RefreshButton onClick={loadData} loading={loading} />}
      />

      <TabToolbar
        left={<Input placeholder="Search..." />}
        right={<Button>+ New</Button>}
      />

      <div className="flex-1 overflow-auto custom-scrollbar min-h-0">
        <DataTable data={data} />
      </div>
    </TabLayout>
  )
}
```

**Critical pattern:** Always use `min-h-0` on flex-1 containers to prevent overflow.

See `references/tab-patterns.md` for complete guide.

---

### 2. Root-Level Config State

**App.tsx pattern:**
```tsx
function App() {
  const [config, setConfig] = useState<AuthConfig>({
    baseUrl: '',
    accessToken: '',
  })

  // Sync to services
  useEffect(() => {
    apiService.setConfig(config)
    storageService.saveSession(config)
  }, [config])

  // Auto-load on mount
  useEffect(() => {
    const saved = storageService.loadSession()
    if (saved) setConfig(saved)
  }, [])

  return (
    <>
      <Sidebar config={config} onConfigChange={setConfig} />
      <CurrentTab />
    </>
  )
}
```

See `references/state-management.md` for patterns.

---

### 3. Service Subscription Pattern

**Subscribe to service events:**
```tsx
function RequestLogTab() {
  const [logs, setLogs] = useState<RequestLogEntry[]>([])

  useEffect(() => {
    const handleNewLog = (entry: RequestLogEntry) => {
      setLogs(prev => [...prev, entry])
    }

    apiService.onRequestLog(handleNewLog)

    // Cleanup on unmount
    return () => apiService.offRequestLog(handleNewLog)
  }, [])

  return <LogViewer logs={logs} />
}
```

**Key points:** Always cleanup subscriptions to prevent memory leaks.

See `references/service-integration.md`.

---

### 4. Resizable Drawer Inspector

**List/detail pattern:**
```tsx
export function DataTab() {
  const [selectedItem, setSelectedItem] = useState(null)
  const [drawerWidth, setDrawerWidth] = useState(400)

  return (
    <div className="flex-1 flex overflow-hidden">
      <div className="flex-1 overflow-auto">
        <Table onRowClick={setSelectedItem} />
      </div>

      <DrawerInspector
        isOpen={!!selectedItem}
        onClose={() => setSelectedItem(null)}
        title={selectedItem?.name}
        width={drawerWidth}
        onWidthChange={setDrawerWidth}
      >
        <DetailView item={selectedItem} />
      </DrawerInspector>
    </div>
  )
}
```

See `references/drawer-pattern.md`.

---

### 5. Auto-Load Session

**Initialize app with saved session:**
```tsx
useEffect(() => {
  const initializeApp = async () => {
    const saved = storageService.loadSession()
    if (saved) {
      setConfig(saved)
      apiService.setConfig(saved)

      try {
        await apiService.testConnection()
        setIsConnected(true)
      } catch (error) {
        setIsConnected(false)
      }
    }
  }

  initializeApp()
}, [])
```

---

## Development Workflow

**Day 1: Components (8h)**
- Set up layout components (TabLayout, TabHeader)
- Implement root App with state
- Setup routing/view switching
- Implement session auto-load

**Day 2: Features (8h)**
- Implement data fetching
- Add loading states
- Create search/filter toolbars
- Add error handling + toasts

**Day 3: Advanced (6h)**
- Implement drawer inspector
- Subscribe to service events
- Add real-time updates
- Implement keyboard shortcuts

---

## Common Pitfalls

❌ **Forgetting `min-h-0`** → Overflow breaks scroll containers
❌ **Memory leaks** → Always cleanup useEffect subscriptions
❌ **Prop drilling** → Use service singletons instead
❌ **Re-rendering entire lists** → Use React.memo for rows

---

## Resources

### references/
- **tab-patterns.md** - Complete tab layout guide
- **state-management.md** - State patterns
- **service-integration.md** - Service subscription patterns
- **drawer-pattern.md** - Detail panel implementation

---

**Last Updated:** 2025-12-24
