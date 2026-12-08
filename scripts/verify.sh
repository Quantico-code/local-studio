#!/usr/bin/env bash
# Static checks always run. Generate/build/test run only when a full Xcode and
# XcodeGen are present (Command Line Tools alone cannot build a macOS 14 app).
#
# Exit 0 means every requested check passed. Without Xcode the default exits 2:
# static checks alone are not a completed milestone verification. Pass
# --static-only to accept static checks deliberately (useful on a CLT-only host).
set -euo pipefail
cd "$(dirname "$0")/.."

STATIC_ONLY=0
if [ "${1:-}" = "--static-only" ]; then
  STATIC_ONLY=1
fi

echo "== static checks =="

python3 - <<'PY'
import json
with open("LocalStudio/Resources/catalog.json", "r", encoding="utf-8") as handle:
    data = json.load(handle)
assert data["schemaVersion"] == 1, "unexpected catalog schemaVersion"
assert isinstance(data["models"], list), "models must be a list"
print("catalog.json: valid JSON, schemaVersion 1, %d entries" % len(data["models"]))
PY

if command -v ruby >/dev/null 2>&1; then
  ruby -ryaml -e 'YAML.load_file("project.yml"); puts "project.yml: valid YAML"'
else
  echo "project.yml: skipped (no ruby for YAML validation)"
fi

SWIFT_FILES=$(find LocalStudio LocalStudioCore/Sources LocalStudioCore/Tests LocalStudioTests ForgeKit ForgeUI -name '*.swift' -type f | sort)
if [ -n "$SWIFT_FILES" ]; then
  # Parse-only: catches syntax errors on any installed toolchain, does not type-check.
  swiftc -parse $SWIFT_FILES
  echo "swift syntax: $(echo "$SWIFT_FILES" | wc -l | tr -d ' ') app and core files parsed"
fi

# The preview shell has its own copies of the design files, so it is parsed in a
# separate invocation: swiftc rejects two files with the same basename in one run.
PREVIEW_FILES=$(find StudioPreview/Sources -name '*.swift' -type f | sort)
if [ -n "$PREVIEW_FILES" ]; then
  swiftc -parse $PREVIEW_FILES
  echo "shell syntax: $(echo "$PREVIEW_FILES" | wc -l | tr -d ' ') preview files parsed"
fi

# The theme invariants in ThemeTests cannot run as a package here (Swift 6 toolchain),
# so the same checks compile as a probe against the real design sources. This is what
# stops a palette shipping without a motion character.
SWIFT_DESIGN=$(find LocalStudioCore/Sources/LocalStudioCore/Design -name '*.swift' -type f | sort)
PROBE_DIR=$(mktemp -d)
trap 'rm -rf "$PROBE_DIR"' EXIT
if swiftc -o "$PROBE_DIR/theme-probe" scripts/theme-probe.swift $SWIFT_DESIGN \
  LocalStudioCore/Sources/LocalStudioCore/App/ChatMode.swift; then
  "$PROBE_DIR/theme-probe"
else
  echo "theme probe: failed to compile"
  exit 1
fi

# Forge is a real loop, not a mock: this probe runs every authored direction through
# the runner, renders the captures, checks the measured reviews and reloads the run.
FORGE_FILES=$(find ForgeKit -name '*.swift' -type f | sort)
if swiftc -O -target "$(uname -m)-apple-macos12.0" -sdk "$(xcrun --show-sdk-path)" \
  -o "$PROBE_DIR/forge-probe" scripts/forge-probe.swift $FORGE_FILES; then
  "$PROBE_DIR/forge-probe"
else
  echo "forge probe: failed to compile"
  exit 1
fi

# The store, not just the runner: pause while a critique is running, edit the notes,
# send them, and prove no second critique or revision is queued.
if swiftc -O -target "$(uname -m)-apple-macos12.0" -sdk "$(xcrun --show-sdk-path)" \
  -o "$PROBE_DIR/forge-store-probe" scripts/forge-store-probe.swift $FORGE_FILES; then
  "$PROBE_DIR/forge-store-probe"
else
  echo "forge store probe: failed to compile"
  exit 1
