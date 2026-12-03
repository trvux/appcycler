#!/bin/sh
# Build AppCycler.app into ./build (ad-hoc signed; see README for Developer ID signing).
set -e
cd "$(dirname "$0")/.."
swift build -c release
APP=build/AppCycler.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/AppCycler "$APP/Contents/MacOS/AppCycler"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $APP"
