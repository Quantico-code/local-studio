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

SWIFT_FILES=$(find LocalStudio LocalStudioCore/Sources LocalStudioCore/Tests LocalStudioTests -name '*.swift' -type f | sort)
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

OVER=$(find LocalStudio LocalStudioCore/Sources LocalStudioCore/Tests LocalStudioTests StudioPreview/Sources -name '*.swift' -type f -exec wc -l {} + \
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
