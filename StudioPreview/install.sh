#!/usr/bin/env bash
# Builds the preview shell, copies it to ~/Applications and opens it.
# Pass --skip-build to install the existing build (the first compile is slow).
set -euo pipefail
cd "$(dirname "$0")"

if [ "${1:-}" != "--skip-build" ]; then
  ./build.sh
fi

DEST="${HOME}/Applications"
mkdir -p "${DEST}"
rm -rf "${DEST}/Hearth.app"
cp -R "build/Hearth.app" "${DEST}/Hearth.app"

echo "installed ${DEST}/Hearth.app"
open "${DEST}/Hearth.app"
