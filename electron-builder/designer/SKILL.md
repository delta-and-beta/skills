---
name: electron-frontend-designer
description: Expert guidance for UI/UX design in Electron applications, including component libraries (shadcn/ui), dark mode themes, custom styling, and platform-specific UI patterns. Use this skill when designing visual interfaces, setting up design systems, configuring themes, creating component styles, or ensuring accessibility and platform-native UX for Electron desktop applications.
---

# Electron Frontend Designer

Expert guidance for creating beautiful, accessible, and platform-native user interfaces in Electron applications.

## Overview

This skill provides battle-tested UI/UX patterns for Electron applications, covering design systems (shadcn/ui + Tailwind), dark mode theming, platform-specific UI (macOS window chrome), component styling, and accessibility. Extracted from production Electron apps.

## When to Use This Skill

Use when: (1) Setting up design systems, (2) Configuring dark mode themes, (3) Designing platform-specific UI (macOS draggable windows), (4) Creating accessible component styles, (5) Customizing scrollbars and browser chrome, (6) Ensuring WCAG compliance.

## Core Capabilities

### 1. shadcn/ui Component Library Setup

```bash
# Initialize shadcn/ui
npx shadcn-ui@latest init

# Add core components
npx shadcn-ui@latest add button input select table dialog toast tooltip switch checkbox
```

**Why shadcn/ui:** Accessible by default, fully customizable (copy-paste), dark mode ready, TypeScript support.

See `references/component-library.md` for complete catalog.

---

### 2. Dark Mode Theme (CSS Variables)

**src/index.css:**
```css
@layer base {
  :root {
    --background: 222.2 84% 4.9%;      /* Dark slate */
    --foreground: 210 40% 98%;          /* Light text */
    --primary: 217.2 91.2% 59.8%;       /* Blue accent */
    --muted: 217.2 32.6% 17.5%;
    --border: 217.2 32.6% 17.5%;
    --ring: 224.3 76.3% 48%;
    --radius: 0.5rem;
  }
}
```

Usage: `className="bg-background text-foreground"`

See `references/theming.md` for complete color system.

---

### 3. macOS Window Chrome (Draggable Header)

**electron/main.ts:**
```typescript
new BrowserWindow({
  titleBarStyle: 'hiddenInset',  // Hide title bar, show traffic lights
  trafficLightPosition: { x: 10, y: 10 },
})
```

**TabHeader.tsx:**
```tsx
<div style={{ WebkitAppRegion: 'drag' }}>
  <h1>Title</h1>
  <div style={{ WebkitAppRegion: 'no-drag' }}>
    <Button>Action</Button>  {/* NOT draggable */}
  </div>
</div>
```

See `references/platform-ux.md` for Windows/Linux patterns.

---

### 4. Custom Scrollbars

**src/index.css:**
```css
.custom-scrollbar::-webkit-scrollbar {
  width: 8px;
  height: 8px;
}

.custom-scrollbar::-webkit-scrollbar-thumb {
  background: hsl(var(--muted));
  border-radius: 4px;
}
```

Usage: `className="overflow-auto custom-scrollbar"`

---

### 5. Layout Component Design System

**Visual Hierarchy:**
```
┌────────────────────────────────────┐
│ Title              [Refresh]       │ ← TabHeader (64px, draggable)
├────────────────────────────────────┤
│ Search... [Filter]   [+ New]       │ ← TabToolbar (56px, optional)
├────────────────────────────────────┤
│ Content Area (scrollable)          │
└────────────────────────────────────┘
```

**Specifications:**
- TabHeader: `h-16 px-6 py-4 border-b`
- TabToolbar: `h-14 px-4 border-b bg-card`
- Content: `flex-1 overflow-auto custom-scrollbar min-h-0`

See `references/layout-patterns.md` for complete specs.

---

### 6. Accessibility Checklist

- ✅ Color contrast: 4.5:1 minimum (test with WebAIM)
- ✅ Focus indicators: Visible outlines on all interactive elements
- ✅ Keyboard navigation: All features accessible via keyboard
- ✅ ARIA labels: On all icon-only buttons
- ✅ Semantic HTML: Proper heading hierarchy

**Focus states:**
```css
.focus-visible:focus {
  outline: 2px solid hsl(var(--ring));
  outline-offset: 2px;
}
```

See `references/accessibility.md` for WCAG AA checklist.

---

## Design Workflow

**Day 1: Design System (8h)**
- Install shadcn/ui + Tailwind
- Configure dark theme colors
- Create typography scale
- Document spacing (4px grid)

**Day 2: Components (8h)**
- Style Button, Input, Select variants
- Design custom scrollbars
- Create form validation states
- Test with screen reader

**Day 3: Layouts (4h)**
- Design TabHeader/TabToolbar
- Create DrawerInspector panel
- Setup icon system (Lucide React)
- Test macOS window dragging

---

## Common Pitfalls

❌ **Insufficient contrast** → Test with WebAIM (4.5:1 min)
❌ **No focus indicators** → Use `focus-visible` with outlines
❌ **Inconsistent spacing** → Use 4px grid system
❌ **Breaking dragging** → Use `WebkitAppRegion: 'no-drag'` on buttons

---

## Resources

### references/
- **component-library.md** - shadcn/ui catalog
- **theming.md** - Color system guide
- **layout-patterns.md** - Layout specs
- **accessibility.md** - WCAG checklist
- **platform-ux.md** - macOS/Windows/Linux patterns

### assets/
- **design-tokens.json** - Design tokens for tools
- **icon-library/** - SVG icon set

---

**Last Updated:** 2025-12-24
