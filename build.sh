#----
# build.sh Features
# Clears all caches - Removes .build, DerivedData, old .app, old DMGs
# Regenerates Xcode project - Runs xcodegen generate
# Fresh clean build - Uses xcodebuild clean build to force rebuild
# Finds the built app - Uses the latest DerivedData folder
# Verifies version - Extracts and displays the version number
# Creates DMG - Packages with correct filename (e.g., md.Viewer-1.3.0.dmg)
# Usage
#   ./build.sh
# Output
#   md.Viewer-1.2.0.dmg - Ready for distribution

#!/bin/bash
set -euo pipefail

# Clear build caches
rm -rf .build
rm -rf ~/Library/Developer/Xcode/DerivedData/md.Viewer-*
rm -rf md.Viewer.app
rm -f *.dmg

# Generate Xcode project
xcodegen generate

# Build fresh
xcodebuild -project md.Viewer.xcodeproj -scheme md.Viewer -configuration Release clean build

# Find the built app
APP_PATH=$(ls -d ~/Library/Developer/Xcode/DerivedData/md.Viewer-*/Build/Products/Release/md.Viewer.app)

# Verify version
VERSION=$(plutil -p "$APP_PATH/Contents/Info.plist" | grep CFBundleShortVersionString | sed 's/.*=> "//' | sed 's/"//' | tr -d ' ')
echo "Building version: $VERSION"

# Create DMG
hdiutil create -volname "md.Viewer $VERSION" -srcfolder "$APP_PATH" -ov -format UDZO md.Viewer-$VERSION.dmg

echo "Done! Created: md.Viewer-$VERSION.dmg"
