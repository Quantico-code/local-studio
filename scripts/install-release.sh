#!/usr/bin/env bash
# Downloads the latest Quanti AI release from GitHub and installs it to ~/Applications.
# Uses only curl, sed and tools built into macOS: no Python or developer tools needed.
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Quantico-code/local-studio/main/scripts/install-release.sh | bash
# Environment overrides: QUANTI_REPO, QUANTI_APP_DIR, QUANTI_VERSION (for example 1.0.0)
set -euo pipefail

REPO="${QUANTI_REPO:-Quantico-code/local-studio}"
DEST="${QUANTI_APP_DIR:-${HOME}/Applications}"
TAG=""
if [ -n "${QUANTI_VERSION:-}" ]; then
  VERSION="${QUANTI_VERSION#v}"
  TAG="v${VERSION}"
else
  echo "Looking up the latest Quanti AI release in ${REPO}…"
  # The latest-release URL redirects to .../releases/tag/vX.Y.Z; follow it and read the tag.
  LATEST_URL="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest")"
  case "${LATEST_URL}" in
    */releases/tag/*) ;;
    *)
      echo "No published release was found for ${REPO}."
      echo "Open https://github.com/${REPO}/releases to check, or set QUANTI_VERSION."
      exit 1
      ;;
  esac
  TAG="${LATEST_URL##*/}"
  VERSION="${TAG#v}"
fi

ZIP="QuantiAI-${VERSION}.zip"
URL="https://github.com/${REPO}/releases/download/${TAG}/${ZIP}"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

echo "Downloading ${ZIP}…"
if ! curl -fL --progress-bar "${URL}" -o "${TMP}/${ZIP}"; then
  echo "Could not download ${URL}."
  echo "Check that release ${TAG} exists and has ${ZIP} attached."
  exit 1
fi

ditto -x -k "${TMP}/${ZIP}" "${TMP}/unpacked"
APP="$(find "${TMP}/unpacked" -maxdepth 2 -name 'QuantiAI.app' -print -quit)"
if [ -z "${APP}" ]; then
  echo "The archive did not contain QuantiAI.app."
  exit 1
fi

mkdir -p "${DEST}"
rm -rf "${DEST}/QuantiAI.app"
cp -R "${APP}" "${DEST}/QuantiAI.app"
# The app is ad-hoc signed, not notarised; clear the quarantine flag for this copy.
xattr -dr com.apple.quarantine "${DEST}/QuantiAI.app" 2>/dev/null || true

echo "Installed ${DEST}/QuantiAI.app"
open "${DEST}/QuantiAI.app"
