"""Command-line interface for minibuild."""

from __future__ import annotations

import argparse
import json
from pathlib import Path

from .model import load_spec
from .runner import run_build


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="minibuild", description="Small incremental build tool")
    parser.add_argument("--spec", required=True, help="Path to the build specification JSON file")
    parser.add_argument("--cache", required=True, help="Path to the JSON cache file")
    parser.add_argument("--root", default=".", help="Project root directory (default: current directory)")
    args = parser.parse_args(argv)

    targets = load_spec(args.spec)
    result = run_build(targets, args.cache, root=Path(args.root))
    print(json.dumps(result, sort_keys=True))
    return 1 if result["failed"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
