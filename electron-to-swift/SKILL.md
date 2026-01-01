---
name: electron-to-swift
description: Migrate Electron.js apps to native Swift/SwiftUI. Use when converting Electron desktop apps to iOS/macOS native apps, adapting web-based PRDs for Swift, or translating TypeScript/JavaScript patterns to Swift. Supports projects with Spec-Kit artifacts (.specify/ or /specs folders), auto-detects project structure, transforms data models, and generates Swift implementation plans.
---

# Electron to Swift Migration

Converts Electron.js applications to native Swift/SwiftUI while preserving existing specifications.

## Quick Start

```bash
# 1. Analyze project structure
/electron-to-swift analyze /path/to/electron-app

# 2. Setup Swift project  
/electron-to-swift setup /path/to/electron-app --output ~/swift-projects/MyApp

# 3. Adapt specs for Swift
/electron-to-swift adapt

# 4. Implement
/electron-to-swift implement
```

## Project Structure Detection

The skill auto-detects these common patterns:

| Pattern | Constitution | Specs Location |
|---------|--------------|----------------|
| Standard Spec-Kit | `.specify/constitution.md` | `.specify/specs/` |
| Memory-based | `.specify/memory/constitution.md` | `specs/` at root |
| Flat | `.specify/constitution.md` | `.specify/` (flat) |

## Workflow Phases

### Phase 1: Analyze
Scan source project and report structure:
```
analyze_electron_project(path):
  1. Find constitution.md (check .specify/, .specify/memory/, root)
  2. Find specs (check specs/, .specify/specs/, .specify/features/)
  3. Inventory features: count spec.md, plan.md, tasks.md, data-model.md
  4. Report references (screenshots, HTML samples, contracts)
  5. Output structure summary
```

### Phase 2: Setup
Create Swift project with copied artifacts:
```
setup_swift_project(source, output, name):
  1. mkdir -p {output}
  2. git init
  3. Copy .specify/ if exists (templates, scripts, constitution)
  4. Copy specs/ → {output}/specs/
  5. Create ELECTRON_SOURCE_REF.md
  6. Create prompt files (see references/prompts.md)
```

### Phase 3: Adapt
Transform specs for Swift (see references/api-mapping.md for translations):
```
For each feature in specs/:
  1. spec.md: PRESERVE requirements, ADD Swift implementation notes
  2. plan.md: TRANSFORM architecture (Electron → Swift patterns)
  3. data-model.md: CONVERT TypeScript → Swift types
  4. tasks.md: REGENERATE for Swift implementation
  5. contracts/: CONVERT IPC → Swift protocols
  6. CREATE swift-mapping.md in each feature folder
```

### Phase 4: Implement
Execute tasks using Ralph Wiggum loops:
```
implement_swift(specs_path):
  1. Find next unchecked task: grep -r "^- \[ \]" specs/*/tasks.md
  2. Read context: spec.md, plan.md, swift-mapping.md
  3. Implement with SwiftUI + @Observable + async/await
  4. Write tests, verify previews
  5. Mark complete: - [x] Task
  6. Commit and repeat
```

## Swift Target Architecture

| Aspect | Requirement |
|--------|-------------|
| UI | SwiftUI (no UIKit/AppKit unless required) |
| State | @Observable macro (iOS 17+) |
| Persistence | SwiftData (@Model) |
| Async | async/await + actors |
| Architecture | MVVM + protocols |
| Min iOS | 17.0 |
| Min macOS | 14.0 |

## Key API Translations

| Electron | Swift |
|----------|-------|
| BrowserWindow | NSWindow/UIWindow |
| ipcMain/ipcRenderer | NotificationCenter/Combine |
| localStorage | UserDefaults/@AppStorage |
| IndexedDB | SwiftData/CoreData |
| fs module | FileManager |
| fetch/axios | URLSession |
| React/Vue | SwiftUI Views |

For complete mapping, see `references/api-mapping.md`.

## Commands Reference

### /electron-to-swift analyze [path]
Analyze Electron project structure. Outputs inventory of specs, features, and references.

### /electron-to-swift setup [source] --output [dest] --name [name]
Create Swift project, copy artifacts, generate prompt files.

### /electron-to-swift adapt [--feature name]
Transform specs for Swift. Optional: process single feature.

### /electron-to-swift implement [--max-iterations N]
Execute implementation loop. Default: 100 iterations.

## Integration with Spec-Kit

If Spec-Kit commands are available:
- `/speckit.constitution` - Update constitution for Swift
- `/speckit.plan` - Regenerate technical plans
- `/speckit.tasks` - Regenerate task breakdowns
- `/speckit.analyze` - Verify cross-artifact consistency

## Integration with Ralph Wiggum

For autonomous loops:
```bash
# Adapt all specs
/ralph-loop "$(cat ADAPT_PROMPT.md)" --max-iterations 20 --completion-promise "ADAPTATION_COMPLETE"

# Implement all tasks
/ralph-loop "$(cat IMPLEMENT_PROMPT.md)" --max-iterations 100 --completion-promise "ALL_TASKS_COMPLETE"
```

## Files Generated

| File | Purpose |
|------|---------|
| `ELECTRON_SOURCE_REF.md` | Reference to original source |
| `ADAPT_PROMPT.md` | Prompt for spec adaptation |
| `IMPLEMENT_PROMPT.md` | Prompt for implementation |
| `CONSTITUTION_UPDATE.md` | Swift constitution additions |
| `specs/*/swift-mapping.md` | Per-feature API translations |

## Estimation

| Project Size | Features | Duration | Cost |
|--------------|----------|----------|------|
| Small | 1-3 | 2-4 hrs | $20-50 |
| Medium | 4-10 | 4-8 hrs | $50-120 |
| Large | 10+ | 8-16 hrs | $120-250 |
