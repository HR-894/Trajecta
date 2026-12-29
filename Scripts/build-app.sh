#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
CONFIGURATION="${CONFIGURATION:-release}"
export CLANG_MODULE_CACHE_PATH="$ROOT/.build/ModuleCache"
export SWIFTPM_MODULECACHE_OVERRIDE="$ROOT/.build/ModuleCache"
swift build --disable-sandbox -c "$CONFIGURATION"
BIN_DIR="$(swift build --disable-sandbox -c "$CONFIGURATION" --show-bin-path)"
APP="$ROOT/dist/Trajecta.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
clang -Wall -Werror -O2 -mmacosx-version-min=14.0 Sources/ContactReader/main.c -framework CoreFoundation -framework CoreGraphics -o "$APP/Contents/MacOS/ContactReader"
codesign --force --options runtime --sign "${SIGNING_IDENTITY:--}" "$APP/Contents/MacOS/ContactReader"
cp "$BIN_DIR/Trajecta" "$APP/Contents/MacOS/Trajecta"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
if [[ -n "${SIGNING_IDENTITY:-}" ]]; then
  codesign --force --options runtime --timestamp --entitlements Resources/Trajecta.entitlements --sign "$SIGNING_IDENTITY" "$APP"
else
  codesign --force --sign - "$APP"
fi
codesign --verify --strict --verbose=2 "$APP"
plutil -lint "$APP/Contents/Info.plist"
printf 'Built %s\n' "$APP"
