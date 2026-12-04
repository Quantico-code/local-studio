#!/usr/bin/env bash
# Runs the bridge against a local stand-in module. No model, GPU or network.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT=$(mktemp -d "${TMPDIR:-/tmp}/xenon-bridge.XXXXXX")
trap 'rm -rf "$OUT"' EXIT

/usr/bin/python3 Resources/Xenon/xenon_bridge.py \
    --tier prime \
    --repo-dir Tests/Fixtures/xenon \
    --out-dir "$OUT" \
    --glb "$OUT/xenon.glb" \
    --prompt "a test crate" > "$OUT/stdout.txt" 2> "$OUT/stderr.txt"

grep -q '^XENON_RESULT ' "$OUT/stdout.txt"
[ -s "$OUT/xenon.png" ]
[ -s "$OUT/xenon.glb" ]
/usr/bin/python3 - "$OUT/stdout.txt" <<'PY'
import json, sys
line = next(l for l in open(sys.argv[1]) if l.startswith("XENON_RESULT "))
data = json.loads(line[len("XENON_RESULT "):])
assert data["ok"] is True, data
assert data["tokens"] == 42, data
assert data["image_bytes"] > 0, data
assert data["glb_bytes"] > 0, data
assert data["prompt"].startswith("a test crate"), data
assert data["total_seconds"] is not None, data
print("bridge test passed")
PY

# A second, no-sleep run covers a process that exits immediately with its result.
XENON_FAST=1 /usr/bin/python3 Resources/Xenon/xenon_bridge.py \
    --tier apex \
    --repo-dir Tests/Fixtures/xenon \
    --out-dir "$OUT" \
    --glb "$OUT/fast.glb" \
    --prompt "fast exit" > "$OUT/fast.txt" 2> "$OUT/fast.err"
grep -q '^XENON_RESULT ' "$OUT/fast.txt"
/usr/bin/python3 - "$OUT/fast.txt" <<'PY'
import json, sys
line = next(l for l in open(sys.argv[1]) if l.startswith("XENON_RESULT "))
data = json.loads(line[len("XENON_RESULT "):])
assert data["ok"] is True and data["tokens"] == 42, data
print("fast-exit bridge test passed")
PY
