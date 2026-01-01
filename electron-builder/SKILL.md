---
name: electron-builder
description: |
  Comprehensive Electron application development skillset covering architecture,
  frontend, backend, design, and native migration. Use this skill when:
  (1) Starting a new Electron project from scratch
  (2) Building desktop applications with web technologies
  (3) Setting up Electron build pipeline and configuration
  (4) Developing cross-platform desktop apps
  (5) Migrating Electron apps to native Swift/SwiftUI
  Sub-skills: architect, designer, frontend, backend, swift-migration
  Triggers: "electron app", "desktop app", "electron project", "build electron"
---

# Electron Builder Skillset

Complete toolkit for building professional Electron desktop applications.

## Skill Navigation

| Role | Skill | When to Use |
|------|-------|-------------|
| **Architect** | [architect/](architect/SKILL.md) | Project setup, build pipeline, architecture decisions |
| **Designer** | [designer/](designer/SKILL.md) | UI/UX, component libraries, theming, dark mode |
| **Frontend** | [frontend/](frontend/SKILL.md) | React components, state management, service integration |
| **Backend** | [backend/](backend/SKILL.md) | Service layer, API integration, data persistence |
| **Migration** | [swift-migration/](swift-migration/SKILL.md) | Convert Electron to native Swift/SwiftUI |

## Development Workflow

```
1. ARCHITECT → Project setup, build config, folder structure
       ↓
2. DESIGNER → Theme system, component styling, UI patterns
       ↓
3. FRONTEND → React components, state, UI logic
       ↓
4. BACKEND → Services, APIs, data layer
       ↓
5. [Optional] SWIFT-MIGRATION → Native iOS/macOS conversion
```

## Quick Start

### New Project Setup
```bash
# Use architect skill
mkdir my-electron-app && cd my-electron-app
npm init -y
npm install electron electron-builder vite react react-dom
npm install -D typescript @types/react @types/node
```

### Project Structure
```
my-electron-app/
├── src/
│   ├── main/           # Electron main process
│   │   ├── index.ts    # Entry point
│   │   └── preload.ts  # Preload scripts
│   ├── renderer/       # React frontend
│   │   ├── App.tsx
│   │   ├── components/
│   │   └── services/   # Service singletons
│   └── shared/         # Shared types/utils
├── electron-builder.yml
├── vite.config.ts
└── package.json
```

## Architecture Principles

### Multi-Process Architecture
- **Main Process**: Node.js, system access, window management
- **Renderer Process**: Chromium, React UI, sandboxed
- **Preload Scripts**: Bridge between main and renderer

### Service Singleton Pattern
```typescript
// services/ApiService.ts
class ApiService {
  private static instance: ApiService;

  static getInstance(): ApiService {
    if (!ApiService.instance) {
      ApiService.instance = new ApiService();
    }
    return ApiService.instance;
  }
}

export const apiService = ApiService.getInstance();
```

### IPC Communication
```typescript
// main/index.ts
ipcMain.handle('api:request', async (event, endpoint, options) => {
  return await apiService.request(endpoint, options);
});

// renderer/services/api.ts
export const api = {
  request: (endpoint: string, options?: RequestOptions) =>
    window.electron.invoke('api:request', endpoint, options)
};
```

## When to Use Each Skill

### Use **architect/** when:
- Setting up new Electron project
- Configuring Vite/electron-builder
- Making architectural decisions
- Setting up TypeScript configuration

### Use **designer/** when:
- Implementing dark/light mode
- Setting up shadcn/ui components
- Creating theme system
- Platform-specific UI patterns

### Use **frontend/** when:
- Building React components
- Managing component state
- Integrating with backend services
- Implementing tab/panel layouts

### Use **backend/** when:
- Creating service singletons
- Implementing API integrations
- Setting up data persistence
- Handling authentication

### Use **swift-migration/** when:
- Converting to native macOS/iOS
- Mapping Electron APIs to Swift
- Generating Swift implementation plans

## Shared Patterns

See [references/shared-patterns.md](references/shared-patterns.md) for patterns used across all skills.
