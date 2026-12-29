#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_ROOT="$PROJECT_ROOT/build"
DIST_ROOT="$PROJECT_ROOT/dist"
SAVER_NAME="Glow Squids.saver"
EXECUTABLE_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$PROJECT_ROOT/Config/Info.plist")"
PRODUCT_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$PROJECT_ROOT/Config/Info.plist")"
SAVER_PATH="$BUILD_ROOT/$SAVER_NAME"

mkdir -p "$BUILD_ROOT" "$DIST_ROOT"
if [[ -d "$SAVER_PATH" ]]; then
  rm -rf "$SAVER_PATH"
fi
mkdir -p "$SAVER_PATH/Contents/MacOS" "$SAVER_PATH/Contents/Resources"

cp "$PROJECT_ROOT/Config/Info.plist" "$SAVER_PATH/Contents/Info.plist"
cp "$PROJECT_ROOT/Resources/GlowSquid.icns" "$SAVER_PATH/Contents/Resources/GlowSquid.icns"
cp "$PROJECT_ROOT/Resources/squids.png" "$SAVER_PATH/Contents/Resources/squids.png"
cp "$PROJECT_ROOT/Resources/rainbow-squids.png" "$SAVER_PATH/Contents/Resources/rainbow-squids.png"
cp "$PROJECT_ROOT/Resources/thumbnail.png" "$SAVER_PATH/Contents/Resources/thumbnail.png"
cp "$PROJECT_ROOT/Resources/OLD_WATER.png" "$SAVER_PATH/Contents/Resources/OLD_WATER.png"
cp "$PROJECT_ROOT/Resources/NEW_WATER.png" "$SAVER_PATH/Contents/Resources/NEW_WATER.png"

clang \
  -arch arm64 \
  -arch x86_64 \
  -mmacosx-version-min=13.0 \
  -fobjc-arc \
  -fmodules \
  -O2 \
  -Wall \
  -Wextra \
  -bundle \
  -framework Cocoa \
  -framework ScreenSaver \
  "$PROJECT_ROOT/Source/GlowSquidScreenSaverView.m" \
  "$PROJECT_ROOT/Source/SpaceScene.m" \
  -o "$SAVER_PATH/Contents/MacOS/$EXECUTABLE_NAME"

if [[ -n "${APPLICATION_SIGNING_IDENTITY:-}" ]]; then
  codesign \
    --force \
    --options runtime \
    --timestamp \
    --sign "$APPLICATION_SIGNING_IDENTITY" \
    "$SAVER_PATH"
else
  codesign --force --deep --sign - "$SAVER_PATH"
fi

ARCHITECTURES="$(lipo -archs "$SAVER_PATH/Contents/MacOS/$EXECUTABLE_NAME")"
[[ "$ARCHITECTURES" == *arm64* && "$ARCHITECTURES" == *x86_64* ]]
codesign --verify --deep --strict --verbose=2 "$SAVER_PATH"

STAGING_ROOT="$(mktemp -d /tmp/flying-squid-package.XXXXXX)"
trap 'rm -rf "$STAGING_ROOT"' EXIT
ditto "$SAVER_PATH" "$STAGING_ROOT/$SAVER_NAME"

PACKAGE_PATH="$DIST_ROOT/Glow Squids.pkg"
PACKAGE_ARGS=(
  --root "$STAGING_ROOT"
  --component-plist "$PROJECT_ROOT/Config/component.plist"
  --scripts "$PROJECT_ROOT/Config/InstallerScripts"
  --install-location "/Library/Screen Savers"
  --identifier "local.glowsquid.golden-gate.v28.installer"
  --version "$PRODUCT_VERSION"
)
if [[ -n "${INSTALLER_SIGNING_IDENTITY:-}" ]]; then
  PACKAGE_ARGS+=(--sign "$INSTALLER_SIGNING_IDENTITY")
fi
pkgbuild "${PACKAGE_ARGS[@]}" "$PACKAGE_PATH"

BACKUP_PATH="$DIST_ROOT/Glow Squids.zip"
ditto -c -k --sequesterRsrc --keepParent "$SAVER_PATH" "$BACKUP_PATH"

printf 'Built %s\n' "$SAVER_PATH"
printf 'Architectures: %s\n' "$ARCHITECTURES"
printf 'Installer: %s\n' "$PACKAGE_PATH"
printf 'Backup: %s\n' "$BACKUP_PATH"
