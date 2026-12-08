#!/usr/bin/env bash
# Builds the standalone preview shell with whatever Swift toolchain this Mac has.
# No Xcode project, no package manager, no dependencies: one swiftc invocation.
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Hearth"
BUNDLE="build/${APP_NAME}.app"
ARCH="$(uname -m)"
SDK="$(xcrun --show-sdk-path)"

rm -rf build
mkdir -p "${BUNDLE}/Contents/MacOS" "${BUNDLE}/Contents/Resources"

SOURCES=$(find Sources -name '*.swift' -type f | sort)
# ForgeKit and ForgeUI are compiled into both the app and this shell, so the
# Forge asset pipeline and its page cannot drift between the two products.
SHARED_SOURCES=$(find ../ForgeKit ../ForgeUI -name '*.swift' -type f | sort)

echo "swiftc: $(swift --version 2>&1 | head -1)"
echo "sdk:    ${SDK}"
echo "target: ${ARCH}-apple-macos12.0"
echo "files:  $(echo "${SOURCES}" | wc -l | tr -d ' ')"

# shellcheck disable=SC2086
if ! swiftc \
  -O \
  -target "${ARCH}-apple-macos12.0" \
  -sdk "${SDK}" \
  -parse-as-library \
  ${SOURCES} \
  ${SHARED_SOURCES} \
  -o "${BUNDLE}/Contents/MacOS/LocalStudioShell" \
  2> build.log; then
  echo "--- compiler diagnostics ---"
  cat build.log
  echo "build failed"
  exit 1
fi

cp Resources/Info.plist "${BUNDLE}/Contents/Info.plist"
cp Resources/AppIcon.icns "${BUNDLE}/Contents/Resources/AppIcon.icns"
if [ -d Resources/Samples ]; then
  cp -R Resources/Samples "${BUNDLE}/Contents/Resources/"
fi
if [ -d Resources/Xenon ]; then
  cp -R Resources/Xenon "${BUNDLE}/Contents/Resources/"
fi
codesign --force --sign - "${BUNDLE}" >/dev/null

if [ -s build.log ]; then
  echo "--- compiler diagnostics ---"
  cat build.log
else
  echo "compiler diagnostics: none"
fi

echo "built ${BUNDLE}"
