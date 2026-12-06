#!/usr/bin/env bash
# Optional end-to-end check against a running Ollama and an installed model.
# This is not part of test.sh because it loads real weights and needs a server.
set -euo pipefail
cd "$(dirname "$0")"

if ! curl -fsS --max-time 2 http://127.0.0.1:11434/api/tags >/dev/null; then
  echo "Ollama is not running at 127.0.0.1:11434" >&2
  exit 2
fi

mkdir -p build
SOURCES=$(find Sources -name '*.swift' ! -name 'App.swift' | sort)
swiftc -Onone \
  -target "$(uname -m)-apple-macos12.0" \
  -sdk "$(xcrun --show-sdk-path)" \
  -parse-as-library \
  $SOURCES Tests/LiveHarness.swift \
  -o build/LiveHarness

./build/LiveHarness
