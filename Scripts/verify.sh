#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SAVER_PATH="$PROJECT_ROOT/build/Glow Squid - All Users v28.saver"
EXECUTABLE_PATH="$SAVER_PATH/Contents/MacOS/GlowSquidAllUsersV28"
PACKAGE_PATH="$PROJECT_ROOT/dist/Install Glow Squid for All Users v28.1 Universal.pkg"

[[ -d "$SAVER_PATH" ]]
[[ -f "$PACKAGE_PATH" ]]

ARCHITECTURES="$(lipo -archs "$EXECUTABLE_PATH")"
[[ "$ARCHITECTURES" == *arm64* && "$ARCHITECTURES" == *x86_64* ]]
codesign --verify --deep --strict --verbose=2 "$SAVER_PATH"
plutil -lint "$SAVER_PATH/Contents/Info.plist"

VERIFY_ROOT="$(mktemp -d /tmp/flying-squid-verify.XXXXXX)"
trap 'rm -rf "$VERIFY_ROOT"' EXIT
pkgutil --expand-full "$PACKAGE_PATH" "$VERIFY_ROOT/expanded"

PACKAGED_EXECUTABLE="$(find "$VERIFY_ROOT/expanded" -name GlowSquidAllUsersV28 -type f -print -quit)"
[[ -n "$PACKAGED_EXECUTABLE" ]]
cmp "$EXECUTABLE_PATH" "$PACKAGED_EXECUTABLE"
codesign --verify --deep --strict "$(dirname "$(dirname "$(dirname "$PACKAGED_EXECUTABLE")")")"
[[ "$(lipo -archs "$PACKAGED_EXECUTABLE")" == *arm64* ]]
[[ "$(lipo -archs "$PACKAGED_EXECUTABLE")" == *x86_64* ]]

PACKAGE_INFO="$(find "$VERIFY_ROOT/expanded" -name PackageInfo -type f -print -quit)"
grep -q 'install-location="/Library/Screen Savers"' "$PACKAGE_INFO"
grep -q 'relocatable="false"' "$PACKAGE_INFO"

printf 'Universal verification passed: %s\n' "$ARCHITECTURES"
