"""Command-line interface for minibuild."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from . import runner
from .model import BuildError, load_spec


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="minibuild", description="Small incremental build tool")
    parser.add_argument("--spec", required=True, help="Path to the build specification JSON file")
    parser.add_argument("--cache", required=True, help="Path to the JSON cache file")
    parser.add_argument("--root", default=".", help="Project root directory (default: current directory)")
    args = parser.parse_args(argv)

    try:
        targets = load_spec(args.spec)
        result = runner.run_build(targets, args.cache, root=Path(args.root))
    except BuildError as error:
        print(f"minibuild: {error}", file=sys.stderr)
        return 2

    print(json.dumps(result, sort_keys=True))
    return 1 if result["failed"] else 0


if __name__ == "__main__":
    raise SystemExit(main())
