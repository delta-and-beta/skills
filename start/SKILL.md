---
name: start
description: Launch the Adobe RTCDP Tooling Electron development server. Use when the user asks to start the app, run the dev server, or launch the application in development mode for the Adobe RTCDP project.
---

# Start Development Server

## Overview

Launches the Electron development server for the Adobe RTCDP Tooling application using `npm run dev`.

## Usage

When this skill is invoked, run the following command:

```bash
npm run dev
```

This command:
- Starts the Vite dev server with hot-reload
- Launches the Electron app with DevTools open
- Enables live code updates during development

## Expected Behavior

The command will:
1. Start the Vite development server (typically on port 5173)
2. Launch the Electron window (1400x900px)
3. Open with DevTools for debugging
4. Display "Adobe RTCDP Tooling" application

The process runs in the foreground. Press Ctrl+C to stop the server.
