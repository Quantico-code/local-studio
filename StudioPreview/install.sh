#!/usr/bin/env bash
# Builds Quanti AI, copies it to ~/Applications and opens it.
# Pass --skip-build to install the existing build (the first compile is slow).
set -euo pipefail
cd "$(dirname "$0")"

if [ "${1:-}" != "--skip-build" ]; then
  ./build.sh
fi

DEST="${HOME}/Applications"
mkdir -p "${DEST}"
rm -rf "${DEST}/QuantiAI.app"
cp -R "build/QuantiAI.app" "${DEST}/QuantiAI.app"

echo "installed ${DEST}/QuantiAI.app"
open "${DEST}/QuantiAI.app"
