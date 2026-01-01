---
name: xcode-builder
description: Build macOS/iOS Xcode projects using XcodeBuildMCP. Use when the user wants to compile, build, test, or run the project. Supports macOS apps, iOS simulator builds, and Swift packages. Triggers on commands like 'build', 'compile', 'run build', 'test', or '/xcode-builder'.
---

# Xcode Builder

## Overview

Builds Xcode projects using XcodeBuildMCP - an MCP server that provides intelligent build tools for macOS and iOS development.

## Prerequisites

Before building, ensure:
1. **Xcode is active developer directory**: Run `xcode-select -p` - should show `/Applications/Xcode.app/Contents/Developer`
2. **XcodeBuildMCP is installed**: Should be configured in `.claude.json`

If xcode-select points to CommandLineTools, the user must run:
```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```

## Build Commands

### macOS App Build

Use the XcodeBuildMCP tool for macOS builds:

```
mcp__XcodeBuildMCP__build_macos
```

Parameters:
- `scheme`: "Receeto" (or detect from project)
- `configuration`: "Debug" or "Release"
- `project` or `workspace`: Path to .xcodeproj or .xcworkspace

### iOS Simulator Build

```
mcp__XcodeBuildMCP__build_sim_name_proj
```

### Swift Package Build

For pure Swift packages without app targets:
```bash
swift build
```

### Run Tests

```
mcp__XcodeBuildMCP__test_sim_name_proj
```

Or for Swift packages:
```bash
swift test
```

## Workflow

1. **Discover project**: Use `mcp__XcodeBuildMCP__discover_projects` to find .xcodeproj/.xcworkspace
2. **List schemes**: Use `mcp__XcodeBuildMCP__list_schemes` to see available schemes
3. **Build**: Use appropriate build command based on target platform
4. **Report**: Show build status, errors, and warnings to user

## Error Handling

### Common Issues

1. **SwiftDataMacros not found**: xcode-select pointing to CommandLineTools, not Xcode.app
2. **Scheme not found**: Run discover_projects and list_schemes first
3. **Simulator not available**: Boot simulator first with `mcp__XcodeBuildMCP__boot_simulator`

### Diagnostic

Run XcodeBuildMCP diagnostic to check setup:
```bash
npx --package xcodebuildmcp@latest xcodebuildmcp-doctor
```

## Project-Specific: Receeto

For the Receeto project:
- **Scheme**: Receeto
- **Platform**: macOS (primary), iOS (secondary)
- **Build system**: Xcode project with SwiftData models
- **Note**: Cannot use `swift build` due to SwiftData macro dependencies

## Expected Output

- Build progress updates
- Errors and warnings with file locations
- Success/failure status
- Build duration
