#!/bin/bash
# Installs MenuBarPillCover.app to ~/Applications and starts it at login via a LaunchAgent.
# Usage: curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/install.sh | bash
set -euo pipefail
REPO=hanmilLee/menubar-pill-cover
NAME=MenuBarPillCover
LABEL=io.github.hanmillee.menubar-pill-cover
APP_DIR="$HOME/Applications"
APP="$APP_DIR/$NAME.app"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

echo "Downloading the latest release..."
if curl -fsSL -o "$TMP/$NAME.zip" "https://github.com/$REPO/releases/latest/download/$NAME.zip"; then
  ditto -x -k "$TMP/$NAME.zip" "$TMP/out"
elif command -v swiftc >/dev/null; then
  echo "No release download; building from source with swiftc..."
  curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$TMP"
  bash "$TMP/menubar-pill-cover-main/build.sh"
  mkdir -p "$TMP/out" && cp -R "$TMP/menubar-pill-cover-main/build/$NAME.app" "$TMP/out/"
else
  echo "Download failed and swiftc is missing. Install the Command Line Tools (xcode-select --install) and retry." >&2
  exit 1
fi

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
mkdir -p "$APP_DIR" "$(dirname "$PLIST")"
rm -rf "$APP"
mv "$TMP/out/$NAME.app" "$APP"

cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key><array><string>$APP/Contents/MacOS/$NAME</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "Installed $APP and started it."
echo
# macOS 27.3 renamed the Accessibility permission for regular apps to "System & App Protection Override".
# The same Privacy_Accessibility link opens the right pane on every version.
IFS=. read -r MAJOR MINOR _ <<< "$(sw_vers -productVersion).0"
if [ "$MAJOR" -gt 27 ] || { [ "$MAJOR" -eq 27 ] && [ "$MINOR" -ge 3 ]; }; then PANE="System & App Protection Override"; else PANE="Accessibility"; fi
echo "One more step: allow $NAME to read the menu bar."
echo "  System Settings > Privacy & Security > $PANE > turn on $NAME"
echo "  (If it is not listed, click +, press Cmd+Shift+G, type ~/Applications and choose $NAME.app.)"
echo "The pills are covered within a second after you turn it on. No restart needed."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" || true
