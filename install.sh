#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_VERSION="$(tr -d '[:space:]' < "$SCRIPT_DIR/VERSION" 2>/dev/null || echo "1.0.0")"
INSTALL_DIR="$HOME/.local/share/hide-live-activity-bar"
APP_NAME="HideLiveActivityBar"
APP_BUNDLE="$INSTALL_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
BIN_PATH="$MACOS_DIR/$APP_NAME"
LABEL="com.local.hide-live-activity-bar"
PLIST_PATH="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG_DIR="$HOME/Library/Logs"
UID_NUM="$(id -u)"

mkdir -p "$HOME/Library/LaunchAgents" "$LOG_DIR" "$MACOS_DIR"

# Stop previous service instance if running before rebuilding
launchctl bootout "gui/$UID_NUM/$LABEL" 2>/dev/null || true
for _ in {1..20}; do
    if ! launchctl print "gui/$UID_NUM/$LABEL" >/dev/null 2>&1; then
        break
    fi
    sleep 0.25
done
: > "$LOG_DIR/hide-live-activity-bar.log"
: > "$LOG_DIR/hide-live-activity-bar.err.log"

echo "Building $APP_NAME.app (v$APP_VERSION)..."
(cd "$SCRIPT_DIR" && swift build -c release)
cp "$SCRIPT_DIR/.build/release/$APP_NAME" "$BIN_PATH"

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>$LABEL</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$APP_VERSION</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
EOF

SIGN_IDENTITY="${SIGN_IDENTITY:-}"
if [[ -z "$SIGN_IDENTITY" ]]; then
    SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Developer ID Application:/ { print $2; exit }')"
fi
if [[ -z "$SIGN_IDENTITY" ]]; then
    SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | awk -F'"' '/Apple Development:/ { print $2; exit }')"
fi
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
codesign --force --sign "$SIGN_IDENTITY" "$APP_BUNDLE" >/dev/null

echo "Requesting scoped access to the two required preference locations..."
echo "(Click 'Allow' in the dialogs that open)"
open -W -a "$APP_BUNDLE" --args --setup

cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$BIN_PATH</string>
        <string>--watch</string>
        <string>--startup-delay</string>
        <string>4</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/dev/null</string>
    <key>StandardErrorPath</key>
    <string>$LOG_DIR/hide-live-activity-bar.err.log</string>
</dict>
</plist>
EOF

launchctl bootstrap "gui/$UID_NUM" "$PLIST_PATH"

echo ""
echo "Service installed and started: $LABEL"
echo "App:   $APP_BUNDLE"
echo "Plist: $PLIST_PATH"
echo "Logs:  $LOG_DIR/hide-live-activity-bar.log (auto-trimmed at 100 KB)"
