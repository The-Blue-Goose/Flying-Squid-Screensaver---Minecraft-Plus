#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_ROOT"
./Scripts/verify.sh
mkdir -p build/tests
RUN_DIR="$(mktemp -d "$PROJECT_ROOT/build/tests/run.XXXXXX")"
printf 'Test images and binaries in %s\n' "$RUN_DIR"

for source in Tests/*Host.m; do
  clang -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 -fobjc-arc -O2 \
    -framework Cocoa -framework ScreenSaver "$source" -o "$RUN_DIR/$(basename "$source" .m)"
done

clang -arch arm64 -arch x86_64 -mmacosx-version-min=13.0 -fobjc-arc -O2 \
    -DGS_TEST_PHYSICS -framework Cocoa Tests/OrbitTest.m Source/SpaceScene.m -o "$RUN_DIR/OrbitTest"
if [[ $# == 0 ]]; then set -- "$(uname -m)"; fi
for cpu in "$@"; do
  case "$cpu" in arm64|x86_64) ;; *) exit 2 ;; esac
  output="$RUN_DIR/$cpu"
  mkdir -p "$output"
  # Each architecture gets a clean preference domain. Only PersistenceHost saves.
  saver="$output/Glow Squids.saver"
  ditto "build/Glow Squids.saver" "$saver"
  /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.glowsquid.test.$(uuidgen)" "$saver/Contents/Info.plist"
  codesign --force --sign - "$saver"
  arch "-$cpu" "$RUN_DIR/OrbitTest"
  arch "-$cpu" "$RUN_DIR/DirectionHost" "$saver"
  arch "-$cpu" "$RUN_DIR/BackgroundHost" "$saver" "$output"
  arch "-$cpu" "$RUN_DIR/SettingsHost" "$saver" "$output/settings.png"
  arch "-$cpu" "$RUN_DIR/TestHost" "$saver" "$output/playback.png"
  arch "-$cpu" "$RUN_DIR/RainbowHost" "$saver" "$output/rainbow.png"
  arch "-$cpu" "$RUN_DIR/FrameAuditHost" "$saver" "$output"
  arch "-$cpu" "$RUN_DIR/SpaceHost" "$saver" "$output"
  arch "-$cpu" "$RUN_DIR/PersistenceHost" "$saver"
done
