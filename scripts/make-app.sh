#!/bin/bash
# Builds dist/Counted.app from the Swift package.
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release --product Counted
APP="dist/Counted.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/Counted "$APP/Contents/MacOS/Counted"
# Recorded voices, if any have been made (scripts/voices.py). The game is silent where a line has none.
if ls Assets/Voice/*.mp3 >/dev/null 2>&1; then
    mkdir -p "$APP/Contents/Resources/Voice"
    cp Assets/Voice/*.mp3 "$APP/Contents/Resources/Voice/"
fi
# Music, if any has been made (scripts/music.py).
if ls Assets/Music/*.mp3 >/dev/null 2>&1; then
    mkdir -p "$APP/Contents/Resources/Music"
    cp Assets/Music/*.mp3 "$APP/Contents/Resources/Music/"
fi
# The icon (scripts/icon.py draws it).
if [[ -f Assets/Icon/AppIcon.icns ]]; then
    mkdir -p "$APP/Contents/Resources"
    cp Assets/Icon/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Counted</string>
  <key>CFBundleIdentifier</key><string>local.counted</string>
  <key>CFBundleExecutable</key><string>Counted</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
echo "Built $APP"
