#!/usr/bin/env bash
# Installs the official, gated Xenon recipe for one tier on Apple Silicon.
# The recipe and all weights stay on the user's Mac; Local Studio bundles none.
# Usage: setup_xenon.sh prime|apex [target-directory]
set -euo pipefail

TIER="${1:-prime}"
TARGET="${2:-$HOME/Library/Application Support/Local Studio/Xenon/$TIER}"
case "$TIER" in
  prime) REPO="quantilimited/Xenon-1-Prime" ;;
  apex)  REPO="quantilimited/Xenon-1-Apex" ;;
  *) echo "Unknown Xenon tier: $TIER" >&2; exit 2 ;;
esac

echo "Xenon setup · $TIER"
echo "Repository: $REPO (gated, non-commercial licence)"
echo "Target: $TARGET"
echo "Request access and review the licence at https://huggingface.co/$REPO"

if [ "$(uname -s)" != "Darwin" ] || [ "$(uname -m)" != "arm64" ]; then
  echo "This installer supports Apple Silicon Macs. Linux needs the official TRELLIS.2 CUDA setup." >&2
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required (3.10 or newer)." >&2
  exit 1
fi
python3 - <<'PY'
import sys
if sys.version_info < (3, 10):
    raise SystemExit("Xenon needs Python 3.10 or newer; found %s" % sys.version.split()[0])
PY
mkdir -p "$TARGET"
cd "$TARGET"

if [ ! -f xenon.py ] || [ ! -f tiers.json ]; then
  echo "Downloading the recipe code (not model weights) from Hugging Face..."
  if [ ! -x .bootstrap/bin/hf ]; then
    python3 -m venv .bootstrap
    .bootstrap/bin/pip install --upgrade pip >/dev/null
    .bootstrap/bin/pip install --quiet huggingface_hub
  fi
  if [ -x .bootstrap/bin/hf ]; then
    HF=.bootstrap/bin/hf
  else
    HF=.bootstrap/bin/huggingface-cli
  fi
  "$HF" download "$REPO" --local-dir .
fi

if [ ! -x .venv/bin/python ]; then
  python3 -m venv .venv
fi
.venv/bin/pip install --upgrade pip >/dev/null
.venv/bin/pip install -r requirements.txt

if [ ! -d trellis-mac ]; then
  echo "Cloning the community trellis-mac port..."
  git clone https://github.com/shivampkumar/trellis-mac.git
fi
echo "Setting up trellis-mac (this can take a long time)..."
(cd trellis-mac && bash setup.sh)

echo
echo "Xenon $TIER is installed."
echo "The first pipeline run downloads the Qwen and TRELLIS weights from their own repositories."
echo "Some dependencies are gated: sign in with 'hf auth login' and request access to"
echo "facebook/dinov3-vitl16-pretrain-lvd1689m and briaai/RMBG-2.0."
