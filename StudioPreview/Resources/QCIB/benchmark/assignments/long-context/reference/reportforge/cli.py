"""Command-line interface for reportforge."""

from __future__ import annotations

import argparse
import sys

import yaml

from .config import load_config
from .report import build


def main(argv: list[str] | None = None) -> int:
    raw = argv if argv is not None else sys.argv[1:]
    parser = argparse.ArgumentParser(prog="reportforge", description="Small report generator")
    parser.add_argument("--config", required=True, help="Path to a YAML configuration file")
    parser.add_argument("--log-level", choices=["debug", "info", "warning", "error"], default=None,
                        help="Logging level (default: info)")
    parser.add_argument("--verbose", action="store_true", help="Deprecated: use --log-level info")
    parser.add_argument("--quiet", action="store_true", help="Deprecated: use --log-level error")
    args = parser.parse_args(raw)

    has_log_level = any(flag == "--log-level" or flag.startswith("--log-level=") for flag in raw)
    if sum([bool(args.verbose), bool(args.quiet), has_log_level]) > 1:
        parser.error("--verbose, --quiet and --log-level are mutually exclusive")
    if args.verbose:
        print("warning: --verbose is deprecated; use --log-level info instead", file=sys.stderr)
    elif args.quiet:
        print("warning: --quiet is deprecated; use --log-level error instead", file=sys.stderr)

    config = load_config(args.config)
    rows = [{"date": "2026-01-01", "event": "seed"}]
    out = build(rows, config)
    print(yaml.safe_dump(out, sort_keys=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
