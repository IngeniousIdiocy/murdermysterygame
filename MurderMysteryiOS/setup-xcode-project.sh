#!/bin/bash

# Murder Mystery iOS - Xcode Project Setup Script
# This script creates an Xcode project using xcodegen (if available)
# or provides instructions for manual setup.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_NAME="MurderMystery"

echo "Murder Mystery iOS - Project Setup"
echo "==================================="
echo ""

# Check if xcodegen is available
if command -v xcodegen &> /dev/null; then
    echo "Found xcodegen, generating project..."

    # Create project.yml for xcodegen
    cat > "$SCRIPT_DIR/project.yml" << 'EOF'
name: MurderMystery
options:
  bundleIdPrefix: com.murdermystery
  deploymentTarget:
    iOS: "26.0"
  xcodeVersion: "26.0"
  generateEmptyDirectories: true

settings:
  base:
    SWIFT_VERSION: "6.0"
    TARGETED_DEVICE_FAMILY: "1,2"
    SUPPORTS_MACCATALYST: false

targets:
  MurderMystery:
    type: application
    platform: iOS
    sources:
      - path: MurderMystery
        excludes:
          - "Resources/Mysteries/**/*.md"
          - "Resources/Mysteries/**/*.json"
    resources:
      - path: MurderMystery/Resources/Mysteries
        buildPhase: resources
    settings:
      INFOPLIST_FILE: MurderMystery/Info.plist
      PRODUCT_BUNDLE_IDENTIFIER: com.murdermystery.app
      ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
    info:
      path: MurderMystery/Info.plist
EOF

    cd "$SCRIPT_DIR"
    xcodegen generate

    echo ""
    echo "Project generated successfully!"
    echo "Open MurderMystery.xcodeproj in Xcode 26"

else
    echo "xcodegen not found."
    echo ""
    echo "To install xcodegen:"
    echo "  brew install xcodegen"
    echo ""
    echo "Or create the project manually in Xcode 26:"
    echo ""
    echo "1. File > New > Project > iOS > App"
    echo "2. Product Name: MurderMystery"
    echo "3. Interface: SwiftUI"
    echo "4. Language: Swift"
    echo "5. Minimum Deployment: iOS 26.0"
    echo ""
    echo "6. Delete the auto-generated ContentView.swift"
    echo "7. Add all .swift files from MurderMystery/ folder"
    echo "8. Drag Resources/Mysteries as folder reference (blue folder)"
    echo ""
    echo "See README.md for detailed instructions."
fi
