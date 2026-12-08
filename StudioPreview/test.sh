#!/usr/bin/env bash
# Headless checks for the preview shell. No app launch, no network, no Screen Time.
set -euo pipefail
cd "$(dirname "$0")"
./Tests/test_xenon_bridge.sh
mkdir -p build
SOURCES=$(find Sources -name '*.swift' ! -name 'App.swift' | sort)
SHARED_SOURCES=$(find ../ForgeKit ../ForgeUI -name '*.swift' -type f | sort)
swiftc -Onone \
    -target "$(uname -m)-apple-macos12.0" \
    -sdk "$(xcrun --show-sdk-path)" \
    -parse-as-library \
    $SOURCES $SHARED_SOURCES Tests/StudioHarness.swift \
    -o build/StudioHarness
./build/StudioHarness
