# Electron to Swift API Mapping

Complete translation guide from Electron/Web APIs to Swift equivalents.

## Window Management

| Electron | Swift (macOS) | Swift (iOS) |
|----------|---------------|-------------|
| `BrowserWindow` | `NSWindow` | `UIWindow` |
| `new BrowserWindow({width, height})` | `NSWindow(contentRect:)` | `UIWindow(frame:)` |
| `win.loadURL(url)` | `WKWebView` or native views | `WKWebView` or native views |
| `win.show()` / `win.hide()` | `window.makeKeyAndOrderFront(nil)` | `window.isHidden` |
| `win.minimize()` | `window.miniaturize(nil)` | N/A |
| `win.maximize()` | `window.zoom(nil)` | N/A |
| `win.close()` | `window.close()` | `window.isHidden = true` |
| `win.setTitle(title)` | `window.title = title` | N/A (use navigation) |
| `win.getBounds()` | `window.frame` | `window.frame` |

## IPC (Inter-Process Communication)

| Electron | Swift |
|----------|-------|
| `ipcMain.on(channel, handler)` | `NotificationCenter.default.addObserver` |
| `ipcRenderer.send(channel, data)` | `NotificationCenter.default.post` |
| `ipcMain.handle(channel, handler)` | Combine Publisher/Subscriber |
| `ipcRenderer.invoke(channel, data)` | `async` function call |
| Context Bridge | Direct Swift module imports |

### Swift Pattern: NotificationCenter
```swift
// Sending
NotificationCenter.default.post(
    name: .receiptUpdated,
    object: nil,
    userInfo: ["id": receiptId]
)

// Receiving
NotificationCenter.default.addObserver(
    forName: .receiptUpdated,
    object: nil,
    queue: .main
) { notification in
    let id = notification.userInfo?["id"] as? String
}
```

### Swift Pattern: Combine
```swift
// Publisher
let receiptSubject = PassthroughSubject<Receipt, Never>()

// Subscriber
receiptSubject
    .receive(on: DispatchQueue.main)
    .sink { receipt in
        // Handle receipt
    }
    .store(in: &cancellables)
```

## Storage

| Electron/Web | Swift | Use Case |
|--------------|-------|----------|
| `localStorage.setItem(key, value)` | `UserDefaults.standard.set(value, forKey:)` | Simple key-value |
| `localStorage.getItem(key)` | `UserDefaults.standard.object(forKey:)` | Simple key-value |
| `@AppStorage("key")` | SwiftUI binding to UserDefaults | SwiftUI views |
| `sessionStorage` | In-memory dictionary | Temp session data |
| IndexedDB | SwiftData / CoreData | Structured data |
| SQLite (via better-sqlite3) | SQLite.swift or GRDB | Direct SQL |
| Electron-store | `@AppStorage` or custom Codable | App preferences |

### SwiftData Example
```swift
// Model (replaces IndexedDB schema)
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

// Query
@Query(sort: \Receipt.date, order: .reverse) 
var receipts: [Receipt]
```

## File System

| Electron (fs) | Swift (FileManager) |
|---------------|---------------------|
| `fs.readFile(path)` | `FileManager.default.contents(atPath:)` |
| `fs.writeFile(path, data)` | `data.write(to: url)` |
| `fs.readdir(path)` | `FileManager.default.contentsOfDirectory(at:)` |
| `fs.mkdir(path)` | `FileManager.default.createDirectory(at:)` |
| `fs.unlink(path)` | `FileManager.default.removeItem(at:)` |
| `fs.exists(path)` | `FileManager.default.fileExists(atPath:)` |
| `fs.stat(path)` | `FileManager.default.attributesOfItem(atPath:)` |
| `fs.rename(old, new)` | `FileManager.default.moveItem(at:to:)` |
| `fs.copyFile(src, dest)` | `FileManager.default.copyItem(at:to:)` |
| `path.join(...)` | `URL(fileURLWithPath:).appendingPathComponent()` |
| `app.getPath('userData')` | `FileManager.default.urls(for: .applicationSupportDirectory)` |
| `app.getPath('documents')` | `FileManager.default.urls(for: .documentDirectory)` |

### Async File Operations
```swift
// Electron
const data = await fs.promises.readFile(path)

// Swift
func readFile(at url: URL) async throws -> Data {
    try await withCheckedThrowingContinuation { continuation in
        DispatchQueue.global().async {
            do {
                let data = try Data(contentsOf: url)
                continuation.resume(returning: data)
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
```

## Networking

| Electron/Web | Swift |
|--------------|-------|
| `fetch(url)` | `URLSession.shared.data(from:)` |
| `fetch(url, {method: 'POST', body})` | `URLSession.shared.data(for: URLRequest)` |
| `axios.get(url)` | `URLSession.shared.data(from:)` |
| WebSocket | `URLSessionWebSocketTask` |
| `electron-fetch` | `URLSession` |

### URLSession Example
```swift
// GET
let (data, response) = try await URLSession.shared.data(from: url)

// POST with JSON
var request = URLRequest(url: url)
request.httpMethod = "POST"
request.setValue("application/json", forHTTPHeaderField: "Content-Type")
request.httpBody = try JSONEncoder().encode(payload)
let (data, response) = try await URLSession.shared.data(for: request)
```

## UI Components

