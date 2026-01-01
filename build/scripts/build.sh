#!/bin/bash
set -e

echo "🔨 Building Receeto project..."
echo ""

# Run xcodebuild with quiet flag for macOS target
xcodebuild \
  -scheme Receeto \
  -destination 'platform=macOS' \
  -quiet \
  clean build

echo ""
echo "✅ Build completed successfully!"
