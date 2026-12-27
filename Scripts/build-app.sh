#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

SDK="$(xcrun --show-sdk-path)"
SDK_VERSION="$(xcrun --show-sdk-version)"
DEPLOY_TARGET="15.0"

swift build -c release \
  -Xswiftc -sdk -Xswiftc "$SDK" \
  -Xswiftc -target -Xswiftc "arm64-apple-macos${DEPLOY_TARGET}" \
  -Xlinker -platform_version -Xlinker macos -Xlinker "$DEPLOY_TARGET" -Xlinker "$SDK_VERSION"

APP="$ROOT/dist/Grok Usage.app"
BIN="$ROOT/.build/release/GrokUsage"
ICONSET="$ROOT/.build/AppIcon.iconset"
ICON_PNG="$ROOT/.build/AppIcon-1024.png"

rm -rf "$APP" "$ICONSET"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$ICONSET"

cp "$BIN" "$APP/Contents/MacOS/GrokUsage"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/GrokMark.svg" "$APP/Contents/Resources/GrokMark.svg"
chmod +x "$APP/Contents/MacOS/GrokUsage"

swift "$ROOT/Scripts/make-icon.swift" "$ROOT/Resources/GrokMark.svg" "$ICON_PNG"

for size in 16 32 64 128 256 512 1024; do
  sips -z "$size" "$size" "$ICON_PNG" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
done
sips -z 32 32 "$ICON_PNG" --out "$ICONSET/icon_16x16@2x.png" >/dev/null
sips -z 64 64 "$ICON_PNG" --out "$ICONSET/icon_32x32@2x.png" >/dev/null
sips -z 256 256 "$ICON_PNG" --out "$ICONSET/icon_128x128@2x.png" >/dev/null
sips -z 512 512 "$ICON_PNG" --out "$ICONSET/icon_256x256@2x.png" >/dev/null
sips -z 1024 1024 "$ICON_PNG" --out "$ICONSET/icon_512x512@2x.png" >/dev/null
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

codesign --force --deep --sign - "$APP" >/dev/null

echo "Built $APP"
