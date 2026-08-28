#!/bin/bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "usage: NOTARY_KEYCHAIN_PROFILE=profile $0 path-to-signed.pkg" >&2
  exit 2
fi
if [[ -z "${NOTARY_KEYCHAIN_PROFILE:-}" ]]; then
  echo "NOTARY_KEYCHAIN_PROFILE is required" >&2
  exit 2
fi

PACKAGE_PATH="$1"
xcrun notarytool submit "$PACKAGE_PATH" \
  --keychain-profile "$NOTARY_KEYCHAIN_PROFILE" \
  --wait
xcrun stapler staple "$PACKAGE_PATH"
xcrun stapler validate "$PACKAGE_PATH"
pkgutil --check-signature "$PACKAGE_PATH"
