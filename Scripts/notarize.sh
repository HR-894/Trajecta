#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
: "${NOTARY_PROFILE:?Set NOTARY_PROFILE to your existing notarytool keychain profile}"
: "${SIGNING_IDENTITY:?Set SIGNING_IDENTITY to your Developer ID Application identity}"
Scripts/build-app.sh
ditto -c -k --keepParent dist/Trajecta.app dist/Trajecta-notarization.zip
xcrun notarytool submit dist/Trajecta-notarization.zip --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple dist/Trajecta.app
xcrun stapler validate dist/Trajecta.app
spctl --assess --type execute --verbose=2 dist/Trajecta.app
