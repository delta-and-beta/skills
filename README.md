# Delta & Beta Skills Collection

Claude Code skills for AI-assisted development. Each skill provides specialized workflows, patterns, and domain knowledge.

## Installation

Copy skill folders to `~/.claude/skills/` or install via Claude Code:

```bash
# Clone and symlink all skills
git clone https://github.com/delta-and-beta/skills.git
ln -s $(pwd)/skills/* ~/.claude/skills/

# Or symlink specific skillsets
ln -s $(pwd)/skills/mcp-builder ~/.claude/skills/
ln -s $(pwd)/skills/electron-builder ~/.claude/skills/
```

## Available Skills

### MCP Development

| Skill | Description |
|-------|-------------|
| **[mcp-builder](./mcp-builder)** | Build production-ready MCP servers with security, caching, retry logic |

### Electron Development (Skillset)

The **[electron-builder](./electron-builder)** skillset groups all Electron-related skills:

```
electron-builder/
├── SKILL.md              # Coordinator & overview
├── architect/            # Project setup, build pipeline
├── designer/             # UI/UX, theming, components
├── frontend/             # React components, state
├── backend/              # Services, API, persistence
├── swift-migration/      # Native iOS/macOS conversion
└── references/
    └── shared-patterns.md
```

| Sub-Skill | Description |
|-----------|-------------|
| **[architect](./electron-builder/architect)** | Project setup, build pipeline, architectural decisions |
| **[backend](./electron-builder/backend)** | Service layer, API integration, data persistence |
| **[designer](./electron-builder/designer)** | UI/UX design, component libraries, theming |
| **[frontend](./electron-builder/frontend)** | React components, state management, UI data flow |
| **[swift-migration](./electron-builder/swift-migration)** | Migrate Electron apps to native Swift/SwiftUI |

### Build & Development

| Skill | Description |
|-------|-------------|
| **[build](./build)** | Xcode project build with quiet output |
| **[xcode-builder](./xcode-builder)** | Build macOS/iOS Xcode projects using XcodeBuildMCP |
| **[start](./start)** | Launch Electron development server |

### Design & Specification

| Skill | Description |
|-------|-------------|
| **[frontend-design](./frontend-design)** | Production-grade frontend interfaces with high design quality |
| **[spec-workflow](./spec-workflow)** | Create complete product feature specifications |

## Skill Structure

### Standard Skill
```
skill-name/
├── SKILL.md           # Required: Frontmatter + instructions
└── references/        # Optional: Detailed documentation
    └── patterns.md
```

### Grouped Skillset
```
skillset-name/
├── SKILL.md           # Coordinator: Overview & navigation
├── sub-skill-1/
│   ├── SKILL.md       # Individual skill
│   └── references/
├── sub-skill-2/
│   └── SKILL.md
└── references/        # Shared across sub-skills
    └── shared-patterns.md
```

## Creating New Skills

1. Create a folder in `~/.claude/skills/`
2. Add `SKILL.md` with YAML frontmatter:

```yaml
---
name: my-skill
description: |
  What the skill does and when to use it.
  Include specific triggers and use cases.
---

# My Skill

Instructions and patterns here...
```

3. Add reference files for detailed documentation

## Grouping Related Skills

To create a skillset with sub-skills:

1. Create parent folder with coordinator `SKILL.md`
2. Add sub-skills as subfolders with their own `SKILL.md`
3. Create `references/` for shared patterns
4. Cross-reference between skills for navigation

## License

MIT
