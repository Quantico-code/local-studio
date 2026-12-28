#!/usr/bin/env bash
# Builds the Quanti AI macOS app with whatever Swift toolchain this Mac has.
# No Xcode project, no package manager, no dependencies: swiftc only.
# QUANTI_ARCHS="arm64 x86_64" builds a universal app (used by the release workflow).
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="QuantiAI"
BUNDLE="build/${APP_NAME}.app"
ARCHS="${QUANTI_ARCHS:-$(uname -m)}"
SDK="$(xcrun --show-sdk-path)"

rm -rf build
mkdir -p "${BUNDLE}/Contents/MacOS" "${BUNDLE}/Contents/Resources"

SOURCES=$(find Sources -name '*.swift' -type f | sort)
# ForgeKit and ForgeUI are compiled into both the full Xcode app and this shell,
# so the Forge asset pipeline and its page cannot drift between the two.
SHARED_SOURCES=$(find ../ForgeKit ../ForgeUI -name '*.swift' -type f | sort)

echo "swiftc: $(swift --version 2>&1 | head -1)"
echo "sdk:    ${SDK}"
echo "arches: ${ARCHS}"
echo "files:  $(echo "${SOURCES}" | wc -l | tr -d ' ')"

: > build.log
SLICES=()
for ARCH in ${ARCHS}; do
  SLICE="${BUNDLE}/Contents/MacOS/${APP_NAME}.${ARCH}"
  echo "compiling: ${ARCH}-apple-macos12.0 (about 15–20 minutes per architecture on an Intel Mac)"
  # shellcheck disable=SC2086
  if ! swiftc \
    -O \
    -target "${ARCH}-apple-macos12.0" \
    -sdk "${SDK}" \
    -parse-as-library \
    ${SOURCES} \
    ${SHARED_SOURCES} \
    -o "${SLICE}" \
    2>> build.log; then
    echo "--- compiler diagnostics ---"
    cat build.log
    echo "build failed (${ARCH})"
    exit 1
  fi
  SLICES+=("${SLICE}")
done

if [ "${#SLICES[@]}" -gt 1 ]; then
  lipo -create "${SLICES[@]}" -output "${BUNDLE}/Contents/MacOS/${APP_NAME}"
  for SLICE in "${SLICES[@]}"; do rm -f "${SLICE}"; done
else
  mv "${SLICES[0]}" "${BUNDLE}/Contents/MacOS/${APP_NAME}"
fi

cp Resources/Info.plist "${BUNDLE}/Contents/Info.plist"
cp Resources/AppIcon.icns "${BUNDLE}/Contents/Resources/AppIcon.icns"
cp Resources/QuantiLogo.png "${BUNDLE}/Contents/Resources/QuantiLogo.png"
if [ -d Resources/Samples ]; then
  cp -R Resources/Samples "${BUNDLE}/Contents/Resources/"
fi
if [ -d Resources/Xenon ]; then
  cp -R Resources/Xenon "${BUNDLE}/Contents/Resources/"
fi
if [ -d Resources/Help ]; then
  cp -R Resources/Help "${BUNDLE}/Contents/Resources/"
fi
# The harder pilot-2 benchmark suite (task files + weights) ships with the app
# and is overlaid on the installed qcib package on first use.
if [ -d Resources/QCIB ]; then
  cp -R Resources/QCIB "${BUNDLE}/Contents/Resources/"
fi
# Screenshots can carry Finder metadata; codesign refuses resource forks.
xattr -cr "${BUNDLE}"
codesign --force --sign - "${BUNDLE}" >/dev/null

if [ -s build.log ]; then
  echo "--- compiler diagnostics ---"
  cat build.log
else
  echo "compiler diagnostics: none"
fi

echo "built ${BUNDLE}"
