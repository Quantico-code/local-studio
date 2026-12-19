#!/usr/bin/env bash
# Builds Quanti AI and packages it for a GitHub release.
# Usage: scripts/package-release.sh [version]     (for example: 1.0.0)
# Output: dist/QuantiAI-<version>.zip and dist/QuantiAI-<version>.zip.sha256
# Set QUANTI_ARCHS="arm64 x86_64" to ship a universal app.
set -euo pipefail
cd "$(dirname "$0")/.."

PLIST="StudioPreview/Resources/Info.plist"
VERSION="${1:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${PLIST}")}"
VERSION="${VERSION#v}"
STAGE="dist"
ZIP="QuantiAI-${VERSION}.zip"

mkdir -p "${STAGE}"
(
  cd StudioPreview
  ./build.sh
)

rm -rf "${STAGE}/QuantiAI.app"
cp -R "StudioPreview/build/QuantiAI.app" "${STAGE}/QuantiAI.app"
# Screenshots and resource forks break codesign; clean and verify before zipping.
xattr -cr "${STAGE}/QuantiAI.app"
codesign --verify --deep --strict "${STAGE}/QuantiAI.app"

( cd "${STAGE}" && rm -f "${ZIP}" "${ZIP}.sha256" && ditto -c -k --keepParent "QuantiAI.app" "${ZIP}" )
( cd "${STAGE}" && shasum -a 256 "${ZIP}" > "${ZIP}.sha256" )

echo "packaged ${STAGE}/${ZIP}"
cat "${STAGE}/${ZIP}.sha256"
