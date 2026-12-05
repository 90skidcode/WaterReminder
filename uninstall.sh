#!/bin/bash
# Removes SipPal. Your kidneys will remember this.
PLIST="$HOME/Library/LaunchAgents/com.sippal.app.plist"
launchctl bootout "gui/$(id -u)" "$PLIST" 2>/dev/null || true
pkill -x SipPal 2>/dev/null || true
rm -f "$PLIST"
rm -rf "$HOME/Applications/SipPal.app"
rm -rf "$HOME/Library/Application Support/SipPal"
defaults delete com.sippal.app 2>/dev/null || true
echo "👋 SipPal removed. Stay hydrated anyway."
