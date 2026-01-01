# Service Integration Patterns

## Service Subscription Pattern

**Problem:** UI doesn't update when service state changes (e.g., after importing data).

**Solution:** Subscribe to service events and update local state.

### Basic Subscription

```typescript
// Service (src/services/receipts.ts)
export class ReceiptService {
  private receipts: Receipt[] = []
  private listeners = new Set<(receipts: Receipt[]) => void>()

  // Subscribe to changes
  onReceiptsChange(callback: (receipts: Receipt[]) => void) {
    this.listeners.add(callback)
    // Return unsubscribe function
    return () => this.listeners.delete(callback)
  }

  // Notify all listeners
  private notifyListeners() {
    this.listeners.forEach(listener => listener(this.receipts))
  }

  // Example: Import receipt
  async importReceipt(data: ReceiptData): Promise<Receipt> {
    const receipt = await window.electronAPI.importReceipt(data)
    this.receipts.push(receipt)
    this.notifyListeners()  // ✅ UI updates automatically
    return receipt
  }

  async loadReceipts(): Promise<Receipt[]> {
    this.receipts = await window.electronAPI.loadReceipts()
    return this.receipts
  }
}

export const receiptService = new ReceiptService()
```

### Using in React Component

```typescript
function ReceiptsList() {
  const [receipts, setReceipts] = useState<Receipt[]>([])
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    // Subscribe to service updates
    const unsubscribe = receiptService.onReceiptsChange((updatedReceipts) => {
      setReceipts(updatedReceipts)
    })

    // Initial load
    receiptService.loadReceipts()
      .then(setReceipts)
      .finally(() => setLoading(false))

    // ✅ Cleanup on unmount (prevents memory leaks)
    return unsubscribe
  }, [])

  const handleImport = async (file: File) => {
    // Import triggers service update → subscription fires → UI updates
    await receiptService.importReceipt({
      imagePath: file.path,
      merchantName: 'Merchant',
    })
    // No manual setReceipts needed! Subscription handles it
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <button onClick={() => document.getElementById('file-input')?.click()}>
        Import Receipt
      </button>
      <input
        id="file-input"
        type="file"
        accept="image/*"
        onChange={(e) => e.target.files?.[0] && handleImport(e.target.files[0])}
        style={{ display: 'none' }}
      />

      {receipts.map(receipt => (
        <ReceiptCard key={receipt.id} receipt={receipt} />
      ))}
    </div>
  )
}
```

## Event-Based Updates

**For real-time updates from Electron:**

```typescript
// Preload script
contextBridge.exposeInMainWorld('electronAPI', {
  importReceipt: (data) => ipcRenderer.invoke('import-receipt', data),
  onReceiptImported: (callback) => {
    ipcRenderer.on('receipt-imported', (_, receipt) => callback(receipt))
  },
  removeReceiptImportedListener: () => {
    ipcRenderer.removeAllListeners('receipt-imported')
  },
})

// Main process
ipcMain.handle('import-receipt', async (event, data) => {
  const receipt = await importReceiptToDB(data)
  // Notify all windows
  event.sender.send('receipt-imported', receipt)
  return receipt
})

// React component
useEffect(() => {
  const handleReceiptImported = (receipt: Receipt) => {
    setReceipts(prev => [...prev, receipt])
  }

  window.electronAPI.onReceiptImported(handleReceiptImported)

  return () => {
    window.electronAPI.removeReceiptImportedListener()
  }
}, [])
```

## Image Loading in Electron

**Problem:** Images don't load due to security restrictions.

**Solution 1: Use file:// protocol**

```typescript
// Service
export class ReceiptService {
  getImageURL(receipt: Receipt): string {
    if (!receipt.imagePath) return ''

    // Electron allows file:// protocol
    const absolutePath = path.isAbsolute(receipt.imagePath)
      ? receipt.imagePath
      : path.join(window.electronAPI.getUserDataPath(), receipt.imagePath)

    return `file://${absolutePath.replace(/\\/g, '/')}`
  }
}

// Component
<img
  src={receiptService.getImageURL(receipt)}
  alt={receipt.merchantName}
  onError={(e) => {
    e.currentTarget.src = '/placeholder.png'
  }}
/>
```

**Solution 2: Convert to Data URL (better for thumbnails)**

```typescript
// Preload
contextBridge.exposeInMainWorld('electronAPI', {
  loadImage: (filePath) => ipcRenderer.invoke('load-image', filePath),
})

