#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="$HOME/.local/share/hide-live-activity-bar"
BIN_PATH="$INSTALL_DIR/HideLiveActivityBar.app/Contents/MacOS/HideLiveActivityBar"
LABEL="com.local.hide-live-activity-bar"
PLIST_PATH="$HOME/Library/LaunchAgents/$LABEL.plist"
UID_NUM="$(id -u)"

launchctl bootout "gui/$UID_NUM/$LABEL" 2>/dev/null || true
rm -f "$PLIST_PATH"

if [[ "${1:-}" == "--restore" && -x "$BIN_PATH" ]]; then
    "$BIN_PATH" --restore || true
fi

rm -rf "$INSTALL_DIR"
echo "LaunchAgent and app removed: $LABEL"
