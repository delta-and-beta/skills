# Tab Layout Patterns

## Standard Tab Structure

```tsx
import { TabLayout, TabHeader, TabToolbar, RefreshButton } from '@/components/layout'
import { Database } from 'lucide-react'

export function DataTab() {
  const [loading, setLoading] = useState(false)
  const [data, setData] = useState([])

  const loadData = async () => {
    setLoading(true)
    try {
      const result = await apiService.loadData()
      setData(result)
    } finally {
      setLoading(false)
    }
  }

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
        <Table data={data} />
      </div>
    </TabLayout>
  )
}
```

## Critical Pattern: min-h-0

**Always use `min-h-0` on flex-1 containers:**

```tsx
{/* ✅ CORRECT */}
<div className="flex-1 overflow-auto min-h-0">
  <Content />
</div>

{/* ❌ WRONG: Will break scroll */}
<div className="flex-1 overflow-auto">
  <Content />
</div>
```

**Why:** Flexbox defaults to `min-height: auto`, preventing overflow scroll.

## Tab with Drawer

```tsx
export function DataTab() {
  const [selectedItem, setSelectedItem] = useState(null)
  const [drawerWidth, setDrawerWidth] = useState(400)

  return (
    <TabLayout>
      <TabHeader title="Data" />

      <div className="flex-1 flex overflow-hidden min-h-0">
        {/* Main content */}
        <div className="flex-1 overflow-auto custom-scrollbar">
          <Table onRowClick={setSelectedItem} />
        </div>

        {/* Drawer */}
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
    </TabLayout>
  )
}
```
