# Dark Mode Theme System

## CSS Variables Setup

**src/index.css:**
```css
@tailwind base;
@tailwind components;
@tailwind utilities;

@layer base {
  :root {
    /* Background */
    --background: 222.2 84% 4.9%;
    --foreground: 210 40% 98%;

    /* Cards */
    --card: 222.2 84% 4.9%;
    --card-foreground: 210 40% 98%;

    /* Primary (Brand) */
    --primary: 217.2 91.2% 59.8%;
    --primary-foreground: 222.2 47.4% 11.2%;

    /* Secondary */
    --secondary: 217.2 32.6% 17.5%;
    --secondary-foreground: 210 40% 98%;

    /* Muted */
    --muted: 217.2 32.6% 17.5%;
    --muted-foreground: 215 20.2% 65.1%;

    /* Accent */
    --accent: 217.2 32.6% 17.5%;
    --accent-foreground: 210 40% 98%;

    /* Destructive (Error) */
    --destructive: 0 62.8% 30.6%;
    --destructive-foreground: 210 40% 98%;

    /* Borders & Input */
    --border: 217.2 32.6% 17.5%;
    --input: 217.2 32.6% 17.5%;
    --ring: 224.3 76.3% 48%;

    /* Border Radius */
    --radius: 0.5rem;
  }
}
```

## Usage in Components

```tsx
<div className="bg-background text-foreground">
  <h1 className="text-primary">Title</h1>
  <p className="text-muted-foreground">Subtitle</p>
  <button className="bg-destructive text-destructive-foreground">
    Delete
  </button>
</div>
```

## Color Palette

- **Background:** Dark slate for main areas
- **Primary:** Blue accent for CTAs
- **Secondary:** Slightly lighter for secondary actions
- **Muted:** For disabled/subtle elements
- **Destructive:** Red for dangerous actions
- **Border:** Subtle borders matching dark theme

## Customizing Theme

Change HSL values in CSS variables:
```css
--primary: 142 76% 36%;  /* Change to green */
--radius: 0.25rem;        /* Smaller border radius */
```
