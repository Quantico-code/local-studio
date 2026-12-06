#!/usr/bin/env bash
# Optional end-to-end check through the installed CLI harnesses (pi, dsh, omp).
# Each harness must be installed and configured with a provider; this script only
# compiles the app sources plus the live runner and sends one real prompt.
set -euo pipefail
cd "$(dirname "$0")"

mkdir -p build
SOURCES=$(find Sources -name '*.swift' ! -name 'App.swift' | sort)
swiftc -Onone \
  -target "$(uname -m)-apple-macos12.0" \
  -sdk "$(xcrun --show-sdk-path)" \
  -parse-as-library \
  $SOURCES Tests/LiveCLIHarness.swift \
  -o build/LiveCLIHarness

./build/LiveCLIHarness "$@"
