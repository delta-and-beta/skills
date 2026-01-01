# Delta & Beta Skills Collection

Claude Code skills for AI-assisted development. Each skill provides specialized workflows, patterns, and domain knowledge.

## Installation

Copy skill folders to `~/.claude/skills/` or install via Claude Code:

```bash
# Clone and symlink
git clone https://github.com/delta-and-beta/skills.git
ln -s $(pwd)/skills/* ~/.claude/skills/
```

## Available Skills

### MCP Development

| Skill | Description |
|-------|-------------|
| **[mcp-builder](./mcp-builder)** | Build production-ready MCP servers with security, caching, retry logic |

### Electron Development

| Skill | Description |
|-------|-------------|
| **[electron-architect](./electron-architect)** | Project setup, build pipeline, architectural decisions |
| **[electron-backend-developer](./electron-backend-developer)** | Service layer, API integration, data persistence |
| **[electron-frontend-designer](./electron-frontend-designer)** | UI/UX design, component libraries, theming |
| **[electron-frontend-developer](./electron-frontend-developer)** | React components, state management, UI data flow |
| **[electron-to-swift](./electron-to-swift)** | Migrate Electron apps to native Swift/SwiftUI |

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

Each skill follows this structure:

```
skill-name/
├── SKILL.md           # Required: Frontmatter + instructions
└── references/        # Optional: Detailed documentation
    ├── patterns.md
    └── examples.md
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

## License

MIT
