---
name: build
description: Build the Xcode project with quiet output. Use when the user wants to compile/build the project, test if code compiles, or verify build success. Runs xcodebuild with --quiet flag showing only errors and warnings. Triggers on commands like 'build the project', 'compile', 'run build', or the /build command.
---

# Build

## Overview

Builds the Xcode project using xcodebuild with quiet output, showing only errors and warnings.

## Usage

Execute the build script:

```bash
bash scripts/build.sh
```

## What it does

- Runs `xcodebuild -scheme Receeto -destination 'platform=macOS' -quiet clean build`
- Clean build ensures fresh compilation
- Quiet mode shows only errors and warnings
- Targets macOS platform

## Expected output

- Build progress with minimal noise
- Only errors and warnings displayed
- Success message on completion
- Build time: ~3-5 minutes depending on changes

## Notes

- Requires Xcode to be installed
- Project scheme must be named "Receeto"
- Builds for macOS platform only