| Electron/React | SwiftUI |
|----------------|---------|
| `<div>` | `VStack`, `HStack`, `ZStack` |
| `<span>` | `Text` |
| `<button onClick={}>` | `Button(action:) { }` |
| `<input type="text">` | `TextField("", text: $binding)` |
| `<input type="checkbox">` | `Toggle(isOn: $binding)` |
| `<select>` | `Picker` |
| `<img src={}>` | `Image()` or `AsyncImage(url:)` |
| `<ul>/<li>` | `List` / `ForEach` |
| `<table>` | `Table` (macOS) / `List` (iOS) |
| `<form>` | `Form` |
| `<progress>` | `ProgressView` |
| `<dialog>` | `.sheet()` / `.alert()` |
| CSS flexbox | SwiftUI stacks + `.frame()` |
| CSS grid | `LazyVGrid` / `LazyHGrid` |
| `useState()` | `@State` |
| `useEffect()` | `.onAppear()` / `.onChange()` / `.task()` |
| `useContext()` | `@Environment` / `@EnvironmentObject` |
| `useMemo()` | Computed property |
| `useCallback()` | Method reference |

## Menus

| Electron | Swift (macOS) |
|----------|---------------|
| `Menu.buildFromTemplate([])` | `NSMenu()` + `NSMenuItem()` |
| `Menu.setApplicationMenu(menu)` | Assign to `NSApp.mainMenu` |
| `menu.popup()` | `menu.popUp(positioning:at:in:)` |
| `MenuItem` with `accelerator` | `NSMenuItem` with `keyEquivalent` |

### SwiftUI Menu
```swift
Menu("Actions") {
    Button("Edit", action: edit)
    Button("Delete", role: .destructive, action: delete)
    Divider()
    Menu("Move to") {
        ForEach(folders) { folder in
            Button(folder.name) { moveTo(folder) }
        }
    }
}
```

## Dialogs

| Electron | Swift (macOS) | Swift (iOS) |
|----------|---------------|-------------|
| `dialog.showOpenDialog()` | `NSOpenPanel` | `UIDocumentPickerViewController` |
| `dialog.showSaveDialog()` | `NSSavePanel` | Share sheet |
| `dialog.showMessageBox()` | `NSAlert` | `.alert()` modifier |
| `dialog.showErrorBox()` | `NSAlert` with `.critical` | `.alert()` modifier |

### macOS File Picker
```swift
let panel = NSOpenPanel()
panel.allowsMultipleSelection = false
panel.canChooseDirectories = false
panel.allowedContentTypes = [.pdf, .image]

if panel.runModal() == .OK {
    let url = panel.url
}
```

### SwiftUI Alert
```swift
.alert("Delete Receipt?", isPresented: $showDelete) {
    Button("Cancel", role: .cancel) { }
    Button("Delete", role: .destructive) { deleteReceipt() }
} message: {
    Text("This action cannot be undone.")
}
```

## Notifications

| Electron | Swift |
|----------|-------|
| `new Notification({title, body})` | `UNUserNotificationCenter` |
| `notification.show()` | `add(request:)` |

### Swift Notification
```swift
let content = UNMutableNotificationContent()
content.title = "Receipt Processed"
content.body = "Your receipt from \(merchant) was added."

let request = UNNotificationRequest(
    identifier: UUID().uuidString,
    content: content,
    trigger: nil // Immediate
)

try await UNUserNotificationCenter.current().add(request)
```

## Shell & System

| Electron | Swift |
|----------|-------|
| `shell.openExternal(url)` | `NSWorkspace.shared.open(url)` (macOS) / `UIApplication.shared.open(url)` (iOS) |
| `shell.openPath(path)` | `NSWorkspace.shared.open(url)` |
| `shell.showItemInFolder(path)` | `NSWorkspace.shared.activateFileViewerSelecting([url])` |
| `clipboard.writeText(text)` | `NSPasteboard.general.setString(text, forType: .string)` |
| `clipboard.readText()` | `NSPasteboard.general.string(forType: .string)` |
| `globalShortcut.register()` | `NSEvent.addGlobalMonitorForEvents` |

## Tray (macOS only)

| Electron | Swift |
|----------|-------|
| `new Tray(icon)` | `NSStatusBar.system.statusItem(withLength:)` |
| `tray.setContextMenu(menu)` | `statusItem.menu = menu` |
| `tray.setImage(icon)` | `statusItem.button?.image = image` |
| `tray.setTitle(title)` | `statusItem.button?.title = title` |

## Auto-Updater

| Electron | Swift |
|----------|-------|
| `autoUpdater` | App Store automatic updates |
| Sparkle (third-party) | Sparkle framework (macOS) |

## TypeScript to Swift Type Mapping

| TypeScript | Swift |
|------------|-------|
| `string` | `String` |
| `number` | `Int`, `Double`, or `Decimal` |
| `boolean` | `Bool` |
| `Date` | `Date` |
| `null` / `undefined` | `nil` (with Optional) |
| `string \| null` | `String?` |
| `Array<T>` | `[T]` |
| `Record<string, T>` | `[String: T]` |
| `Promise<T>` | `async -> T` |
| `interface` | `struct` or `protocol` |
| `class` | `class` or `actor` |
| `enum` | `enum` |
| `type` (union) | `enum` with associated values |
| `any` | `Any` (avoid) |
| `unknown` | `Any` (avoid) |

### Interface to Struct
```typescript
// TypeScript
interface Receipt {
  id: string;
  merchant: string;
  amount: number;
  date: Date;
  items?: LineItem[];
}
```

```swift
// Swift
struct Receipt: Codable, Identifiable {
    let id: UUID
    var merchant: String
    var amount: Decimal
    var date: Date
    var items: [LineItem]?
}
```

### Union Type to Enum
```typescript
// TypeScript
type Status = 'pending' | 'processing' | 'complete' | 'error';
```

```swift
// Swift
enum Status: String, Codable {
    case pending
    case processing
    case complete
    case error
}
```