// Main process
ipcMain.handle('load-image', async (event, filePath) => {
  const imageBuffer = await fs.promises.readFile(filePath)
  const base64 = imageBuffer.toString('base64')
  const ext = path.extname(filePath).toLowerCase()
  const mimeType = ext === '.png' ? 'image/png' : 'image/jpeg'
  return `data:${mimeType};base64,${base64}`
})

// React component
function ReceiptImage({ receipt }: { receipt: Receipt }) {
  const [imageSrc, setImageSrc] = useState('')

  useEffect(() => {
    if (receipt.imagePath) {
      window.electronAPI.loadImage(receipt.imagePath).then(setImageSrc)
    }
  }, [receipt.imagePath])

  return <img src={imageSrc} alt={receipt.merchantName} />
}
```

## Combined Solution: Complete Receipt Import Flow

```typescript
// 1. Service (src/services/receipts.ts)
export class ReceiptService {
  private receipts: Receipt[] = []
  private listeners = new Set<(receipts: Receipt[]) => void>()
  private imageCache = new Map<string, string>()

  onReceiptsChange(callback: (receipts: Receipt[]) => void) {
    this.listeners.add(callback)
    return () => this.listeners.delete(callback)
  }

  async importReceipt(file: File, data: Partial<Receipt>): Promise<Receipt> {
    // Import via IPC
    const receipt = await window.electronAPI.importReceipt({
      imagePath: file.path,
      ...data,
    })

    // Load image as data URL
    const imageDataURL = await window.electronAPI.loadImage(receipt.imagePath)
    this.imageCache.set(receipt.id, imageDataURL)

    // Update state
    this.receipts.push(receipt)
    this.notifyListeners()

    return receipt
  }

  getImageURL(receiptId: string): string {
    return this.imageCache.get(receiptId) || ''
  }

  private notifyListeners() {
    this.listeners.forEach(listener => listener(this.receipts))
  }
}

// 2. Component
function ReceiptsPage() {
  const [receipts, setReceipts] = useState<Receipt[]>([])
  const [selectedReceipt, setSelectedReceipt] = useState<Receipt | null>(null)

  useEffect(() => {
    // Subscribe to updates
    const unsubscribe = receiptService.onReceiptsChange(setReceipts)

    // Load initial data
    receiptService.loadReceipts().then(setReceipts)

    return unsubscribe
  }, [])

  const handleImport = async (file: File) => {
    try {
      const receipt = await receiptService.importReceipt(file, {
        merchantName: 'New Receipt',
        date: new Date().toISOString(),
      })

      // Automatically navigate to new receipt
      setSelectedReceipt(receipt)

      toast.success('Receipt imported successfully!')
    } catch (error) {
      toast.error('Failed to import receipt')
    }
  }

  return (
    <div className="flex h-full">
      {/* List */}
      <div className="w-64 border-r overflow-auto">
        {receipts.map(receipt => (
          <ReceiptListItem
            key={receipt.id}
            receipt={receipt}
            onClick={() => setSelectedReceipt(receipt)}
            active={selectedReceipt?.id === receipt.id}
          />
        ))}
      </div>

      {/* Detail */}
      {selectedReceipt && (
        <ReceiptDetail receipt={selectedReceipt} />
      )}
    </div>
  )
}

// 3. Receipt Detail Component
function ReceiptDetail({ receipt }: { receipt: Receipt }) {
  const imageURL = receiptService.getImageURL(receipt.id)

  return (
    <div className="flex-1 flex">
      {/* Image viewer */}
      <div className="flex-1 bg-slate-900 flex items-center justify-center">
        {imageURL ? (
          <img
            src={imageURL}
            alt={receipt.merchantName}
            className="max-w-full max-h-full object-contain"
          />
        ) : (
          <div className="text-muted-foreground">Failed to load image</div>
        )}
      </div>

      {/* Form */}
      <div className="w-96 p-6 overflow-auto">
        <ReceiptForm receipt={receipt} />
      </div>
    </div>
  )
}
```

## Memory Management

**Always cleanup subscriptions:**

```typescript
// ❌ BAD: Memory leak
useEffect(() => {
  receiptService.onReceiptsChange(setReceipts)
  // Missing cleanup!
}, [])

// ✅ GOOD: Proper cleanup
useEffect(() => {
  const unsubscribe = receiptService.onReceiptsChange(setReceipts)
  return unsubscribe  // Cleanup on unmount
}, [])
```

## Multiple Subscriptions

```typescript
useEffect(() => {
  const unsubReceipts = receiptService.onReceiptsChange(setReceipts)
  const unsubCategories = categoryService.onCategoriesChange(setCategories)

  // Cleanup both
  return () => {
    unsubReceipts()
    unsubCategories()
  }
}, [])
```