fi

# The shell ships hand-copied palette data and drawings. These five must stay
# identical to the app's, modulo imports and access control: the shell is the
# only artifact that runs on this host, so drift here means it draws a picture
# the app does not.
normalize_copy() {
  sed -e 's/^import LocalStudioCore$//' -e 's/public //g' -e 's/@unchecked Sendable//g' \
      -e 's/, Sendable//g' -e 's/Sendable, //g' -e 's/Sendable//g' -e 's/, ,/,/g' "$1"
}
COPY_PAIRS=(
  "LocalStudioCore/Sources/LocalStudioCore/Design/Theme+AnimatedPalettes.swift StudioPreview/Sources/Design/Theme+AnimatedPalettes.swift"
  "LocalStudioCore/Sources/LocalStudioCore/Design/Theme+SignaturePalettes.swift StudioPreview/Sources/Design/Theme+SignaturePalettes.swift"
  "LocalStudioCore/Sources/LocalStudioCore/Design/Theme+Palettes.swift StudioPreview/Sources/Design/Theme+Palettes.swift"
  "LocalStudioCore/Sources/LocalStudioCore/Design/ThemeMode.swift StudioPreview/Sources/Design/ThemeMode.swift"
  "LocalStudioCore/Sources/LocalStudioCore/Design/Brand.swift StudioPreview/Sources/Design/Brand.swift"
  "LocalStudioCore/Sources/LocalStudioCore/Design/ThemeEnvironment.swift StudioPreview/Sources/Design/ThemeEnvironment.swift"
  "LocalStudio/Shell/AmbientRenderer.swift StudioPreview/Sources/Render/AmbientRenderer.swift"
  "LocalStudio/Shell/AmbientRenderer+Signals.swift StudioPreview/Sources/Render/AmbientRenderer+Signals.swift"
  "LocalStudio/Shell/AmbientRenderer+Elements.swift StudioPreview/Sources/Render/AmbientRenderer+Elements.swift"
)
COPY_DRIFT=0
for pair in "${COPY_PAIRS[@]}"; do
  set -- $pair
  if ! diff -q <(normalize_copy "$1") <(normalize_copy "$2") >/dev/null; then
    echo "shell copy drifted: $2 (from $1)"
    diff <(normalize_copy "$1") <(normalize_copy "$2") | head -12
    COPY_DRIFT=1
  fi
done
if [ "$COPY_DRIFT" = "1" ]; then exit 1; fi
echo "shell copies: palettes and the renderer split match the app"

OVER=$(find LocalStudio LocalStudioCore/Sources LocalStudioCore/Tests LocalStudioTests StudioPreview/Sources ForgeKit ForgeUI -name '*.swift' -type f -exec wc -l {} + \
  | awk '$2 != "total" && $1 > 400 { print $2 " (" $1 " lines)" }')
if [ -n "$OVER" ]; then
  echo "files over 400 lines:"; echo "$OVER"; exit 1
fi
echo "file sizes: all Swift files under 400 lines"

if command -v xcodegen >/dev/null 2>&1 && xcodebuild -version >/dev/null 2>&1; then
  echo "== generate, build, test =="
  xcodegen generate
  xcodebuild -scheme LocalStudio -destination 'platform=macOS' -derivedDataPath build build
  xcodebuild test -scheme LocalStudio -destination 'platform=macOS' -derivedDataPath build
  if swift --version 2>/dev/null | grep -q 'Swift version 6'; then
    swift test --package-path LocalStudioCore -Xswiftc -warnings-as-errors
  else
    echo "swift test: skipped (package requires Swift 6 toolchain)"
  fi
else
  echo
  echo "BUILD NOT RUN: xcodegen and/or a full Xcode are not available on this host."
  echo "               M0 build, launch and memory acceptance require macOS 14+ with Xcode 16.3+."
  if [ "$STATIC_ONLY" = "1" ]; then
    echo "Static checks passed; build intentionally skipped (--static-only)."
    exit 0
  fi
  echo "FAIL: the project was not built. Pass --static-only to accept static checks alone."
  exit 2
fi
