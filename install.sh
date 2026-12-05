#!/bin/bash
# Builds WaterReminder, installs it to ~/Applications, and starts it at login.
set -e
cd "$(dirname "$0")"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "❌ Swift compiler not found. Install Apple's Command Line Tools first:"
  echo "   xcode-select --install"
  exit 1
fi

APP="$HOME/Applications/WaterReminder.app"
BIN="$APP/Contents/MacOS/WaterReminder"
PLIST="$HOME/Library/LaunchAgents/com.waterreminder.app.plist"

echo "🔨 Building WaterReminder (Pragathi 💛)..."
pkill -x WaterReminder 2>/dev/null || true
mkdir -p "$APP/Contents/MacOS" "$HOME/Library/LaunchAgents"
rm -rf "$APP/Contents/Resources"; mkdir -p "$APP/Contents/Resources"
cp -R Resources/. "$APP/Contents/Resources/"
swiftc -O WaterReminder.swift -o "$BIN" -target "$(uname -m)-apple-macos12.0" \
  -framework Cocoa -framework Vision -framework QuartzCore

cat > "$APP/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>WaterReminder</string>
  <key>CFBundleIdentifier</key><string>com.waterreminder.app</string>
  <key>CFBundleExecutable</key><string>WaterReminder</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1.0</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PL

cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>com.waterreminder.app</string>
  <key>ProgramArguments</key>
  <array><string>$BIN</string></array>
  <key>RunAtLoad</key><true/>
</dict>
</plist>
PL

# first install starts with Pragathi; a reinstall keeps the character you picked (💧 → Character)
defaults read com.waterreminder.app character >/dev/null 2>&1 || defaults write com.waterreminder.app character -string pragathi

launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
pkill -x WaterReminder 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"


echo "✅ WaterReminder installed and running. Look for 💧 in your menu bar."
echo "   Click 💧 → Remind me now to see it."
