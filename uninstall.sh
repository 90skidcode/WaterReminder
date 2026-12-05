#!/bin/bash
# Removes WaterReminder. Your kidneys will remember this.
PLIST="$HOME/Library/LaunchAgents/com.waterreminder.app.plist"
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
pkill -x WaterReminder 2>/dev/null || true
rm -f "$PLIST"
rm -rf "$HOME/Applications/WaterReminder.app"
rm -rf "$HOME/Library/Application Support/WaterReminder"
defaults delete com.waterreminder.app 2>/dev/null || true
echo "👋 WaterReminder removed. Stay hydrated anyway."
