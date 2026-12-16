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

# An ad-hoc signed app's permission is tied to its exact build, so macOS ignores the old grant after an
# update while System Settings still shows it on. Clear it so macOS asks again cleanly.
UPDATED=
if [ -d "$APP" ] && [ "$(codesign -d -r- "$APP" 2>&1 | grep designated)" != "$(codesign -d -r- "$TMP/out/$NAME.app" 2>&1 | grep designated)" ]; then
  UPDATED=1
fi
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
[ -n "$UPDATED" ] && { tccutil reset Accessibility "$LABEL" >/dev/null 2>&1 || true; }
mkdir -p "$APP_DIR" "$(dirname "$PLIST")"
rm -rf "$APP"
mv "$TMP/out/$NAME.app" "$APP"

"$APP/Contents/MacOS/$NAME" --write-launch-agent
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "Installed $APP and started it."
echo
if [ -n "$UPDATED" ]; then
  echo "Updated. Your settings are kept, but macOS asks for the permission again after every update:"
  echo "the app is ad-hoc signed, so macOS treats each new build as a new app."
  echo
fi
# macOS 27.3 renamed the Accessibility permission for regular apps to "System & App Protection Override".
# The same Privacy_Accessibility link opens the right pane on every version.
IFS=. read -r MAJOR MINOR _ <<< "$(sw_vers -productVersion).0"
if [ "$MAJOR" -gt 27 ] || { [ "$MAJOR" -eq 27 ] && [ "$MINOR" -ge 3 ]; }; then PANE="System & App Protection Override"; else PANE="Accessibility"; fi
echo "One more step: allow $NAME to read the menu bar."
echo "  Click Open System Settings in the prompt, or go to System Settings > Privacy & Security > $PANE,"
echo "  and turn on $NAME."
echo "  (If it is not listed, click +, press Cmd+Shift+G, type ~/Applications and choose $NAME.app.)"
echo "The pills are covered within a second after you turn it on. No restart needed."
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility" || true
