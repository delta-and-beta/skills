# Prompt Templates

Templates for migration prompts. Copy and customize for each project.

## ADAPT_PROMPT.md

```markdown
# Swift Adaptation Task

Transform all specs in `specs/` for native Swift/SwiftUI implementation.

## Project Structure
- Constitution: {CONSTITUTION_PATH}
- Specs: {SPECS_PATH}
- Features: {FEATURE_COUNT}

## For Each Feature Folder

### 1. spec.md - PRESERVE + ANNOTATE
- Keep ALL requirements unchanged
- Add `## Swift Implementation Notes` section
- Note iOS/macOS-specific considerations
- Flag any web-only features that need alternatives

### 2. plan.md - TRANSFORM
Replace Electron architecture with Swift:
- BrowserWindow → NSWindow/UIWindow
- ipcMain/Renderer → Combine/NotificationCenter
- React/Vue → SwiftUI Views
- localStorage → UserDefaults/@AppStorage
- IndexedDB/SQLite → SwiftData/CoreData
- fs module → FileManager
- fetch/axios → URLSession
- Node.js modules → Swift packages

### 3. data-model.md - CONVERT
Convert TypeScript interfaces to Swift:
- interface → struct (value type) or @Model (persistence)
- string → String
- number → Int/Double/Decimal
- boolean → Bool
- Date → Date
- T | null → T?
- Array<T> → [T]
- Record<K,V> → [K: V]

### 4. tasks.md - REGENERATE
Create new Swift-specific tasks based on transformed plan.

### 5. contracts/ - CONVERT
- IPC contracts → Swift protocols
- API contracts → URLSession + Codable patterns

### 6. CREATE swift-mapping.md
In each feature folder, document:
- All Electron → Swift API translations for that feature
- Native framework requirements (CoreData, Combine, etc.)
- Third-party Swift packages needed
- Platform differences (iOS vs macOS)

## Completion Signal
After processing ALL features, output: "ADAPTATION_COMPLETE"
```

## IMPLEMENT_PROMPT.md

```markdown
# Swift Implementation Task

Implement features from specs/ as a native Swift app.

## Project Info
- Name: {PROJECT_NAME}
- Original Source: {ELECTRON_PATH}
- Platform: iOS 17+ / macOS 14+

## Task Execution Loop

### 1. Find Next Task
```bash
grep -r "^- \[ \]" specs/*/tasks.md | head -1
```

### 2. Read Context
For the task's feature folder, read:
- spec.md (requirements)
- plan.md (architecture)
- data-model.md (Swift types)
- swift-mapping.md (API translations)

### 3. Implement
Follow these standards:
- SwiftUI for all views
- @Observable macro for view models
- async/await for async operations
- Swift actors for shared mutable state
- @MainActor for UI updates
- MVVM architecture pattern
- Protocol-oriented design

### 4. Quality Checks
Before marking complete:
- [ ] Code compiles without warnings
- [ ] Unit tests pass
- [ ] SwiftUI previews render correctly
- [ ] No force unwraps (unless justified with comment)
- [ ] Error handling is comprehensive
- [ ] Accessibility labels added

### 5. Complete Task
- Mark done in tasks.md: `- [x] Task description`
- Commit: `git commit -m "Complete: [task description]"`
- Output: "TASK_COMPLETE"

### 6. Repeat
Continue until all tasks done, then output: "ALL_TASKS_COMPLETE"

## Code Patterns

### View Model
```swift
@Observable
final class ReceiptViewModel {
    var receipts: [Receipt] = []
    var isLoading = false
    var error: Error?
    
    @MainActor
    func loadReceipts() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            receipts = try await receiptService.fetchAll()
        } catch {
            self.error = error
        }
    }
}
```

### SwiftUI View
```swift
struct ReceiptListView: View {
    @State private var viewModel = ReceiptViewModel()
    
    var body: some View {
        List(viewModel.receipts) { receipt in
            ReceiptRow(receipt: receipt)
        }
        .task {
            await viewModel.loadReceipts()
        }
    }
}
```

### SwiftData Model
```swift
@Model
final class Receipt {
    var id: UUID
    var merchant: String
    var amount: Decimal
    var date: Date
    @Relationship var folder: Folder?
    
    init(merchant: String, amount: Decimal, date: Date) {
        self.id = UUID()
        self.merchant = merchant
        self.amount = amount
        self.date = date
    }
}
```
```

## CONSTITUTION_UPDATE.md

```markdown
# Swift Constitution Additions

Add these sections to constitution.md:

## Platform Target
- **Runtime**: Native Swift (migrated from Electron.js)
- **iOS**: 17.0+
- **macOS**: 14.0+
- **Universal**: iPhone, iPad, Mac

## Swift Technical Principles

### Architecture
- SwiftUI + MVVM pattern
- Protocol-oriented design
- Dependency injection via @Environment
- Combine for reactive data flows

### Concurrency
- async/await for all async operations
- Actors for shared mutable state
- @MainActor for UI updates
- Strict concurrency checking enabled

### Data Layer
- SwiftData for persistence (@Model)
- @Observable for view models
- @AppStorage for preferences
- Codable for JSON serialization

### UI Framework
- SwiftUI exclusively (no UIKit/AppKit unless required)
- Native controls and patterns
- SF Symbols for icons
- Dynamic Type support
- Dark mode support

### Code Quality
- SwiftLint enforcement
- Unit test coverage > 80%
- SwiftUI previews for all views
- DocC documentation for public APIs
- No force unwraps without justification

### Error Handling
- Custom Error types for domain errors
- Comprehensive do/catch blocks
- User-friendly error messages
- Logging via OSLog
```

## ELECTRON_SOURCE_REF.md

```markdown
# Electron Source Reference

## Original Project
```
{ELECTRON_PATH}
```

## Migration Date
{DATE}

## Structure
- Constitution: `{CONSTITUTION_PATH}`
- Specs: `{SPECS_PATH}` ({FEATURE_COUNT} features)

## Features Migrated
{FEATURE_LIST}

## Reference Usage
Use the original Electron source for understanding implementation logic.
Do NOT copy code patterns - translate to native Swift idioms.

## Key Differences
| Aspect | Electron | Swift |
|--------|----------|-------|
| UI | HTML/CSS/React | SwiftUI |
| State | Redux/Context | @Observable |
| IPC | ipcMain/Renderer | Direct calls |
| Storage | IndexedDB | SwiftData |
| Files | fs module | FileManager |
```
