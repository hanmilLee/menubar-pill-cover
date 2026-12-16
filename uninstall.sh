#!/bin/bash
# Removes MenuBarPillCover.app, its LaunchAgent and its settings.
# Usage: curl -fsSL https://raw.githubusercontent.com/hanmilLee/menubar-pill-cover/main/uninstall.sh | bash
set -uo pipefail
LABEL=io.github.hanmillee.menubar-pill-cover
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
rm -rf "$HOME/Applications/MenuBarPillCover.app"
defaults delete "$LABEL" 2>/dev/null
tccutil reset Accessibility "$LABEL" >/dev/null 2>&1
echo "MenuBarPillCover removed."
