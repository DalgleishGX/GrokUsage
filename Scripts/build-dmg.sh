#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

"$ROOT/Scripts/build-app.sh"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/Resources/Info.plist")"
APP="$ROOT/dist/Grok Usage.app"
STAGE="$ROOT/dist/dmg"
DMG="$ROOT/dist/Grok Usage.dmg"
VOLUME="Grok Usage"

rm -rf "$STAGE" "$DMG"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/Grok Usage.app"
ln -s /Applications "$STAGE/Applications"

hdiutil create \
  -volname "$VOLUME" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG" >/dev/null

rm -rf "$STAGE"

echo "Built $DMG ($VERSION)"
