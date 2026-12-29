#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SAVER_PATH="$PROJECT_ROOT/build/Glow Squids.saver"
EXECUTABLE_NAME="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$SAVER_PATH/Contents/Info.plist")"
EXECUTABLE_PATH="$SAVER_PATH/Contents/MacOS/$EXECUTABLE_NAME"
PACKAGE_PATH="$PROJECT_ROOT/dist/Glow Squids.pkg"

[[ -d "$SAVER_PATH" ]]
[[ -f "$PACKAGE_PATH" ]]

ARCHITECTURES="$(lipo -archs "$EXECUTABLE_PATH")"
[[ "$ARCHITECTURES" == *arm64* && "$ARCHITECTURES" == *x86_64* ]]
codesign --verify --deep --strict --verbose=2 "$SAVER_PATH"
plutil -lint "$SAVER_PATH/Contents/Info.plist"

VERIFY_ROOT="$(mktemp -d /tmp/flying-squid-verify.XXXXXX)"
trap 'rm -rf "$VERIFY_ROOT"' EXIT
pkgutil --expand-full "$PACKAGE_PATH" "$VERIFY_ROOT/expanded"

PACKAGED_EXECUTABLE="$(find "$VERIFY_ROOT/expanded" -name "$EXECUTABLE_NAME" -type f -print -quit)"
[[ -n "$PACKAGED_EXECUTABLE" ]]
cmp "$EXECUTABLE_PATH" "$PACKAGED_EXECUTABLE"
codesign --verify --deep --strict "$(dirname "$(dirname "$(dirname "$PACKAGED_EXECUTABLE")")")"
[[ "$(lipo -archs "$PACKAGED_EXECUTABLE")" == *arm64* ]]
[[ "$(lipo -archs "$PACKAGED_EXECUTABLE")" == *x86_64* ]]

PACKAGE_INFO="$(find "$VERIFY_ROOT/expanded" -name PackageInfo -type f -print -quit)"
grep -q 'install-location="/Library/Screen Savers"' "$PACKAGE_INFO"
grep -q 'relocatable="false"' "$PACKAGE_INFO"

POSTINSTALL="$(find "$VERIFY_ROOT/expanded" -name postinstall -type f -print -quit)"
[[ -n "$POSTINSTALL" && -x "$POSTINSTALL" ]]
bash -n "$POSTINSTALL"
cmp "$POSTINSTALL" "$PROJECT_ROOT/Config/InstallerScripts/postinstall"

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$SAVER_PATH/Contents/Info.plist")"
grep -Fq "version=\"$VERSION\"" "$PACKAGE_INFO"
ditto -x -k "$PROJECT_ROOT/dist/Glow Squids.zip" "$VERIFY_ROOT/zip"
ZIP_SAVER="$VERIFY_ROOT/zip/Glow Squids.saver"
codesign --verify --deep --strict "$ZIP_SAVER"
diff -qr "$SAVER_PATH/Contents" "$ZIP_SAVER/Contents"
diff -qr "$SAVER_PATH/Contents" "$(dirname "$(dirname "$PACKAGED_EXECUTABLE")")"
for asset in squids.png rainbow-squids.png thumbnail.png GlowSquid.icns OLD_WATER.png NEW_WATER.png; do
  cmp "$PROJECT_ROOT/Resources/$asset" "$SAVER_PATH/Contents/Resources/$asset"
done

printf 'Universal verification passed: %s\n' "$ARCHITECTURES"
